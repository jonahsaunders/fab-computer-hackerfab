# Offline regression checks. Run in Windows PowerShell or pwsh.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../fab_usb_status.ps1')

function New-SerialFixture([hashtable]$Replies) {
    $fixture = [pscustomobject]@{ Replies=$Replies; Sent=[Collections.Generic.List[string]]::new() }
    $fixture | Add-Member ScriptMethod WriteLine { param($s) $this.Sent.Add($s) }
    $fixture | Add-Member ScriptMethod ReadLine {
        $key = $this.Sent[-1]
        if (!$this.Replies.ContainsKey($key)) { throw "Unexpected command: $key" }
        $values = $this.Replies[$key]
        if ($values -is [array]) {
            $index = @($this.Sent | Where-Object { $_ -eq $key }).Count - 1
            return $values[$index]
        }
        return $values
    }
    return $fixture
}

function Check($Target, $Replies, $Expected, $Commands) {
    $serial = New-SerialFixture $Replies
    $result = Test-SelectedBoard $serial $Target
    if ($result -notlike "$Expected -*" -or ($serial.Sent -join ',') -ne $Commands) {
        throw "$Target expected $Expected ($Commands), got $result ($($serial.Sent -join ','))"
    }
}

Check Backplane @{ID='FAB1 SPUTTER'} PASS ID
Check Backplane @{ID='FAB1 NANO_HOST'} PASS ID
Check Backplane @{ID='ERR command'} SETUP ID
Check Motion @{ID='FAB1 NANO_HOST'} SETUP ID
Check Motion @{ID='ERR command';CARD='FAB1 NANO_CARD';INPUTS='INPUTS 1 496 2685'} PASS 'ID,CARD,INPUTS'
Check Motion @{ID='ERR command';CARD='FAB1 NANO_CARD';INPUTS='INPUTS 0 0 4096'} FAIL 'ID,CARD,INPUTS'
Check PumpGauge @{ID='FAB1 SPUTTER';ADC='ADC -20'} PASS 'ID,ADC'
Check PumpGauge @{ID='FAB1 SPUTTER';ADC='ERR ADC write'} FAIL 'ID,ADC'
Check PumpGauge @{ID='FAB1 NANO_HOST'} SETUP ID
Check Alicat @{ID='FAB1 SPUTTER';AR='MFC A 1.0 2.0 Ar';O2='MFC A 1.0 2.0 O2'} PASS 'ID,AR,O2'
Check Alicat @{ID='FAB1 SPUTTER';AR='ERR MFC timeout/frame';O2=''} INCONCLUSIVE 'ID,AR,O2'
Check Alicat @{ID='FAB1 SPUTTER';AR='MFC A 1 2 O2'} FAIL 'ID,AR'
Check Alicat @{ID='FAB1 SPUTTER';AR='MFC A NaN 2 Ar'} FAIL 'ID,AR'

$script:confirmation = ''
function Read-Host($Prompt) { return $script:confirmation }
$splitter = @{ID='FAB1 NANO_HOST';CARD='FAB1 NANO_CARD'}
Check EncoderSplitter $splitter 'NEEDS FIXTURE' 'ID,CARD'
$script:confirmation = 'READY'
foreach ($n in 1..3) { $splitter["ENC $n"] = "ENC $n 00000000" }
$sample = 'ENC 1,ENC 2,ENC 3'
Check EncoderSplitter $splitter FAIL "ID,CARD,$sample,$sample"
# CRC-8/ATM over 08 00 00 gives 51. Each channel moves in its own before/after pair.
foreach ($n in 1..3) {
    $splitter["ENC $n"] = @(for ($i = 0; $i -lt 6; $i++) {
        if ($i -ge (2*$n - 1)) { "ENC $n 08000051" } else { "ENC $n 00000000" }
    })
}
Check EncoderSplitter $splitter PASS ('ID,CARD,' + ((@($sample) * 6) -join ','))
$splitter['ENC 1'] = 'ENC 1 08000052'
try { $null = Test-SelectedBoard (New-SerialFixture $splitter) EncoderSplitter; throw 'Expected CRC failure' }
catch { if ($_.Exception.Message -notlike '*CRC or sensor-status error*') { throw } }
Write-Output 'USB board checks passed with simulated serial replies.'
