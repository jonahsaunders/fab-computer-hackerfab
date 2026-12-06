# Run the board tests on Windows

The dashboard checks one wired setup at a time. For a first motion-board test, plug the PC into **backplane J7**, choose **Motion and encoders**, select the board's COM port and click **Run tests**. The dashboard checks the motion card's two connections automatically. You can do this first run with the motor and encoders disconnected.

**[Download the Windows kit](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1)** · [First-power checks](README.md) · [Card orientation](card-orientation.md) · [Flash the board from a PC](flash-and-test.md)

## Start your first run

For production testing, use the [whole-design functional checklist](functional-acceptance-checklist.md) alongside the dashboard. It includes the physical measurements and system tests that need separate records.

1. Complete the first-power checks and flash the firmware for your setup in the table below. Turn off and disconnect 24 V and USB before changing cards or fixture wiring. Leave actuators disconnected. For sputtering checks, use the read-only instrument setup with RF inhibited and process gas isolated. [Bench setup and cable guide](card-links.md)
2. In Windows Downloads, right-click the kit ZIP, open **Properties**, and choose **Unblock** if Windows offers it and you recognize the download. Select **Extract All**. Open the extracted folder and double-click **Board-test-dashboard.cmd**, beside **START-HERE.txt**. Keep the folder together.
3. Choose the entry that matches the firmware you just flashed. Close other serial monitors. Plug in the USB **data** cable, click **Refresh**, and choose the COM port that appeared. A COM port is the Windows name for a serial connection, such as **COM4**. The LED observation works without a port selection.
4. For fixture testing, enter the unit's serial in **Board ID** and the test jig's label in **Fixture ID**. Both fields are optional for bench debugging. Tick the fixtures already wired. For the first motion run with just the two boards, leave the fixtures and **Additional tests** unchecked.
5. Click **Run tests** once. Watch the result next to each connection. If **Your turn** appears, carry out the action and click the answer or enter the reading in the units shown. **Stop run** ends the sequence and saves the results so far.
6. Click **Reports folder** and open the latest **.txt** in Notepad. The top of the file shows the unit serial, fixture ID, selected profile and verdict. It records start and finish in station time with the UTC offset and in UTC. Each check includes its UTC recording time and the reply, reading or reason it stopped. The matching **.html** shows the color-coded results and the **.json** contains machine-readable data. Each attempt creates fresh files in `%LOCALAPPDATA%\HackerFab\Board tests\Reports`.

At a production station, **FAIL**, **INCOMPLETE** and **STOPPED** place the unit on hold. A **PASS** covers the selected profile and fixtures. Keep the same unit serial on a retest so both attempts can be traced. A simulated fixture record identifies its data source and marks the physical unit **UNTESTED**.

To try the complete reporting workflow without hardware, run the [fixture simulation](../../tools/bringup/tests/dashboard_fixture.ps1) from a Windows source checkout with Python installed. It checks the host, gauge ADC, pump and both gas endpoints, then repeats with a corrupt pump reply. The first run should pass and the second should fail the pump checksum. To save the passing example beside your checkout, use the following command from the repository root.

```powershell
powershell.exe -NoProfile -STA -File tools/bringup/tests/dashboard_fixture.ps1 -ExampleDirectory .
```

![Windows dashboard with four passing checks, three missing splitter fixtures, and one optional sensor not fitted](images/dashboard.png)

This example uses **simulated replies** from a host and motion card. The UART row shows that the motion firmware answered. The I²C row shows a separate two-wire connection answered. The three yellow rows tell you exactly which encoder fixtures you need to finish. The overall result stays **INCOMPLETE**.

## Choose the setup that matches your board

