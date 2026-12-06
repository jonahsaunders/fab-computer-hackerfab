#requires -Version 5.1
<#
.SYNOPSIS
Watch a Windows PC for a FAB Computer Rev 1 board arriving over USB.
.DESCRIPTION
Start with the target unplugged. Use backplane J7 or the powered motion card's
service port J18. Pump/gauge J4 is a USB host for the matcher. With -Board
Choose, select one PCB for a read-only functional check over the bench firmware.
The default Auto mode watches for firmware identity. Ctrl+C stops the watcher.
.EXAMPLE
.\fab_usb_status.ps1
.EXAMPLE
.\fab_usb_status.ps1 -Port COM4
.EXAMPLE
.\fab_usb_status.ps1 -Board Choose
#>
[CmdletBinding()]
param(
    [ValidatePattern('^COM[0-9]+$')][string]$Port,
    [ValidateSet('Auto','Choose','Backplane','Motion','PumpGauge','Alicat','EncoderSplitter')]
    [string]$Board = 'Auto'
)

$ErrorActionPreference = 'Stop'

function Read-Reply($Serial, [string]$Command) {
    $Serial.WriteLine($Command)
    try { return $Serial.ReadLine().Trim() }
    catch {
        if ($_.Exception.GetBaseException() -is [TimeoutException]) { return '' }
        throw
    }
}

function Get-FirmwareStatus($Serial) {
    $reply = Read-Reply $Serial 'ID'
    switch -CaseSensitive ($reply) {
        'FAB1 SPUTTER'   { return 'FIRMWARE RESPONDING - sputtering backplane' }
        'FAB1 MATCHER'   { return 'FIRMWARE RESPONDING - matcher backplane' }
        'FAB1 NANO_HOST' {
            $card = Read-Reply $Serial 'CARD'
            if ($card -ceq 'FAB1 NANO_CARD') {
                return 'FIRMWARE RESPONDING - nanopositioner backplane and motion card (slot UART)'
            }
            return 'FIRMWARE RESPONDING - nanopositioner backplane. No motion-card identity on slot UART.'
        }
    }
    if ($reply -ceq 'ERR command' -or !$reply) {
        if ((Read-Reply $Serial 'CARD') -ceq 'FAB1 NANO_CARD') {
            return 'FIRMWARE RESPONDING - motion card'
        }
    }
    return 'USB SERIAL PRESENT - no recognized FAB bench identity. Check the installed firmware role.'
}

function Read-EncoderPosition($Serial, [int]$Channel) {
    $reply = Read-Reply $Serial "ENC $Channel"
    if ($reply -cnotmatch "^ENC $Channel ([0-9A-F]{8})$") {
        throw "Encoder $Channel returned no valid frame. Check its sensor, power and cable."
    }
    $hex = $Matches[1]
    $bytes = @(for ($i = 0; $i -lt 8; $i += 2) { [Convert]::ToByte($hex.Substring($i,2),16) })
    $crc = 0
    foreach ($byte in $bytes[0..2]) {
        $crc = $crc -bxor $byte
        for ($bit = 0; $bit -lt 8; $bit++) {
            $polynomial = if ($crc -band 128) { 7 } else { 0 }
            $crc = (($crc -shl 1) -bxor $polynomial) -band 255
        }
    }
    if ($crc -ne $bytes[3] -or ($bytes[2] -band 7)) { throw "Encoder $Channel CRC or sensor-status error." }
    return (([int]$bytes[0] -shl 13) -bor ([int]$bytes[1] -shl 5) -bor ($bytes[2] -shr 3))
}

function Test-Splitter($Serial) {
    if ((Read-Reply $Serial 'CARD') -cne 'FAB1 NANO_CARD') {
        return 'SETUP - install the nano_card firmware on the powered motion controller in J1.'
    }
    $ready = Read-Host 'Three independent MT6835 sensors/magnets fitted on splitter J1/J2/J3? Type READY, or press Enter to skip'
    if ($ready -ne 'READY') { return 'NEEDS FIXTURE - three sensors and independently movable magnets are required.' }
    foreach ($selected in 1..3) {
        $before = @(1..3 | ForEach-Object { Read-EncoderPosition $Serial $_ })
        $null = Read-Host "Turn ONLY the magnet at splitter J$selected a little, hold it still, then press Enter"
        $after = @(1..3 | ForEach-Object { Read-EncoderPosition $Serial $_ })
        foreach ($index in 0..2) {
            $delta = [Math]::Abs($after[$index] - $before[$index])
            $delta = [Math]::Min($delta, 2097152 - $delta)
            if ($index + 1 -eq $selected -and $delta -lt 2048) { return "FAIL - J$selected showed too little movement." }
            if ($index + 1 -ne $selected -and $delta -gt 1024) { return "FAIL - J$($index+1) moved during the J$selected check." }
        }
    }
    return 'PASS - each of the three splitter channels tracked only its own magnet with valid sensor frames.'
}

