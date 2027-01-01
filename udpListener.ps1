function ConvertTo-Int64{
    $octetMultiplier = @{
        0 = [int64]16777216
        1 = [int64]65536
        2 = [int64]256
        3 = [int64]1
    }

    $i = 0

    foreach ($octet in $reversedIP){
        $reversedIP_int64 += ($octet * $octetMultiplier[$i])
        $i++
    }

    return $reversedIP_int64
}

$udpListener = New-Object -TypeName System.Net.Sockets.UdpClient(9001) # Establish a listener on port 9001

$rxData = $udpListener.ReceiveAsync()

$remoteIP = $rxData.Result.RemoteEndpoint.Address.IPAddressToString
$remotePort = $rxData.Result.RemoteEndpoint.Port

[byte]   $echoFlag = $rxData.Result.Buffer[0]
[int]    $payloadLen = ($rxData.Result.Buffer).Count
[int]    $messageLen = ($rxData.Result.Buffer).Count - 1

for ($i = 1; $i -lt $payloadLen; $i++){
    $rxData.Result.Buffer[$i]
    [byte[]] $message += $rxData.Result.Buffer[$i]
}

"Received data from remote endpoint $remoteIP" + ':' + "$remotePort"

"Echo: $echoFlag"
"Payload length: $payloadLen bytes"
"Message length: $messageLen bytes"
"Unparsed sender data:"

$rxData.Result.Buffer | fhx

"Parsed sender data:"

$message | fhx

if ( $echoFlag -eq [byte]0x01 ) {
    $splitIP = $remoteIP.Split(".")

    for ($i = 3; $i -gt -1; $i--){
        [int64[]] $reversedIP += $splitIP[$i] # Convert IP address to little endian form, e.g., 10.1.168.192
    }

    $ipAddress_int64 = ConvertTo-Int64 # Converts $reversedIP into a 64-bit integer named $ipAddress_int64

    $remoteIP = New-Object -TypeName System.Net.IPAddress($ipAddress_int64)
    $remoteEndpoint = New-Object -TypeName System.Net.IPEndPoint($remoteIP, $remotePort) # Defines a remote endpoint to echo data back to

    $remoteEndpoint
}
else{
    "Remote sender did not request a reply, gracefully exiting..."

    Start-Sleep -Seconds 4

    exit
}

Remove-Variable -Name reversedIP
Remove-Variable -Name ipAddress_int64
Remove-Variable -Name udpListener
Remove-Variable -Name remoteIP
Remove-Variable -Name remoteEndpoint
Remove-Variable -Name message
