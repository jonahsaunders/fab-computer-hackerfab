#requires -Version 5.1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
$base = $PSScriptRoot
$xaml = [xml](Get-Content -Raw -Encoding UTF8 (Join-Path $base 'dashboard.xaml'))
$window = [Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($xaml))
$ui = @{}
foreach ($element in $xaml.SelectNodes('//*[@Name]')) {
    $ui[$element.Name] = $window.FindName($element.Name)
}
$profiles = [ordered]@{
    Nano = @('Motion and encoders','PC to backplane J7. Flash nano_host to J7 and nano_card to powered motion J18. Return the PC cable to J7.','nano','Endstop, reference voltages and all four encoders')
    Sputter = @('Sputter / bench fixture','PC to backplane J7 with sputter_host. Pump/gauge in J1, Alicat in J2. Use an isolated voltage fixture for calibration.','sputter','Gauge calibration, pump and both gas ports')
    SputterLive = @('Sputter / installed gauge','PC to backplane J7 with sputter_host. Keep RF inhibited and gas isolated. Use the installed gauge for the read-only live test.','sputter-live','Live gauge, pump and both gas readings')
    Matcher = @('Matcher USB','PC to backplane J7 with matcher_host. Pump/gauge J4 goes to the RF-disabled matcher or CDC fixture.','matcher','Run the matcher acceptance script')
    Motion = @('Motion / service port','PC to powered motion J18 with nano_card. Leave actuators unplugged. Output tests require prewired dummy loads and a scope.','outputs','Test output pulses on isolated dummy loads')
    XYZ = @('CMU / XYZ bridge','PC to backplane J7 with xyz_bridge and cmu_xyz on motion. Uncouple the joint 0 sensor. Build these two images separately.','xyz','M50 position and M51 joint feedback')
    HostSerial = @('Backplane / serial heartbeat','PC to backplane J7. Flash diagnostics/backplane_serial.ino.uf2.','','')
    MotionSerial = @('Motion / serial heartbeat','PC to powered motion J18. Flash diagnostics/motion_serial.ino.uf2.','','')
    HostBlink = @('Backplane / LED blink','Flash diagnostics/backplane_blink.ino.uf2 at J7. Locate LED D9 on the backplane.','','')
    MotionBlink = @('Motion / LED blink','Flash diagnostics/motion_blink.ino.uf2 at powered J18. Locate LED D3 on the motion card.','','')
}
$fixtureNames = [ordered]@{
    Splitter='Three splitter sensors on J1-J3'; Rotation='Rotation sensor on motion J12'
    Pump='Pump or RS-485 emulator'; Argon='Argon RS-232 endpoint'; Oxygen='Oxygen RS-232 endpoint'
    Matcher='Matcher or USB CDC fixture'
}
$rows = [Collections.ObjectModel.ObservableCollection[object]]::new()
$ui.Results.ItemsSource = $rows
$run = $null
$proc = $null
$reportRoot = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'HackerFab\Board tests\Reports'
$timer = [Windows.Threading.DispatcherTimer]::new()
$timer.Interval = [TimeSpan]::FromMilliseconds(75)
$palette = @{
    PASS=@('#D9EFE0','#155336'); FAIL=@('#FBE0DF','#8F2928'); RUNNING=@('#D9EBF5','#20536C')
    'NEEDS FIXTURE'=@('#FFF0C8','#684B0D'); BLOCKED=@('#FFF0C8','#684B0D'); STOPPED=@('#F1E4D8','#6E4126')
}

function Get-Mode { @($profiles.Keys)[$ui.ProfileBox.SelectedIndex] }

