#requires -Version 5.1
# Run with Windows PowerShell in STA. No physical port is opened by these tests.
param([string]$Screenshot)
$ErrorActionPreference = 'Stop'
# Exercise the UTF-8 signature produced by some Windows console hosts.
[Console]::InputEncoding = [Text.UTF8Encoding]::new($true)
. (Join-Path $PSScriptRoot '../board_test_gui.ps1')
$reportRoot = Join-Path ([IO.Path]::GetTempPath()) ('fab-dashboard-' + [guid]::NewGuid().ToString('N'))
function Assert($Condition, $Message) { if (!$Condition) { throw $Message } }
function Wait-For($Condition) {
    $until=[datetime]::UtcNow.AddSeconds(15)
    while (!(& $Condition) -and [datetime]::UtcNow -lt $until) {
        Poll-Worker
        Start-Sleep -Milliseconds 25
    }
    Assert (& $Condition) 'Worker did not reach the expected state.'
}
$ui.BoardID.Text='UI test <bench>'
$ui.FixtureID.Text='FIX-17'
$ui.ProfileBox.SelectedIndex=[array]::IndexOf(@($profiles.Keys),'HostBlink')
Assert (!$ui.PortBox.IsEnabled) 'LED observation should run without a COM port.'
foreach ($answer in $true,$false) {
    Start-Run
    Wait-For { $run.prompt -eq 'observe' }
    Assert ($ui.RunStatus.Text -eq 'Waiting for you') 'Prompt missing.'
    Send-Answer $answer
    Wait-For { !$run.active }
    $expected=if ($answer) { 'PASS' } else { 'FAIL' }
    Assert ($ui.RunStatus.Text -eq $expected) "Unexpected LED outcome: $($ui.RunStatus.Text) - $($rows[0].Detail)"
    Assert ($rows[0].Status -eq $expected) 'Missing result row.'
}
Start-Run
Wait-For { $run.prompt }
Stop-Run
Assert ($ui.RunStatus.Text -eq 'STOPPED' -and $rows[0].Status -eq 'STOPPED') 'Cancel lost status.'
$jsonFiles=@(Get-ChildItem -LiteralPath $reportRoot -Filter '*.json')
Assert ($jsonFiles.Count -eq 3) 'Expected three independent reports.'
foreach ($file in $jsonFiles) {
    $doc=Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json
    $html=[IO.File]::ReadAllText([IO.Path]::ChangeExtension($file.FullName,'html'))
    $txt=[IO.File]::ReadAllText([IO.Path]::ChangeExtension($file.FullName,'txt'))
    Assert ($doc.fixture_id -eq 'FIX-17' -and $txt.Contains('FIX-17')) 'Fixture ID missing.'
    Assert ($txt.Contains("Profile result    $($doc.outcome)") -and $txt.Contains($doc.checks[0].RecordedUtc)) 'TXT result differs from JSON.'
    Assert ($txt.Contains($doc.started_utc) -and $txt.Contains($doc.finished_utc)) 'Run timestamps missing.'
    Assert ($doc.checks[0].RecordedUtc -ge $doc.started_utc -and $doc.checks[0].RecordedUtc -le $doc.finished_utc) 'Result time outside run.'
    Assert ($doc.profile -eq 'HostBlink' -and $doc.checks.Count -eq 1) 'Incorrect report.'
    Assert ($html.Contains('&lt;bench&gt;')) 'Board ID must be escaped in HTML.'
}

$ui.ProfileBox.SelectedIndex=0
$ui.PortBox.ItemsSource=@()
Start-Run
Assert (!$run.active -and $ui.Footer.Text -like 'Select the board port*') 'Missing port should leave Run available.'
$unused='COM65534'
Assert ($unused -notin [IO.Ports.SerialPort]::GetPortNames()) 'Reserved negative-test COM port is in use.'
$ui.PortBox.ItemsSource=@($unused)
$ui.PortBox.SelectedIndex=0
$ui.Advanced.IsChecked=$true
Start-Run
Wait-For { !$run.active }
Assert ($ui.RunStatus.Text -eq 'FAIL') 'An unavailable port must fail.'
Assert (($rows | Where-Object Name -eq 'Open serial port').Status -eq 'FAIL') 'Port failure missing.'
Assert (($rows | Where-Object Name -eq 'Instrumented tests').Status -eq 'BLOCKED') 'Instrumented tests must be gated.'

# Use the real link probes and result renderer with deterministic replies.
. (Join-Path $PSScriptRoot '../dashboard_worker.ps1')
$fake=[pscustomobject]@{ Last=''; Replies=@{ID='FAB1 NANO_HOST';CARD='FAB1 NANO_CARD';TOOL='TOOL 1 3'} }
$fake | Add-Member ScriptMethod WriteLine { param($command) $this.Last=$command }
$fake | Add-Member ScriptMethod ReadLine { return $this.Replies[$this.Last] }
foreach ($mode in 'Nano','Matcher','Sputter','SputterLive') {
    $items=@(Get-Plan $mode $false)
    $linkMode=if ($mode -eq 'SputterLive') { 'Sputter' } else { $mode }
    $actual=@(Get-CardLinkResults $fake $linkMode @() 6>$null | ForEach-Object link)
    Assert (($actual -join '|') -ceq ($items[1..($items.Count-1)] -join '|')) "Stale GUI test names for $mode."
}
$heartbeat=[pscustomobject]@{ Data=[Collections.Generic.Queue[string]]::new() }
$heartbeat | Add-Member ScriptMethod ReadLine { $this.Data.Dequeue() }
foreach ($tick in '4294967295','0') { $heartbeat.Data.Enqueue("FAB motion J18 | heartbeat $tick") }
Assert ((Test-Heartbeat $heartbeat 'motion J18') -like '*4294967295, 0*') 'Counter rollover failed.'
foreach ($tick in '4','4') { $heartbeat.Data.Enqueue("FAB motion J18 | heartbeat $tick") }
$stale=$false
try { $null=Test-Heartbeat $heartbeat 'motion J18' } catch { $stale=$true }
Assert $stale 'A stale heartbeat must fail.'

if ($Screenshot) {
    $ui.Advanced.IsChecked=$false; $ui.BoardID.Text='Simulated bench'
    $ui.PortBox.ItemsSource=@('COM4'); $ui.PortBox.SelectedIndex=0
    $ui.PortHelp.Text='Example COM port for this simulated run.'
    Show-Plan
    Set-Result 'Open serial port' PASS 'Simulated COM4 connection.'
    Get-CardLinkResults $fake Nano @() 6>$null | ForEach-Object { Set-Result $_.link $_.status $_.detail }
    $ui.RunStatus.Text='INCOMPLETE'
    $ui.Footer.Text='Example run with simulated replies'
    $window.Height=820
    $window.Content.Background=$window.Background
    $window.Show()
    $window.UpdateLayout()
    $window.Dispatcher.Invoke([Action]{},[Windows.Threading.DispatcherPriority]::ApplicationIdle)
    $frame=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$window.Content.ActualWidth,[int]$window.Content.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $frame.Render($window.Content)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($frame))
    $stream=[IO.File]::Create($Screenshot)
    try { $encoder.Save($stream) } finally { $stream.Dispose(); $window.Close() }
}
Write-Host 'Dashboard, operator input, report, cancellation and failure checks passed.'