| Dashboard choice | PC cable and firmware | What runs |
| --- | --- | --- |
| **Motion and encoders** | Backplane J7 with `nano_host`. Motion in J1 with `nano_card`. | Host identity, motion identity over UART, tool state over I²C. With attached sensors, it checks encoder messages and asks you to move one magnet at a time. |
| **Sputter / bench fixture** | Backplane J7 with `sputter_host`. Pump/gauge in J1, Alicat in J2. | Host identity, gauge ADC and the selected pump and gas-controller links. Select this profile for gauge calibration with an isolated voltage source. |
| **Sputter / installed gauge** | Same cable and firmware, with the actual gauge attached. | Same communication checks. The optional live suite reads gauge, pump and gas telemetry. |
| **Matcher USB** | Backplane J7 with `matcher_host`. The matcher or USB CDC fixture plugs into **pump/gauge J4**. | Host identity and two advancing matcher telemetry records. The PC stays on J7. Restore `sputter_host` for the other sputtering checks. |
| **Motion / service port** | Powered motion J18 with `nano_card`. | Direct motion identity and endstop/ADC input frame. Output pulse testing is a separate opt-in below. |
| **Backplane / serial heartbeat** or **Motion / serial heartbeat** | J7 with `backplane_serial`, or powered J18 with `motion_serial`. | Reads the board name and requires two consecutive heartbeat counts. |
| **Backplane / LED blink** or **Motion / LED blink** | J7 with `backplane_blink`, or powered J18 with `motion_blink`. | Asks you to watch three cycles on backplane D9 or motion D3. The report identifies your observation as the evidence. [Find the LED](controller-debug.md) |
| **CMU / XYZ bridge** | Backplane J7 with `xyz_bridge` and motion with `cmu_xyz`. | Runs the XYZ suite, reads position and asks you to move the uncoupled joint 0 sensor. Build these two images separately. [Build instructions](../../tools/bringup/README.md#build-firmware) |

A board runs one firmware image at a time. To collect blink, heartbeat and communication results for the same board, keep the same **Board ID**, flash each image in turn, select its profile and run again. The console utilities remain available in the kit. The dashboard uses the same board and link probes, reads heartbeat messages for a bounded interval and runs the actual instrumented test scripts.

## Add instrumented measurements

The standard dashboard uses Windows PowerShell. **Additional tests** and **CMU / XYZ bridge** also require Python 3.9 or later with pyserial. Install Python on the PC, open PowerShell, and run the following once. If your installation exposes `python` instead of `py`, use `python -m pip install pyserial==3.5`. [Python for Windows](https://www.python.org/downloads/windows/)

```powershell
py -3 -m pip install pyserial==3.5
```

Select the appropriate **Additional tests** checkbox before starting. The dashboard opens the existing [functional test suite](../../tools/bringup/functional_test.py), displays each check and collects its prompts in the same window. The full motion suite needs all four encoder sensors, an endstop, a voltage fixture and a meter. The full sputtering suites need the pump and both gas endpoints plus the gauge or its substitute. The first failed measurement stops the instrumented sequence and stays visible in the report. [Motion fixture procedure](../../daughterboards/micromanipulator/README.md#bring-up) · [Sputtering fixture procedure](../../daughterboards/sputtering/README.md#bring-up)

For **output pulses**, choose **Motion / service port** and explicitly select the dummy-load test. Disconnect all actuators and fit the specified isolated loads and scope before confirming. For each pulse, the dashboard waits for you to arm the scope. Enter the measured signed voltage, pulse width in milliseconds and idle voltage. A completed serial command alone cannot verify the pulse.

## Read a result and decide what to do

| Result | What to do |
| --- | --- |
| **PASS** | Read the evidence alongside that test. For a physical observation, the row identifies what you confirmed. |
| **FAIL** | Start with the first failing row. Check the named cable, firmware or measurement, fix it and rerun. Independent communication paths can still report their own results. |
| **NEEDS FIXTURE** | The required endpoint was left unchecked. Fit the named fixture with power disconnected, tick it and rerun. |
| **NOT FITTED** | The optional rotation sensor was left unchecked. This row can be omitted from a passing run. |
| **BLOCKED** | A prerequisite failed or a selected suite is missing its fixtures or Python setup. Resolve the named cause first. |
| **STOPPED** | The operator stopped the run. Earlier completed results are retained. |

If the port is missing, confirm the socket and data cable, then click **Refresh**. If the port is busy, close the other serial reader. If the wrong firmware answers, flash the image listed for that profile. [Illustrated troubleshooting guide](troubleshooting.md)

[Dashboard launcher](../../tools/bringup/Board-test-dashboard.cmd) · [Windows interface](../../tools/bringup/board_test_gui.ps1) · [Board and link runner](../../tools/bringup/dashboard_worker.ps1) · [Instrumented test adapter](../../tools/bringup/dashboard_functional.py)