function Set-Result($Name, $Status, $Detail) {
    $r = $rows | Where-Object Name -CEQ $Name | Select-Object -First 1
    $colors = $palette[$Status]
    if (!$colors) { $colors = @('#E8EDEC','#465951') }
    $recorded = if ($Status -notin 'QUEUED','RUNNING') { [datetime]::UtcNow.ToString('o') }
    if (!$r) {
        $r = [pscustomobject]@{ Name=$Name; Status=$Status; Detail=$Detail; RecordedUtc=$recorded; Shade=$colors[0]; Ink=$colors[1] }
        $rows.Add($r)
    } else {
        $r.Status=$Status; $r.Detail=$Detail; $r.RecordedUtc=$recorded; $r.Shade=$colors[0]; $r.Ink=$colors[1]
        $ui.Results.Items.Refresh()
    }
    if ($run -and $run.active) { $ui.Results.ScrollIntoView($r) }
    $passed = @($rows | Where-Object Status -eq PASS).Count
    $failed = @($rows | Where-Object Status -eq FAIL).Count
    $pending = @($rows | Where-Object { $_.Status -in 'QUEUED','RUNNING' }).Count
    $other = $rows.Count - $passed - $failed - $pending
    $ui.Counts.Text = "$passed passed     $failed failed     $other untested     $pending pending"
}

function Get-Plan($Mode, $WithSuite) {
    if ($Mode -like '*Blink') { 'LED blink'; return }
    if ($Mode -ne 'XYZ') { 'Open serial port' }
    if ($Mode -like '*Serial') { 'Serial heartbeat'; return }
    if ($Mode -eq 'Motion') { 'Motion service port and inputs' }
    if ($Mode -in 'Nano','Matcher','Sputter','SputterLive') { 'PC USB -> backplane J7' }
    if ($Mode -eq 'Nano') {
        'Host J1 UART -> motion'
        'Host I2C0 -> motion at 0x10'
        foreach ($n in 1..3) { "Motion SPI0 -> splitter J$n" }
        'Motion local SPI1 -> rotation sensor J12'
    }
    if ($Mode -like 'Sputter*') {
        'Host I2C0 -> pump/gauge ADC at 0x48'
        'Host J1 UART0 + direction -> pump RS-485'
        'Host J2 UART1 -> Alicat J2 (Ar RS-232)'
        'Host J2 PIO serial -> Alicat J3 (O2 RS-232)'
    }
    if ($Mode -eq 'Matcher') { 'Host PIO USB -> pump card J4 -> matcher CDC' }
    if ($WithSuite) { 'Instrumented tests' }
}

function Show-Plan {
    $rows.Clear()
    foreach ($test in Get-Plan (Get-Mode) $ui.Advanced.IsChecked) { Set-Result $test QUEUED '' }
    $ui.RunStatus.Text = 'Ready to test'
}

function Set-Profile {
    $mode = Get-Mode
    $data = $profiles[$mode]
    $ui.Wiring.Text = $data[1]
    $ui.AdvancedText.Text = $data[3]
    $ui.Advanced.IsEnabled = $mode -ne 'XYZ'
    $ui.Advanced.IsChecked = $mode -eq 'XYZ'
    $show = if ($data[2]) { 'Visible' } else { 'Collapsed' }
    $ui.ExtraLabel.Visibility = $show
    $ui.Advanced.Visibility = $show
    $ui.Fixtures.Children.Clear()
    $choices = switch ($mode) {
        Nano { 'Splitter'; 'Rotation' }
        { $_ -like 'Sputter*' } { 'Pump'; 'Argon'; 'Oxygen' }
        Matcher { 'Matcher' }
    }
    foreach ($id in $choices) {
        $box = [Windows.Controls.CheckBox]::new()
        $box.Content = $fixtureNames[$id]
        $box.Tag = $id
        $null = $ui.Fixtures.Children.Add($box)
    }
    $ui.FixtureLabel.Visibility = if ($choices) { 'Visible' } else { 'Collapsed' }
    $ui.PortBox.IsEnabled = $mode -notlike '*Blink'
    $ui.RefreshPorts.IsEnabled = $ui.PortBox.IsEnabled
    Refresh-SerialPorts
    Show-Plan
}