function Get-AlicatReplyProblem([string]$reply, [string]$gas) {
    $fields = $reply -split '\s+'
    if ($fields.Count -lt 5 -or $fields[0] -cne 'MFC' -or $fields[1] -cne 'A' -or $fields[-1] -ine $gas) {
        return "unexpected instrument ID or gas on the $gas port. Received: $reply"
    }
    foreach ($field in $fields[2..($fields.Count-2)]) {
        $num = 0.0
        $valid = [double]::TryParse($field, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$num)
        if (!$valid -or [double]::IsNaN($num) -or [double]::IsInfinity($num)) { return "invalid $gas telemetry." }
    }
}

function Test-Alicat($Serial) {
    $issues = @()
    foreach ($gas in 'Ar','O2') {
        $command = $gas.ToUpperInvariant()
        $reply = Read-Reply $Serial $command
        if (!$reply -or $reply -like 'ERR *') {
            $issues += "$gas has no instrument reply"
            continue
        }
        $problem = Get-AlicatReplyProblem $reply $gas
        if ($problem) { return "FAIL - $problem" }
        Write-Host "  $gas port replied: $reply"
    }
    if ($issues.Count) { return "INCONCLUSIVE - $($issues -join ', '). Check both RS-232 fixtures, power and 19200 baud." }
    return 'PASS - both Alicat ports returned telemetry for the expected unit and gas.'
}

function Test-SelectedBoard($Serial, [string]$Target) {
    $id = Read-Reply $Serial 'ID'
    if ($Target -eq 'Backplane') {
        if ($id -cin @('FAB1 NANO_HOST','FAB1 SPUTTER','FAB1 MATCHER')) { return "PASS - backplane J7 and host firmware responded ($id)." }
        return 'SETUP - use backplane J7 with nano_host or sputter_host bench firmware.'
    }
    if ($Target -eq 'Motion') {
        if ($id -cne 'ERR command' -or (Read-Reply $Serial 'CARD') -cne 'FAB1 NANO_CARD') {
            return 'SETUP - connect the PC directly to powered motion J18 and flash nano_card.'
        }
        $reply = Read-Reply $Serial 'INPUTS'
        if ($reply -cnotmatch '^INPUTS ([01]) ([0-9]{1,4}) ([0-9]{1,4})$' -or
            [int]$Matches[2] -gt 4095 -or [int]$Matches[3] -gt 4095) { return 'FAIL - invalid motion input frame.' }
        return "PASS - motion firmware and input readback. Endstop=$($Matches[1]), temperature ADC=$($Matches[2]), supply ADC=$($Matches[3]) counts."
    }
    if ($Target -eq 'EncoderSplitter') {
        if ($id -cne 'FAB1 NANO_HOST') { return 'SETUP - connect to backplane J7 and flash nano_host.' }
        return Test-Splitter $Serial
    }
    if ($id -cne 'FAB1 SPUTTER') { return 'SETUP - connect to backplane J7 and flash sputter_host.' }
    if ($Target -eq 'Alicat') { return Test-Alicat $Serial }
    $reply = Read-Reply $Serial 'ADC'
    if ($reply -cnotmatch '^ADC (-?[0-9]{1,5})$' -or [int]$Matches[1] -lt -32768 -or [int]$Matches[1] -gt 32767) {
        return "FAIL - pump/gauge card ADC did not return a signed 16-bit conversion. Received: $reply"
    }
    return "PASS - pump/gauge card ADC communicated over the slot ($($Matches[1]) raw counts). Gauge calibration, pump RS-485 and matcher USB still need fixtures."
}

