# Read USB serial text from the selected FAB controller. No commands are sent.
$ErrorActionPreference = 'Stop'
$ports = @([System.IO.Ports.SerialPort]::GetPortNames() | Sort-Object)
if ($ports.Count -eq 0) {
    Write-Host 'No COM ports found. Connect J7 or powered J18 after flashing the serial UF2, then reopen this reader.'
    exit 1
}
Write-Host "Available ports: $($ports -join ', ')"
$name = (Read-Host 'Type the board port shown in Device Manager (for example COM4)').Trim()
if ($name -notin $ports) {
    Write-Host 'That port is not in the list. Check the cable and port name, then reopen this reader.'
    exit 1
}
$port = [System.IO.Ports.SerialPort]::new($name, 115200)
$port.DtrEnable = $true
$port.ReadTimeout = 2000
try {
    $port.Open()
    Write-Host "Listening on $name. Press Ctrl+C to finish."
    while ($true) {
        try {
            Write-Host ($port.ReadLine().TrimEnd())
        } catch [System.TimeoutException] {
            Write-Host 'No line yet. Check the serial UF2, board power and COM port.'
        }
    }
} catch {
    Write-Host "Could not read ${name}: $($_.Exception.Message)"
    Write-Host 'Close other serial windows, check the cable, then reopen this reader.'
    exit 1
} finally {
    $port.Dispose()
}
