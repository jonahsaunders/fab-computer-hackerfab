#requires -Version 5.1
<#
.SYNOPSIS
Check the populated Rev 1 communication paths through the backplane's J7 USB port.
.EXAMPLE
.\check_card_links.ps1 -Setup Nano -PortName COM4 -Fixtures Splitter,Rotation
#>
[CmdletBinding()]
param(
    [ValidateSet('Nano','Sputter','Matcher')][string]$Setup,
    [ValidatePattern('^COM[0-9]+$')][string]$PortName,
    [ValidateSet('Splitter','Rotation','Pump','Argon','Oxygen','Matcher')][string[]]$Fixtures = @(),
    [string]$ReportPath,
    [switch]$Guided
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'fab_usb_status.ps1')

function New-LinkResult($Name, $Status, $Detail) {
    Write-Host "[$Status] $Name - $Detail"
    [pscustomobject]@{ link = $Name; status = $Status; detail = $Detail }
}

function Invoke-LinkCheck($Name, [scriptblock]$Probe, $Blocked, $Missing, [switch]$Optional, [scriptblock]$OnStart) {
    if (!$Blocked -and !$Missing -and $OnStart) { & $OnStart $Name }
    if ($Blocked) { return New-LinkResult $Name 'BLOCKED' $Blocked }
    if ($Missing) {
        $status = if ($Optional) { 'NOT FITTED' } else { 'NEEDS FIXTURE' }
        return New-LinkResult $Name $status $Missing
    }
    try {
        $detail = & $Probe
        New-LinkResult $Name 'PASS' $detail
    } catch {
        New-LinkResult $Name 'FAIL' $_.Exception.GetBaseException().Message
    }
}

function Get-LinkReply($Serial, $Command) {
    $reply = Read-Reply $Serial $Command
    if (!$reply) { throw "No reply to $Command. Check power, wiring and the selected COM port." }
    if ($reply -clike 'ERR*') { throw "$Command returned '$reply'." }
    return $reply
}

function Confirm-LinkReply($Serial, $Command, $Expected) {
    $reply = Get-LinkReply $Serial $Command
    if ($reply -cne $Expected) { throw "$Command expected '$Expected', received '$reply'." }
    return $reply
}

function Test-EncoderMovement($Serial, [int]$Selected, [int[]]$Channels) {
    $before = @(foreach ($n in $Channels) { Read-EncoderPosition $Serial $n })
    $portLabel = if ($Selected -eq 4) { 'motion J12' } else { "splitter J$Selected" }
    $null = Read-Host "Turn ONLY the magnet at $portLabel a little, hold it there, then press Enter"
    $after = @(foreach ($n in $Channels) { Read-EncoderPosition $Serial $n })
    $changes = for ($i = 0; $i -lt $Channels.Count; $i++) {
        $distance = [Math]::Abs($after[$i] - $before[$i])
        $change = [Math]::Min($distance, 2097152 - $distance)
        if ($Channels[$i] -eq $Selected -and $change -lt 2048) {
            throw "$portLabel changed by only $change counts. Check its sensor, magnet and chip select."
        }
        if ($Channels[$i] -ne $Selected -and $change -gt 1024) {
            throw "Channel $($Channels[$i]) also moved by $change counts. Check labels, wiring and independent magnets."
        }
        $change
    }
    return "Valid CRC and sensor status. Channel(s) $($Channels -join ', ') changed by $($changes -join ', ') counts."
}

function Test-PumpReply($Serial) {
    $reply = Get-LinkReply $Serial 'PUMP'
    if ($reply -cnotmatch '^PUMP (0011030906([0-9]{6}))([0-9]{3})$') {
        throw "Expected P309 speed reply from pump address 001. Received '$reply'."
    }
    $body = $Matches[1]
    $hz = [int]$Matches[2]
    $checksum = [int]$Matches[3]
    $sum = 0
    foreach ($c in $body.ToCharArray()) { $sum += [int]$c }
    if (($sum % 256) -ne $checksum) { throw "P309 checksum mismatch in '$reply'." }
    return "P309 reply, $hz Hz, checksum verified."
}

