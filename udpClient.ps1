$ipAddress = Read-Host "Enter the IP address of the remote host you wish to connect to"

[int[]] $ipAddressArr = $ipAddress.Split(".") # IP address supplied by user is broken down into an integer array

[byte[]] $leAddress = 0x00, 0x00, 0x00, 0x00

$byteIterator = 3

$i = 1;

foreach ($octet in $ipAddressArr){
    "Octet #$i -  $octet" 
    
    $hexOutput = ($octet | fhx).ToString() # Offset, Hex, ASCII: "00000000 C0 À"
    
    $pattern = " (?<byte>\w\w) " # Each octet (e.g., 192) of an address represents a single byte (e.g., 0xC0), we match for \w\w

    $octetAsHex_Unformatted = ([regex]::Match($hexOutput, $pattern).Groups | Where-Object {$_.Name -eq "byte"}).Value # byte is extracted in hex form, e.g., "C0"

    [byte] $octetAsHex_Formatted = "0x$octetAsHex_Unformatted" # Prepend hex notation "0x" to unformatted hex value

    Write-Host `n

    "Decimal - $octetAsHex_Formatted | Hexadecimal - 0x$octetAsHex_Unformatted"

    Write-Host `n

    $leAddress[$byteIterator] = $octetAsHex_Formatted # store IP address within an array in little endian form , byte by byte

    $i++
    $byteIterator--
}

$octetMultiplier = @{

    0 = [int64]16777216
    1 = [int64]65536
    2 = [int64]256
    3 = [int64]1

}

$ipAddress_Int64 = [Int64]0

$i = 0;

foreach ($octet in $leAddress){ # for loop converts the LE-formatted IP address into a 64-bit integer

    $ipAddress_Int64 = $ipAddress_Int64 + ($octet * $octetMultiplier[$i])

    <# Every possible IP address from 0.0.0.0 to 255.255.255.255 corresponds to a number between
       0 and 4,294,967,295. The unsigned 32-bit integer version of an IP address is equivalent to the
       maximum number of IP addresses between 0.0.0.0 and X.X.X.X, excluding X.X.X.X  
       
       For example, there are 3,232,235,986 possible IP addresses between 0.0.0.0 and 192.168.1.210
       (not including the last IP) so 192.168.1.210's 32 bit integer counterpart is 3,232,235,986. #>

    $i++
}

$ipAddress_Int64

$remoteIP = New-Object -TypeName System.Net.IPAddress($ipAddress_Int64) # Define an IP address through an IPAddress object using the 64-bit integer of the LE form of $ipAddress
$remotePort = [int32]9001

$remoteEndpoint = New-Object -TypeName System.Net.IPEndPoint($remoteIP, $remotePort) # Define a remote host through an IPEndPoint object ($ip + $port) using $remoteIP and $remotePort

$ephemeralPort = Get-Random -Minimum 49152 -Maximum 65535 

$udpClient = New-Object -TypeName System.Net.Sockets.UdpClient($ephemeralPort) # Create a UDP client object whose communications will originate from the randomly chosen ephemeral port

$udpClient.Connect($remoteEndpoint) # Connect() is used to establish a connection to the remote endpoint 

[string] $customMessage = Read-Host "What would you like to send?"

[string] $echoDecision = Read-Host "Would you like the host to echo your response? (Y/N)"

if ( $echoDecision -eq "Y" ){           # The echo flag will tell the recieving machine whether or not to forward our message back to the sender
    [byte] $echoFlag = 0x01
    [byte[]] $payloadData += $echoFlag # A 0x01 shall be interpreted as 'RESEND'
}
else{
    [byte] $echoFlag = 0x00            # A 0x00 shall be interpreted as 'IGNORE'
    [byte[]] $payloadData += $echoFlag 
}

$messageData = ($customMessage | fhx).Bytes # Message is converted to hex and stored as an array, where each character becomes a byte

$messageLength = $messageData.Count # Obtain number of bytes in $messageData

for ($i = 0; $i -lt $messageLength; $i++){ # In order, append each byte from $message to $payloadData

    $payloadData += $messageData[$i] 

}

"Connecting from $ipAddress" + ':' + "$ephemeralPort..."

$udpClient.Send($payloadData, $payloadData.Length) # Send() method is used to send the $msg

$udpClient.Close() # Close() method is used to terminate the connection

Remove-Variable -Name payloadData # Delete the $payloadData var to prevent terminal from referring to it in between executions