function Show-PortStatus([string]$Name) {
    $serial = [System.IO.Ports.SerialPort]::new($Name, 115200)
    try {
        $serial.ReadTimeout = 1200
        $serial.WriteTimeout = 1200
        $serial.DtrEnable = $true
        $serial.Open()
        Start-Sleep -Milliseconds 400
        $serial.DiscardInBuffer()
        if ($Board -eq 'Auto') { $result = Get-FirmwareStatus $serial }
        else { $result = Test-SelectedBoard $serial $Board }
        Write-Host "[$Name] $result"
        return ($Board -eq 'Auto' -or $result -like 'PASS -*')
    }
    catch {
        Write-Host "[$Name] CHECK STOPPED - $($_.Exception.GetBaseException().Message)"
        return $false
    }
    finally { $serial.Dispose() }
}

function Get-BoardSnapshot {
    # PnPUtil lists connected device instances. Match IDs rather than localized labels.
    $rows = & "$env:SystemRoot\System32\pnputil.exe" /enum-devices /connected
    if ($LASTEXITCODE -ne 0) { throw 'Windows could not enumerate connected devices with PnPUtil.' }
    $devices = @{}
    foreach ($line in $rows) {
        if ($line -notmatch '^\s*[^:]+:\s*(USB\\VID_2E8A&PID_(000F|F00F|F10F)(?:&[^\\\s]+)?\\\S+)\s*$') { continue }
        $id = $Matches[1]
        $pidHex = $Matches[2]
        if ($pidHex -eq '000F') {
            if ($id -notmatch '&MI_[0-9A-F]{2}\\') { $devices[$id] = 'BOOTSEL' }
            continue
        }
        $key = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Enum\$id\Device Parameters"
        $com = Get-ItemPropertyValue -LiteralPath $key -Name PortName -ErrorAction SilentlyContinue
        if ($com -match '^COM[0-9]+$') { $devices[$id] = $com }
        elseif ($id -notmatch '&MI_[0-9A-F]{2}\\') { $devices[$id] = 'USB' }
    }
    return $devices
}

if ($MyInvocation.InvocationName -eq '.') { return }

$names = @('Backplane','Motion','PumpGauge','Alicat','EncoderSplitter')
if ($Board -eq 'Choose') {
    Write-Host 'Which Rev 1 PCB are you testing?'
    for ($i = 0; $i -lt $names.Count; $i++) { Write-Host "  $($i + 1). $($names[$i])" }
    do { $choice = Read-Host 'Enter 1 through 5' } until ($choice -match '^[1-5]$')
    $Board = $names[[int]$choice - 1]
}
if ($Port) {
    if (Show-PortStatus $Port) { exit 0 }
    exit 1
}

$previous = Get-BoardSnapshot
$socket = if ($Board -eq 'Motion') { 'powered motion J18' }
          elseif ($Board -eq 'Auto') { 'backplane J7 or powered motion J18' }
          else { 'backplane J7' }
Write-Output "Watching USB. Connect a data cable from the PC to $socket. Ctrl+C stops."
if ($previous.Count) {
    Write-Output 'An RP2350 device is already present. Reconnect the target or run with -Port COMn.'
}
$notice = [DateTime]::UtcNow.AddSeconds(12)
while ($true) {
    Start-Sleep -Milliseconds 750
    $current = Get-BoardSnapshot
    foreach ($id in $current.Keys) {
        $state = $current[$id]
        if ($previous[$id] -eq $state) { continue }
        switch ($state) {
            'BOOTSEL' { Write-Output 'BOOTSEL - RP2350 bootloader detected. Application firmware is not running.' }
            'USB'     { Write-Output 'USB DETECTED - RP2350 USB device found. Waiting for a firmware COM port.' }
            default   {
                $passed = Show-PortStatus $state
                if ($Board -ne 'Auto') {
                    if ($passed) { exit 0 }
                    exit 1
                }
            }
        }
        $notice = $null
    }
    foreach ($id in $previous.Keys) {
        if (!$current.ContainsKey($id)) { Write-Output "DISCONNECTED - $($previous[$id])" }
    }
    if ($previous.Count -and !$current.Count) { $notice = [DateTime]::UtcNow.AddSeconds(12) }
    if ($notice -and [DateTime]::UtcNow -ge $notice) {
        Write-Output 'NO NEW MATCHING USB DEVICE - check the data cable, connector and board power. Still watching.'
        $notice = $null
    }
    $previous = $current
}
