#requires -Version 5.1
# Run the normal probes, fixture acceptance suite and report writer on modeled inputs.
param(
    [string]$KitPath = (Join-Path $PSScriptRoot '..'),
    [string]$Python = 'python.exe',
    [string]$ExampleDirectory
)
$ErrorActionPreference = 'Stop'
$kit = (Resolve-Path -LiteralPath $KitPath).Path
$model = Join-Path $PSScriptRoot 'dashboard_fixture_model.py'
. (Join-Path $kit 'board_test_gui.ps1')
. (Join-Path $kit 'check_card_links.ps1')
$ui.ProfileBox.SelectedIndex = [array]::IndexOf(@($profiles.Keys),'Sputter')
$ui.Advanced.IsChecked = $true
$reportRoot = Join-Path ([IO.Path]::GetTempPath()) ('fab-fixture-' + [guid]::NewGuid().ToString('N'))
$frame = '0011030906000633'
$sum = ($frame.ToCharArray() | ForEach-Object { [int]$_ } | Measure-Object -Sum).Sum
$endpoint = [pscustomobject]@{ Last=''; Replies=@{
    ID='FAB1 SPUTTER'; ADC='ADC 8000'; PUMP=('PUMP {0}{1:D3}' -f $frame,([int]$sum % 256))
    AR='MFC A 1 2 0 0 Ar'; O2='MFC A 1 2 0 0 O2'
} }
$endpoint | Add-Member ScriptMethod WriteLine { param($command) $this.Last=$command }
$endpoint | Add-Member ScriptMethod ReadLine { return $this.Replies[$this.Last] }

foreach ($expected in 'PASS','FAIL') {
    Show-Plan
    $run = @{active=$true; simulated=$true; start=[datetime]::UtcNow; mode='Sputter'; port='SIMULATED'
        board='SIM-SPUTTER-001'; fixtureId='SIM-FIX-01'; fitted=@('Pump','Argon','Oxygen')
        extra=$true; traffic=[Collections.Generic.List[object]]::new()}
    if ($expected -eq 'FAIL') { $endpoint.Replies.PUMP = "PUMP ${frame}999" }
    Set-Result 'Open serial port' PASS 'In-memory serial endpoint opened for simulation.'
    Get-CardLinkResults $endpoint Sputter $run.fitted 6>$null | ForEach-Object {
        Set-Result $_.link $_.status $_.detail
    }
    Set-Result 'Instrumented tests' RUNNING 'Executing the instrumented suite on modeled responses.'
    Start-Worker $Python ('-B -u "' + $model + '"') 'fixture'
    try {
        $until = [datetime]::UtcNow.AddSeconds(25)
        while ($run.active -and [datetime]::UtcNow -lt $until) {
            Poll-Worker
            if ($run.prompt -eq 'number') {
                if ($ui.Question.Text -notmatch 'near (0\.0|3\.2|6\.8) V') { throw 'Unexpected reference voltage request.' }
                $ui.Answer.Text = $Matches[1]
            }
            if ($run.prompt) { Send-Answer $true }
            Start-Sleep -Milliseconds 15
        }
        if ($run.active) { throw 'Fixture test timed out.' }
    } finally { Close-Worker }
    $record = @(Get-ChildItem -LiteralPath $reportRoot -Filter '*.json' | Where-Object {
        (Get-Content -Raw -Encoding UTF8 -LiteralPath $_.FullName | ConvertFrom-Json).outcome -eq $expected
    })
    if ($record.Count -ne 1) { throw "Expected one $expected report. $($ui.RunStatus.Text) $($ui.Footer.Text)" }
    $doc = Get-Content -Raw -Encoding UTF8 -LiteralPath $record[0].FullName | ConvertFrom-Json
    $textPath = [IO.Path]::ChangeExtension($record[0].FullName,'txt')
    $txt = [IO.File]::ReadAllText($textPath)
    $failed = @($doc.checks | Where-Object Status -eq FAIL)
    if ($doc.record_type -ne 'SIMULATION' -or $doc.unit_disposition -notlike 'UNTESTED*' -or
        !$txt.Contains($doc.started_utc) -or !$txt.Contains($doc.finished_utc) -or
        !$txt.Contains('differential ADC at 6.8 V') -or $doc.checks.Count -ne 15) { throw 'Incomplete fixture record.' }
    if ($expected -eq 'FAIL' -and ($failed.Count -ne 1 -or $failed[0].Detail -notlike '*checksum*')) {
        throw 'The corrupt pump frame was not identified.'
    }
    Write-Host "$expected | $($doc.started_utc) | $textPath"
    if ($ExampleDirectory -and $expected -eq 'PASS') {
        $null = [IO.Directory]::CreateDirectory($ExampleDirectory)
        $destination = Join-Path $ExampleDirectory ('Fixture-test-' + $record[0].BaseName + '.txt')
        [IO.File]::Copy($textPath,$destination)
        Write-Host "Example: $destination"
    }
}
