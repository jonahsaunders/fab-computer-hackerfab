FAB Computer Rev 1 USB bring-up for Windows
After first power and flashing, double-click Board-test-dashboard.cmd in
this extracted folder. Keep the files together. Pick your board and firmware,
choose its COM port, tick the fixtures already fitted, then click Run tests.
Each row shows a result and the reply, reading or next step. For a simple
first run, leave Additional tests unchecked. The LED profile asks what you
see. The serial heartbeat profile reads two messages automatically.

For a production fixture run, enter the serial on the board and the ID on the
fixture before clicking Run tests. Click Reports folder and open the latest
.txt file. It records local and UTC start and finish times, each check and its
evidence, and the result for this profile. Matching HTML and JSON files use
the same filename stem. Stopped runs and retests have their own records. A missing
required fixture leaves the setup incomplete. A hardware or firmware change
requires another run. The additional instrumented suites use Python 3.9+
with pyserial 3.5 (install with py -3 -m pip install pyserial==3.5).

Open the illustrated instructions first:
https://github.com/jonahsaunders/fab-computer-hackerfab/blob/main/docs/bring-up/flash-and-test.md

Complete the linked first-power checks before attaching a new assembly to a PC.
Use a data cable at backplane J7 or at powered motion J18.
Pump/gauge J4 is a USB host for the matcher. Never connect the PC there.

Backplane for motion/encoders: nano_host.ino.uf2
Backplane for pump/gauge or Alicat: sputter_host.ino.uf2
Motion board only, in a powered backplane: nano_card.ino.uf2

For a first LED or USB serial test, open the diagnostics folder.
Choose backplane_blink or backplane_serial for J7, or motion_blink or
motion_serial for powered J18. Copy only the selected .ino.uf2 to RP2350.
The blink image flashes D9 on the backplane or D3 on the motion board.
For the serial image, run Read-serial.cmd in the diagnostics folder.
Restore the matching first-test image above before using Test-a-board.cmd.
Illustrated steps: https://github.com/jonahsaunders/fab-computer-hackerfab/blob/main/docs/bring-up/controller-debug.md

After flashing the matching first-test image, disconnect the PC data cable, double-click Test-a-board.cmd,
choose a board and plug the cable into the port it names.
The script uses Windows PowerShell. Keep it beside the launcher.
Build information and file checksums are in BUILD.txt.

For a communication test across the installed cards, double-click
Check-card-links.cmd. Use host J7 for every phase. Check only the fixtures
already fitted. Nano checks the motion UART, I2C and encoder paths. Sputter
checks the gauge ADC, pump and both Alicat ports. For the separate Matcher
phase, flash matcher_host.ino.uf2 to host J7 and connect a validated USB CDC
endpoint to pump card J4. Restore sputter_host.ino.uf2 to J7 afterwards.
A dated JSON report is written next to the launcher for each phase.
https://github.com/jonahsaunders/fab-computer-hackerfab/blob/main/docs/bring-up/card-links.md