function Refresh-SerialPorts {
    $previous = $ui.PortBox.SelectedItem
    $ports = @([IO.Ports.SerialPort]::GetPortNames() | Sort-Object -Unique)
    $ui.PortBox.ItemsSource = $ports
    if ($previous -and $previous -in $ports) { $ui.PortBox.SelectedItem = $previous }
    elseif ($ports.Count -eq 1) { $ui.PortBox.SelectedIndex = 0 }
    $ui.PortHelp.Text = if (!$ui.PortBox.IsEnabled) { 'This check uses your observation of the LED.' }
        elseif (!$ports.Count) { 'No port found. Connect the board with a USB data cable and click Refresh.' }
        else { 'Choose the COM port that appears when you plug in the board.' }
}

function Start-Worker($Exe, $Arguments, $Stage) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName=$Exe; $info.Arguments=$Arguments; $info.WorkingDirectory=$base
    $info.UseShellExecute=$false; $info.CreateNoWindow=$true
    $info.RedirectStandardInput=$true; $info.RedirectStandardOutput=$true; $info.RedirectStandardError=$true
    $info.StandardOutputEncoding=[Text.Encoding]::UTF8
    $info.StandardErrorEncoding=[Text.Encoding]::UTF8
    $info.EnvironmentVariables['PYTHONIOENCODING']='utf-8'
    $info.EnvironmentVariables['PYTHONDONTWRITEBYTECODE']='1'
    $script:proc = [Diagnostics.Process]::Start($info)
    $run.stage=$Stage; $run.line=$proc.StandardOutput.ReadLineAsync(); $run.errors=$proc.StandardError.ReadToEndAsync()
    $run.eof=$false
}

function Start-Functional {
    $suite = $profiles[$run.mode][2]
    $required = switch ($suite) {
        'nano' { 'Splitter'; 'Rotation' }
        { $_ -in 'sputter','sputter-live' } { 'Pump'; 'Argon'; 'Oxygen' }
        'matcher' { 'Matcher' }
    }
    $missing = @($required | Where-Object { $_ -and $_ -notin $run.fitted })
    if ($missing.Count) {
        Set-Result 'Instrumented tests' BLOCKED ("This full suite requires these connected fixtures: " + ($missing -join ', ') + '. Select them after fitting them, then rerun.')
        Finish-Run
        return
    }
    $launcher = Get-Command py.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $prefix = '-3 '
    if (!$launcher) {
        $launcher = Get-Command python.exe -CommandType Application -ErrorAction SilentlyContinue |
            Where-Object { $_.Source -notlike '*\Microsoft\WindowsApps\*' } | Select-Object -First 1
        $prefix = ''
    }
    if (!$launcher) {
        Set-Result 'Instrumented tests' BLOCKED 'Install Python 3.9+ and pyserial as described in the dashboard guide.'
        Finish-Run
        return
    }
    Set-Result 'Instrumented tests' RUNNING 'Running the fixture acceptance script.'
    Start-Worker $launcher.Source ($prefix + '-u "' + (Join-Path $base 'dashboard_functional.py') + '" ' + $suite + ' ' + $run.port) 'fixture'
}

function Handle-Message($Event) {
    switch -CaseSensitive ($Event.type) {
        'result' {
            Set-Result $Event.name $Event.status $Event.detail
        }
        'ready' { $run.ready=$true }
        'traffic' { $run.traffic.Add(@($Event.name,$Event.detail)) }
        'prompt' {
            $run.prompt=$Event.status
            $ui.RunStatus.Text='Waiting for you'
            $ui.Question.Text=$Event.detail
            $ui.AskBox.Visibility='Visible'
            $ui.Answer.Text=''
            $ui.Answer.Visibility=if ($Event.status -eq 'number') { 'Visible' } else { 'Collapsed' }
            $ui.Negative.Visibility=if ($Event.status -eq 'observe') { 'Visible' } else { 'Collapsed' }
            $ui.Confirm.Content=if ($Event.status -eq 'observe') { 'Yes, it blinked' } elseif ($Event.status -eq 'number') { 'Submit reading' } else { 'Done, continue' }
            if ($Event.status -eq 'number') { $null=$ui.Answer.Focus() }
        }
        default { throw "Unexpected worker event '$($Event.type)'." }
    }
}