function Read-MatcherTick($Serial) {
    $reply = Get-LinkReply $Serial 'MATCHER'
    $fields = $reply.Split(',')
    if ($fields.Count -ne 8 -or $fields[0] -cne 'VSWR_CSV' -or
        $fields[1] -notmatch '^[0-9]{1,10}$' -or $fields[7] -notin @('0','1')) {
        throw "Malformed matcher telemetry: '$reply'."
    }
    $tick = [long]$fields[1]
    if ($tick -gt 4294967295L) { throw "Matcher clock is outside its 32-bit range." }
    foreach ($field in $fields[2..6]) {
        $number = 0.0
        if (![double]::TryParse($field, [Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture, [ref]$number) -or
            [double]::IsNaN($number) -or [double]::IsInfinity($number)) {
            throw "Invalid numeric field in '$reply'."
        }
    }
    return $tick
}

function Get-CardLinkResults($Serial, $Mode, [string[]]$Fitted, [scriptblock]$OnStart) {
    $roles = @{ Nano = 'FAB1 NANO_HOST'; Sputter = 'FAB1 SPUTTER'; Matcher = 'FAB1 MATCHER' }
    $hostCheck = Invoke-LinkCheck -OnStart $OnStart 'PC USB -> backplane J7' {
        Confirm-LinkReply $Serial 'ID' $roles[$Mode]
    }
    $hostCheck
    $hostBlock = if ($hostCheck.status -ne 'PASS') { "Connect J7 and flash the host image for $Mode." }

    if ($Mode -eq 'Nano') {
        $uart = Invoke-LinkCheck -OnStart $OnStart 'Host J1 UART -> motion' {
            Confirm-LinkReply $Serial 'CARD' 'FAB1 NANO_CARD'
        } $hostBlock
        $uart
        Invoke-LinkCheck -OnStart $OnStart 'Host I2C0 -> motion at 0x10' {
            Confirm-LinkReply $Serial 'TOOL' 'TOOL 1 3'
        } $hostBlock
        $spiBlock = if ($uart.status -ne 'PASS') { 'Encoder requests need a working J1 UART path to motion.' }
        $missing = if ('Splitter' -notin $Fitted) { 'Fit three independent MT6835 sensor/magnet fixtures on splitter J1-J3.' }
        foreach ($channel in 1..3) {
            Invoke-LinkCheck -OnStart $OnStart "Motion SPI0 -> splitter J$channel" {
                Test-EncoderMovement $Serial $channel (1..3)
            } $spiBlock $missing
        }
        $missing = if ('Rotation' -notin $Fitted) { 'Optional rotation encoder on motion J12.' }
        Invoke-LinkCheck -OnStart $OnStart 'Motion local SPI1 -> rotation sensor J12' {
            Test-EncoderMovement $Serial 4 @(4)
        } $spiBlock $missing -Optional
        return
    }

    if ($Mode -eq 'Sputter') {
        Invoke-LinkCheck -OnStart $OnStart 'Host I2C0 -> pump/gauge ADC at 0x48' {
            $reply = Get-LinkReply $Serial 'ADC'
            if ($reply -cnotmatch '^ADC (-?[0-9]{1,5})$' -or
                [int]$Matches[1] -lt -32768 -or [int]$Matches[1] -gt 32767) {
                throw "Invalid conversion frame '$reply'."
            }
            return "$reply (raw counts)"
        } $hostBlock
        $missing = if ('Pump' -notin $Fitted) { 'A read-only TC 110 or RS-485 emulator is needed at pump card J3.' }
        Invoke-LinkCheck -OnStart $OnStart 'Host J1 UART0 + direction -> pump RS-485' {
            Test-PumpReply $Serial
        } $hostBlock $missing
        foreach ($name in 'Argon','Oxygen') {
            $gas = if ($name -eq 'Argon') { 'Ar' } else { 'O2' }
            $path = if ($name -eq 'Argon') { 'UART1 -> Alicat J2' } else { 'PIO serial -> Alicat J3' }
            $missing = if ($name -notin $Fitted) { "A validated $name RS-232 endpoint is needed." }
            Invoke-LinkCheck -OnStart $OnStart "Host J2 $path ($gas RS-232)" {
                $reply = Get-LinkReply $Serial $gas.ToUpperInvariant()
                $problem = Get-AlicatReplyProblem $reply $gas
                if ($problem) { throw $problem }
                return $reply
            } $hostBlock $missing
        }
        return
    }

    $missing = if ('Matcher' -notin $Fitted) { 'Connect the RF-disabled matcher or a streaming USB CDC fixture to pump card J4.' }
    Invoke-LinkCheck -OnStart $OnStart 'Host PIO USB -> pump card J4 -> matcher CDC' {
        $first = Read-MatcherTick $Serial
        $second = Read-MatcherTick $Serial
        $delta = ($second - $first + 4294967296L) % 4294967296L
        if ($delta -le 0 -or $delta -ge 30000) { throw "Stale or out-of-order matcher ticks: $first, $second." }
        return "Two valid telemetry frames, ticks $first and $second."
    } $hostBlock $missing
}

function Get-LinkOutcome($Checks) {
    $states = @($Checks | ForEach-Object { $_.status })
    if ($states -contains 'FAIL') { return 'FAIL' }
    if (!$states.Count -or $states -contains 'BLOCKED' -or $states -contains 'NEEDS FIXTURE') { return 'INCOMPLETE' }
    return 'PASS'
}

if ($MyInvocation.InvocationName -eq '.') { return }

$fixtureChoices = @{ Nano = @('Splitter','Rotation'); Sputter = @('Pump','Argon','Oxygen'); Matcher = @('Matcher') }
if ($Guided) {
    Write-Host 'Connect the PC data cable to host J7. Close the board checker and other serial readers.'
    Write-Host '1. Motion + encoder splitter   2. Sputtering serial + gauge   3. Sputtering matcher USB'
    $modes = @('Nano','Sputter','Matcher')
    do { $choice = Read-Host 'Enter 1, 2 or 3' } until ($choice -match '^[1-3]$')
    $Setup = $modes[[int]$choice - 1]
    $ports = @([System.IO.Ports.SerialPort]::GetPortNames() | Sort-Object)
    if (!$ports.Count) { Write-Host 'No COM ports found. Check power, firmware and the J7 data cable.'; exit 1 }
    Write-Host "Available ports: $($ports -join ', ')"
    do { $PortName = (Read-Host 'Type the COM name for host J7, for example COM4').Trim() } until ($PortName -in $ports)
    $Fixtures = @(foreach ($option in $fixtureChoices[$Setup]) {
        if ((Read-Host "$option fixture already wired and ready? Type Y for yes, or press Enter to skip") -eq 'Y') { $option }
    })
    if (!$ReportPath) {
        $ReportPath = Join-Path $PSScriptRoot ("card-links-{0}-{1}.json" -f $Setup, [datetime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff'))
    }
}
if (!$Setup -or !$PortName) { throw 'Provide -Setup and -PortName, or launch Check-card-links.cmd for guided setup.' }
foreach ($item in $Fixtures) {
    if ($item -notin $fixtureChoices[$Setup]) { throw "Fixture '$item' does not belong to $Setup." }
}
$checks = [Collections.Generic.List[object]]::new()
$serial = $null
try {
    $serial = [System.IO.Ports.SerialPort]::new($PortName, 115200)
    $serial.ReadTimeout = 3000
    $serial.WriteTimeout = 1000
    $serial.DtrEnable = $true
    $serial.Open()
    Start-Sleep -Milliseconds 400
    $serial.DiscardInBuffer()
    Get-CardLinkResults $serial $Setup $Fixtures | ForEach-Object { $checks.Add($_) }
} catch {
    $checks.Add((New-LinkResult 'PC serial connection' 'FAIL' $_.Exception.GetBaseException().Message))
} finally {
    if ($null -ne $serial) { $serial.Dispose() }
}
$outcome = Get-LinkOutcome $checks
Write-Host "$Setup phase: $outcome"
if ($Setup -eq 'Sputter') { Write-Host 'Run Matcher as a separate phase with matcher_host on J7 to check the pump card USB port.' }
if ($ReportPath) {
    $report = [ordered]@{
        setup = $Setup; port = $PortName; completed_utc = [datetime]::UtcNow.ToString('o')
        fixtures_declared = @($Fixtures); outcome = $outcome; checks = $checks.ToArray()
    }
    $json = $report | ConvertTo-Json -Depth 5
    $stream = [IO.File]::Open($ReportPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($json + [Environment]::NewLine)
        $stream.Write($bytes, 0, $bytes.Length)
    } finally { $stream.Dispose() }
    Write-Host "Report: $ReportPath"
}
if ($outcome -eq 'PASS') { exit 0 }
if ($outcome -eq 'INCOMPLETE') { exit 2 }
exit 1
