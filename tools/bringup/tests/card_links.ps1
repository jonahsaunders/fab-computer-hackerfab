# Exercise the actual checker with deterministic replies and no hardware.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../check_card_links.ps1')

function New-TestPort($Replies) {
    $fake = [pscustomobject]@{ Replies = $Replies; Sent = [Collections.Generic.List[string]]::new(); Index = @{} }
    $fake | Add-Member ScriptMethod WriteLine { param($s) $this.Sent.Add($s) }
    $fake | Add-Member ScriptMethod ReadLine {
        $cmd = $this.Sent[-1]
        if (!$this.Replies.ContainsKey($cmd)) { throw "Unexpected command $cmd" }
        $index = [int]$this.Index[$cmd]
        $values = @($this.Replies[$cmd])
        if ($index -ge $values.Count) { throw "Too many calls to $cmd" }
        $this.Index[$cmd] = $index + 1
        return $values[$index]
    }
    return $fake
}

function Assert-Equal($Actual, $Expected) {
    if ($Actual -cne $Expected) { throw "Expected '$Expected', received '$Actual'." }
}
function Check-Phase($Mode, $Replies, $Fitted, $Expected, $Overall, $Commands) {
    $port = New-TestPort $Replies
    $checks = @(Get-CardLinkResults $port $Mode $Fitted)
    Assert-Equal ($checks.status -join ',') $Expected
    Assert-Equal (Get-LinkOutcome $checks) $Overall
    Assert-Equal ($port.Sent -join ',') $Commands
}

function Read-Host($Prompt) { return '' }
$nano = @{ ID = 'FAB1 NANO_HOST'; CARD = 'FAB1 NANO_CARD'; TOOL = 'TOOL 1 3' }
Check-Phase Nano $nano @() 'PASS,PASS,PASS,NEEDS FIXTURE,NEEDS FIXTURE,NEEDS FIXTURE,NOT FITTED' INCOMPLETE 'ID,CARD,TOOL'
Check-Phase Nano @{ID='FAB1 SPUTTER'} @() 'FAIL,BLOCKED,BLOCKED,BLOCKED,BLOCKED,BLOCKED,BLOCKED' FAIL 'ID'
Check-Phase Nano @{ID=$nano.ID; CARD=''; TOOL=$nano.TOOL} @() 'PASS,FAIL,PASS,BLOCKED,BLOCKED,BLOCKED,BLOCKED' FAIL 'ID,CARD,TOOL'
$nano.TOOL = 'TOOL 0 3'
Check-Phase Nano $nano @() 'PASS,PASS,FAIL,NEEDS FIXTURE,NEEDS FIXTURE,NEEDS FIXTURE,NOT FITTED' FAIL 'ID,CARD,TOOL'
$nano.TOOL = 'TOOL 1 3'
foreach ($n in 1..3) {
    $nano["ENC $n"] = @(for ($i = 0; $i -lt 6; $i++) {
        if ($i -ge (2*$n - 1)) { "ENC $n 08000051" } else { "ENC $n 00000000" }
    })
}
$nano['ENC 4'] = @('ENC 4 00000000','ENC 4 08000051')
$scan = 'ENC 1,ENC 2,ENC 3'
$commands = 'ID,CARD,TOOL,' + ((@($scan)*6) -join ',')
Check-Phase Nano $nano @('Splitter','Rotation') 'PASS,PASS,PASS,PASS,PASS,PASS,PASS' PASS ($commands + ',ENC 4,ENC 4')
foreach ($n in 1..3) { $nano["ENC $n"] = @("ENC $n 00000000") * 6 }
Check-Phase Nano $nano @('Splitter') 'PASS,PASS,PASS,FAIL,FAIL,FAIL,NOT FITTED' FAIL $commands
$nano['ENC 1'][1] = 'ENC 1 08000051'
$nano['ENC 2'][1] = 'ENC 2 08000051'
Check-Phase Nano $nano @('Splitter') 'PASS,PASS,PASS,FAIL,FAIL,FAIL,NOT FITTED' FAIL $commands

$body = '0011030906000633'
$sum = 0
foreach ($c in $body.ToCharArray()) { $sum += [int]$c }
$sputter = @{ID='FAB1 SPUTTER'; ADC='ADC -32768'; PUMP=('PUMP {0}{1:D3}' -f $body, ($sum % 256)); AR='MFC A 1 2 Ar'; O2='MFC A 1 2 O2'}
Check-Phase Sputter $sputter @() 'PASS,PASS,NEEDS FIXTURE,NEEDS FIXTURE,NEEDS FIXTURE' INCOMPLETE 'ID,ADC'
Check-Phase Sputter $sputter @('Pump','Argon','Oxygen') 'PASS,PASS,PASS,PASS,PASS' PASS 'ID,ADC,PUMP,AR,O2'
$sputter.ADC = 'ADC 32768'
$sputter.PUMP = "PUMP $($body)999"
$sputter.AR = 'MFC A 1 2 O2'
Check-Phase Sputter $sputter @('Pump','Argon','Oxygen') 'PASS,FAIL,FAIL,FAIL,PASS' FAIL 'ID,ADC,PUMP,AR,O2'

$matcher = @{ ID = 'FAB1 MATCHER'; MATCHER = @('VSWR_CSV,4294967294,1,2,3,4,5,0','VSWR_CSV,10,1,2,3,4,5,0') }
Check-Phase Matcher $matcher @('Matcher') 'PASS,PASS' PASS 'ID,MATCHER,MATCHER'
$matcher.MATCHER[1] = $matcher.MATCHER[0]
Check-Phase Matcher $matcher @('Matcher') 'PASS,FAIL' FAIL 'ID,MATCHER,MATCHER'
$matcher.MATCHER[0] = 'VSWR_CSV,10,1,2,NaN,4,5,0'
Check-Phase Matcher $matcher @('Matcher') 'PASS,FAIL' FAIL 'ID,MATCHER'
Check-Phase Matcher $matcher @() 'PASS,NEEDS FIXTURE' INCOMPLETE 'ID'
Write-Host 'Card link checks passed with simulated serial replies.'
