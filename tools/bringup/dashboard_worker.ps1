#requires -Version 5.1
param(
    [ValidateSet('Nano','Sputter','SputterLive','Matcher','Motion','XYZ','HostSerial','MotionSerial','HostBlink','MotionBlink')]
    [string]$Profile,
    [ValidatePattern('^COM[0-9]+$')][string]$ComName,
    [string]$FixtureList
)
. (Join-Path $PSScriptRoot 'check_card_links.ps1')
$ErrorActionPreference = 'Stop'

function Send-Event($Type, $Name, $State, $Detail) {
    $item = [ordered]@{ type = $Type; name = $Name; status = $State; detail = $Detail }
    [Console]::Out.WriteLine(($item | ConvertTo-Json -Depth 5 -Compress))
    [Console]::Out.Flush()
}

function Ask-Operator($Question, $Kind = 'confirm') {
    Send-Event 'prompt' '' $Kind $Question
    $line = $operatorInput.ReadLine()
    if ($null -eq $line) { throw 'Operator input disconnected.' }
    return $line
}

function Test-Heartbeat($Serial, $Label) {
    $samples = @(foreach ($n in 1..2) {
        $line = $Serial.ReadLine().Trim()
        if ($line -cnotmatch ('^FAB ' + [regex]::Escape($Label) + ' \| heartbeat ([0-9]{1,10})$')) {
            throw "Expected a $Label heartbeat. Received '$line'. Check the serial firmware and PC socket."
        }
        $count = [long]$Matches[1]
        if ($count -gt 4294967295L) { throw 'Heartbeat counter exceeded its 32-bit range.' }
        $count
    })
    if ((($samples[1] - $samples[0] + 4294967296L) % 4294967296L) -ne 1) {
        throw "Expected consecutive counts. Received $($samples -join ', ')."
    }
    return "$Label sent consecutive counts $($samples -join ', ')."
}

function Invoke-DashboardChecks($Serial, $Mode, [string[]]$Fitted) {
    # Translate the existing CLI's physical-action prompts to GUI events.
    function Read-Host([string]$Prompt) {
        $answer = Ask-Operator ($Prompt -replace ',? then press Enter$', '.')
        if ($answer -cne 'yes') { throw 'Operator did not confirm the movement.' }
        return $answer
    }
    if ($Mode -like '*Blink') {
        $label = if ($Mode -eq 'HostBlink') { 'D9 on the backplane' } else { 'D3 on the motion card' }
        Send-Event result 'LED blink' RUNNING "Watch $label."
        $answer = Ask-Operator "Watch $label for at least three cycles. Does it repeatedly light for half a second and go dark for half a second?" 'observe'
        if ($answer -ceq 'yes') { Send-Event result 'LED blink' PASS "Operator observed three blink cycles on $label." }
        else { Send-Event result 'LED blink' FAIL "Operator did not see the expected blink on $label. Check the image, board power and LED location." }
        return
    }
    if ($Mode -like '*Serial') {
        $label = if ($Mode -eq 'HostSerial') { 'backplane J7' } else { 'motion J18' }
        Send-Event result 'Serial heartbeat' RUNNING 'Listening for two consecutive messages.'
        try { Send-Event result 'Serial heartbeat' PASS (Test-Heartbeat $Serial $label) }
        catch { Send-Event result 'Serial heartbeat' FAIL $_.Exception.GetBaseException().Message }
        return
    }
    if ($Mode -eq 'XYZ') {
        # The XYZ bridge speaks G-code. The Python suite uses M50/M51.
        Send-Event ready '' '' ''
        return
    }
    if ($Mode -eq 'Motion') {
        Send-Event result 'Motion service port and inputs' RUNNING 'Reading the direct service port.'
        $reply = Test-SelectedBoard $Serial Motion
        if ($reply -like 'PASS - *') {
            Send-Event result 'Motion service port and inputs' PASS $reply.Substring(7)
            Send-Event ready '' '' ''
        } else { Send-Event result 'Motion service port and inputs' FAIL $reply }
        return
    }
    $linkMode = if ($Mode -eq 'SputterLive') { 'Sputter' } else { $Mode }
    $roleOK = $false
    Get-CardLinkResults $Serial $linkMode $Fitted -OnStart {
        param($Name)
        Send-Event result $Name RUNNING 'Waiting for the board reply.'
    } 6>$null | ForEach-Object {
        Send-Event result $_.link $_.status $_.detail
        if ($_.link -eq 'PC USB -> backplane J7' -and $_.status -eq 'PASS') { $roleOK = $true }
    }
    if ($roleOK) { Send-Event ready '' '' '' }
}

if ($MyInvocation.InvocationName -eq '.') { return }
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
# Windows PowerShell can prefix the redirected input pipe with a BOM.
$operatorInput = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.Encoding]::UTF8, $true)
$connection = $null
try {
    if ($Profile -notlike '*Blink' -and $Profile -ne 'XYZ') {
        Send-Event result 'Open serial port' RUNNING "Connecting to $ComName at 115200 baud."
        $connection = [IO.Ports.SerialPort]::new($ComName,115200)
        $connection.ReadTimeout = 3000
        $connection.WriteTimeout = 1000
        $connection.DtrEnable = $true
        $connection.Open()
        Start-Sleep -Milliseconds 400
        $connection.DiscardInBuffer()
        Send-Event result 'Open serial port' PASS "Connected to $ComName."
    }
    $fitted = @($FixtureList -split ',' | Where-Object { $_ })
    Invoke-DashboardChecks $connection $Profile $fitted
} catch {
    $name = if ($connection -and $connection.IsOpen) { 'Board checks' } else { 'Open serial port' }
    Send-Event result $name FAIL ($_.Exception.GetBaseException().Message + ' Check the cable and port. Close other serial monitors and retry.')
    exit 1
} finally {
    if ($connection) { $connection.Dispose() }
    $operatorInput.Dispose()
}