function Send-Answer([bool]$Yes) {
    if (!$proc -or !$run.prompt) { return }
    $value = if ($Yes) { 'yes' } else { 'no' }
    if ($run.prompt -eq 'number') {
        $n = 0.0
        if (![double]::TryParse($ui.Answer.Text,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::CurrentCulture,[ref]$n) -and
            ![double]::TryParse($ui.Answer.Text,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n)) {
            $ui.Footer.Text='Enter a number in the units shown.'; return
        }
        if ([double]::IsNaN($n) -or [double]::IsInfinity($n)) { $ui.Footer.Text='Enter a finite meter reading.'; return }
        $value=$n.ToString('R',[Globalization.CultureInfo]::InvariantCulture)
    }
    $proc.StandardInput.WriteLine($value)
    $proc.StandardInput.Flush()
    $run.prompt=$null; $ui.AskBox.Visibility='Collapsed'; $ui.RunStatus.Text='Testing'; $ui.Footer.Text=''
}

function Save-Report($Outcome) {
    $finished = [datetime]::UtcNow
    $recordType = if ($run.simulated) { 'SIMULATION' } else { 'BENCH RUN' }
    $disposition = if ($run.simulated) { 'UNTESTED - no physical production unit was connected.' }
        elseif ($Outcome -eq 'FAIL') { 'HOLD - investigate the failed checks and retest the unit.' }
        elseif ($Outcome -ne 'PASS') { 'HOLD - complete the selected checks and retest the unit.' }
        elseif (!$run.board -or !$run.fixtureId) { 'UNASSIGNED - a production record needs a unit serial and fixture ID.' }
        else { 'Selected profile passed. Apply the remaining acceptance steps for this unit.' }
    $kitRevision = 'Source checkout'
    $manifest = Join-Path $base 'BUILD.txt'
    if (Test-Path -LiteralPath $manifest) {
        $commitLine = Select-String -LiteralPath $manifest -Pattern '^(?:Dashboard and test|Firmware and test) source commit: ([0-9a-f]{40})$' | Select-Object -First 1
        $kitRevision = if ($commitLine) { $commitLine.Matches[0].Groups[1].Value } else { 'Version unavailable' }
    }
    $doc = [ordered]@{
        started_utc=$run.start.ToString('o'); finished_utc=$finished.ToString('o'); outcome=$Outcome
        board_id=$run.board; fixture_id=$run.fixtureId; record_type=$recordType; unit_disposition=$disposition
        test_revision=$kitRevision; profile=$run.mode; port=$run.port; fixtures=@($run.fitted)
        instrumented_tests=$run.extra; checks=@($rows | Select-Object Name,Status,Detail,RecordedUtc); functional_traffic=$run.traffic.ToArray()
    }
    $null=[IO.Directory]::CreateDirectory($reportRoot)
    $stem=Join-Path $reportRoot ($run.mode+'-'+$run.start.ToString('yyyyMMdd-HHmmss-fff')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
    $utf8=[Text.UTF8Encoding]::new($false)
    $fixtureList = if ($run.fitted.Count) { $run.fitted -join ', ' } else { 'None selected' }
    $localFormat = 'yyyy-MM-dd HH:mm:ss.fff zzz'
    $lines = @(
        'HackerFab | Rev 1 fixture test record'
        "Record type       $recordType"
        if ($run.simulated) { 'Evidence source   Modeled serial replies, readings and operator responses.' }
        "Profile result    $Outcome"
        "Unit disposition  $disposition"
        ''
        "Board serial      $(if ($run.board) { $run.board } else { 'Unassigned' })"
        "Fixture ID        $(if ($run.fixtureId) { $run.fixtureId } else { 'Unassigned' })"
        "Test profile      $($profiles[$run.mode][0])"
        "Port              $(if ($run.port) { $run.port } else { 'No serial port selected' })"
        "Endpoints         $fixtureList"
        "Instrumented      $(if ($run.extra) { 'Enabled' } else { 'Off' })"
        "Test revision     $kitRevision"
        ''
        "Time zone         $([TimeZoneInfo]::Local.Id)"
        "Started locally   $($run.start.ToLocalTime().ToString($localFormat))"
        "Finished locally  $($finished.ToLocalTime().ToString($localFormat))"
        "Started UTC       $($doc.started_utc)"
        "Finished UTC      $($doc.finished_utc)"
        ''
        'Checks in test-plan order | result recorded in UTC'
        foreach ($check in $doc.checks) {
            "[$($check.Status)] $($check.Name)  |  $($check.RecordedUtc)"
            "  $($check.Detail)"
        }
    )
    [IO.File]::WriteAllLines($stem+'.txt',[string[]]$lines,$utf8)
    [IO.File]::WriteAllText($stem+'.json',($doc | ConvertTo-Json -Depth 7),$utf8)
    $body=foreach ($row in $rows) {
        '<tr><td style="color:{0};background:{1}"><b>{2}</b></td><td>{3}</td><td>{4}</td></tr>' -f $row.Ink,$row.Shade,
            [Net.WebUtility]::HtmlEncode($row.Status),[Net.WebUtility]::HtmlEncode($row.Name),[Net.WebUtility]::HtmlEncode($row.Detail)
    }
    $metadata=[Net.WebUtility]::HtmlEncode(("$recordType  |  $($run.board)  |  $($run.fixtureId)  |  $($run.mode)  |  $($run.port)  |  "+$doc.finished_utc).Trim(' ','|'))
    $html="<!doctype html><html lang='en'><meta charset='utf-8'><title>HackerFab board test report</title><style>body{font:16px 'Segoe UI',sans-serif;max-width:1050px;margin:3em auto;padding:0 1em;color:#173d36}table{width:100%;border-collapse:collapse}td,th{padding:.65em;border-bottom:1px solid #ced9d2;text-align:left}th{background:#edf3ef}</style><h1>Board tests &middot; $Outcome</h1><p>$metadata</p><table><tr><th>Result</th><th>Test</th><th>Evidence / next step</th></tr>$($body -join '')</table></html>"
    [IO.File]::WriteAllText($stem+'.html',$html,$utf8)
}

function Finish-Run([switch]$Stopped) {
    $timer.Stop()
    $run.active=$false
    $mark=if ($Stopped) { 'STOPPED' } else { 'BLOCKED' }
    $reason=if ($Stopped) { 'Run stopped by operator.' } else { 'Earlier step did not complete. Check the first failure above.' }
    foreach ($row in @($rows | Where-Object { $_.Status -in 'RUNNING','QUEUED' })) { Set-Result $row.Name $mark $reason }
    $states=@($rows | ForEach-Object Status)
    $outcome=if ($Stopped) { 'STOPPED' } elseif ($states -contains 'FAIL') { 'FAIL' }
        elseif ($states -contains 'BLOCKED' -or $states -contains 'NEEDS FIXTURE' -or $states -notcontains 'PASS') { 'INCOMPLETE' } else { 'PASS' }
    $ui.RunStatus.Text=$outcome
    $ui.AskBox.Visibility='Collapsed'
    $ui.Stop.IsEnabled=$false; $ui.Start.IsEnabled=$true; $ui.Settings.IsEnabled=$true
    try { Save-Report $outcome; $ui.Footer.Text='Saved TXT, HTML and JSON reports.' }
    catch { $ui.Footer.Text="Report save failed. $($_.Exception.GetBaseException().Message)" }
}

function Close-Worker {
    if ($proc) {
        try { if (!$proc.HasExited) { $proc.Kill(); $null=$proc.WaitForExit(2000) } }
        finally { $proc.Dispose(); $script:proc=$null }
    }
}

function Stop-Run {
    if ($run -and $run.active) { Close-Worker; Finish-Run -Stopped }
}

function Poll-Worker {
    if (!$proc) { return }
    for ($i=0; $i -lt 32 -and !$run.eof -and $run.line.IsCompleted; $i++) {
        $line=$run.line.GetAwaiter().GetResult()
        if ($null -eq $line) { $run.eof=$true; break }
        Handle-Message (ConvertFrom-Json -InputObject $line)
        $run.line=$proc.StandardOutput.ReadLineAsync()
    }
    if (!$run.eof -or !$proc.HasExited -or !$run.errors.IsCompleted) { return }
    $code=$proc.ExitCode; $err=$run.errors.GetAwaiter().GetResult().Trim()
    Close-Worker
    if ($run.stage -eq 'fixture') {
        $summary=$rows | Where-Object Name -eq 'Instrumented tests'
        if ($code -eq 0 -and $summary.Status -eq 'RUNNING') { Set-Result 'Instrumented tests' PASS 'All steps in the selected acceptance script completed.' }
        elseif ($summary.Status -eq 'RUNNING') {
            if (!$err) { $err='The fixture script exited before it returned results.' }
            Set-Result 'Instrumented tests' BLOCKED ("Check the Python 3.9+ and pyserial installation. " + $err)
        }
    } elseif ($code -ne 0 -and $err) { Set-Result 'Test runner' FAIL $err }
    if ($run.stage -eq 'native' -and $run.extra) {
        if ($run.ready -and $code -eq 0) { Start-Functional; return }
        Set-Result 'Instrumented tests' BLOCKED 'Check the PC socket and required firmware before starting the fixture suite.'
    }
    Finish-Run
}

function Start-Run {
    $mode=Get-Mode
    $portName=[string]$ui.PortBox.SelectedItem
    if ($mode -notlike '*Blink' -and $portName -notmatch '^COM[0-9]+$') {
        $ui.Footer.Text='Select the board port. Connect the USB data cable and click Refresh.'; return
    }
    Show-Plan
    $fitted=@($ui.Fixtures.Children | Where-Object IsChecked | ForEach-Object Tag)
    $script:run=@{active=$true; mode=$mode; port=$portName; board=$ui.BoardID.Text.Trim(); fixtureId=$ui.FixtureID.Text.Trim(); fitted=$fitted
        extra=[bool]$ui.Advanced.IsChecked; ready=$false; start=[datetime]::UtcNow; traffic=[Collections.Generic.List[object]]::new()}
    $ui.Settings.IsEnabled=$false; $ui.Start.IsEnabled=$false; $ui.Stop.IsEnabled=$true
    $ui.RunStatus.Text='Testing'; $ui.Footer.Text=''
    $argsLine='-NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "'+(Join-Path $base 'dashboard_worker.ps1')+'" -Profile '+$mode
    if ($portName) { $argsLine+=' -ComName '+$portName }
    if ($fitted.Count) { $argsLine+=' -FixtureList '+($fitted -join ',') }
    Start-Worker (Join-Path $PSHOME 'powershell.exe') $argsLine 'native'
    $timer.Start()
}

function Fail-Run($Message) {
    Close-Worker
    if ($run -and $run.active) { Set-Result 'Test runner' FAIL $Message; Finish-Run }
    else { $ui.Footer.Text=$Message }
}
$timer.Add_Tick({ try { Poll-Worker } catch { Fail-Run $_.Exception.GetBaseException().Message } })
$ui.ProfileBox.ItemsSource=@($profiles.Values | ForEach-Object { $_[0] })
$ui.ProfileBox.Add_SelectionChanged({ Set-Profile })
$ui.Advanced.Add_Click({ Show-Plan })
$ui.RefreshPorts.Add_Click({ Refresh-SerialPorts })
$ui.Start.Add_Click({ try { Start-Run } catch { Fail-Run $_.Exception.GetBaseException().Message } })
$ui.Stop.Add_Click({ Stop-Run })
$ui.Confirm.Add_Click({ try { Send-Answer $true } catch { Fail-Run $_.Exception.GetBaseException().Message } })
$ui.Negative.Add_Click({ try { Send-Answer $false } catch { Fail-Run $_.Exception.GetBaseException().Message } })
$ui.ReportsButton.Add_Click({
    try { $null=[IO.Directory]::CreateDirectory($reportRoot); Invoke-Item -LiteralPath $reportRoot }
    catch { $ui.Footer.Text=$_.Exception.GetBaseException().Message }
})
$window.Add_Closing({ Stop-Run })
$ui.ProfileBox.SelectedIndex=0
if ($MyInvocation.InvocationName -ne '.') { $null=$window.ShowDialog() }
