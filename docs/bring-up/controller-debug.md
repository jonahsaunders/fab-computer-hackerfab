# Blink a light and read a message from your first controller

You can answer two questions before adding any equipment. Does the chip run a program? Its LED will blink. Can it send data to your computer? Its name and a rising count will appear on screen. Try the **backplane first**. The motion controller is the only other Rev 1 board with its own microcontroller.

**Using a Windows PC?** Start with the ready-made files below. If you want to change the program yourself, first get the stock serial message working, then [edit, build and flash your own message](#change-the-program-on-your-pc).

## 1. Get the files

[Download the Windows USB bring-up kit (ZIP)](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1). In Downloads, right-click the ZIP, choose **Properties**, and select **Unblock** if Windows offers it and you recognize the download. Choose **Extract All**, then open the extracted folder. Open **diagnostics** inside it. If you see only three firmware files and no diagnostics folder, download and extract the linked kit into a fresh folder.

![Two folder views showing the diagnostics folder in the extracted kit and its four UF2 files and serial reader.](images/debug-kit.svg)

A **UF2** is the ready-to-copy program for a board. The **.ino** link in each row opens the human-readable Arduino sketch in the repository. The four sketches live in `tools/bringup/firmware/`, each in a folder matching the sketch name. You can run both tests without installing Arduino or Python.

| Board and PC socket | Test | File to copy from `diagnostics/` | Source script |
| --- | --- | --- | --- |
| Backplane **J7** | Blink D9 | `backplane_blink.ino.uf2` | [backplane_blink.ino](../../tools/bringup/firmware/backplane_blink/backplane_blink.ino) |
| Backplane **J7** | Print over USB | `backplane_serial.ino.uf2` | [backplane_serial.ino](../../tools/bringup/firmware/backplane_serial/backplane_serial.ino) |
| Motion **J18** | Blink D3 | `motion_blink.ino.uf2` | [motion_blink.ino](../../tools/bringup/firmware/motion_blink/motion_blink.ino) |
| Motion **J18** | Print over USB | `motion_serial.ino.uf2` | [motion_serial.ino](../../tools/bringup/firmware/motion_serial/motion_serial.ino) |

## 2. Find your USB socket, buttons and LED

**Backplane.** Complete the [first-power checks](README.md) with someone familiar with a bench supply. Leave the three card sockets empty. Connect a known USB **data** cable from the PC to **J7**. With the sockets at the top, find the tiny LED marked **D9** just right of the BOOT button. D10 sits just above it.

![Backplane component side. J7 is at the bottom. SW1 is BOOT, SW2 is RESET, and marker 4 points to D9, the lower of the two adjacent LEDs.](images/flash-backplane.svg)

**Motion controller.** First load `nano_host.ino.uf2` from the kit's top folder onto the bare backplane using the copy steps below. This prepares the host to share its connections with the motion card. Remove USB and 24 V, verify discharge, and complete the [unpowered and powered motion-card checks](../../daughterboards/micromanipulator/README.md#motion-controller-probe-map) with **only motion in host J1**, the socket nearest the host chip. Face the motion card’s white motor sockets toward the “FAB Backplane” logo. [See the insertion diagram](card-orientation.md). Leave motors, heater, vacuum and sensors unplugged. With power restored through the backplane, connect the PC to **motion J18**. The motion card needs backplane power even while USB is connected.

![Motion component side. J18 is on the left edge. SW2 is BOOT, SW1 is RESET, and marker 4 points to D3, level with RESET.](images/flash-motion.svg)

The pump/gauge, Alicat and encoder splitter boards use the [individual board checks](flash-and-test.md#5-test-one-pcb). Keep the PC cable away from **pump/gauge J4**, which supplies USB power to an instrument.

## 3. Flash the blink program

Flashing replaces the program on the controller connected to the PC. Connect only the USB cable for the controller you are testing.

1. Open **File Explorer → This PC**. On the board, **hold BOOT**, tap and release **RESET**, then release **BOOT**. A new drive called **RP2350** should appear. Open it and find **INFO_UF2.TXT**. The drive letter can vary.
2. In the extracted **diagnostics** folder, select the **blink** UF2 from your board's row above. Press **Ctrl+C**, open the **RP2350** drive, and press **Ctrl+V**. Keep power and USB connected until the copy finishes. The drive will normally disappear as the board restarts.
3. Watch **D9** on the backplane or **D3** on motion for three cycles. Expect **half a second on, half a second off**. Record which LED you saw. A steady power light elsewhere on the board can stay on throughout the test.

## 4. Flash the serial program and read it on Windows

1. Repeat the BOOT/RESET sequence on the **same controller**. In a second File Explorer window open the extracted **diagnostics** folder. Select **backplane_serial.ino.uf2** for J7 or **motion_serial.ino.uf2** for powered J18. Press **Ctrl+C**, open the **RP2350** drive that contains **INFO_UF2.TXT**, and press **Ctrl+V**. Wait for the copy to finish and the drive to disappear.

   ![File Explorer shows the backplane serial UF2 selected in diagnostics, and the RP2350 drive open in a second window.](images/pc-flash-serial.svg)

2. Right-click **Start → Device Manager**. Expand **Ports (COM & LPT)**. To identify the board, unplug just its PC data cable, see which COM entry disappears, and plug the cable back into the same socket. Read the returning port name, for example **COM4**.
3. In **diagnostics**, double-click **Read-serial.cmd**. At the prompt, type your port name and press **Enter**. Keep the window open. Expect a new line about once a second. Your first number may differ.

   ![Device Manager shows an example COM4 entry. Read-serial.cmd on that port displays increasing backplane heartbeat lines.](images/pc-serial-reader.svg)

| Backplane on J7 | Motion controller on J18 |
| --- | --- |
| `FAB backplane J7 \| heartbeat 1` | `FAB motion J18 \| heartbeat 1` |
| `FAB backplane J7 \| heartbeat 2` | `FAB motion J18 \| heartbeat 2` |

4. Once you see the correct board name and two increasing numbers, close the reader. This checks the controller and its USB connection. Use the rail measurements and board-specific tests to check the rest of the assembly.

## Change the program on your PC

Try this after the stock heartbeat works. You will change one line of the backplane program, compile it on Windows, then see your own words arrive over USB. The same steps work for the motion controller with the filenames in the table.

![Backplane edit-and-build example showing the message in Notepad, the PowerShell build command and the new UF2 filename.](images/pc-build-sketch.svg)

1. Download and extract the [repository source ZIP that includes these sketches](https://github.com/jonahsaunders/fab-computer-hackerfab/archive/1555f043f906bbc837c93067c29227213cb63d8c.zip). The small USB kit contains the compiled programs and the reader. Keep that kit handy. Install [Python 3.9 or newer for Windows](https://www.python.org/downloads/windows/) and [Arduino CLI for Windows](https://arduino.github.io/arduino-cli/latest/installation/). The first build downloads the RP2350 board support package.
2. In the extracted **source**, open **tools → bringup**. You should see **build_firmware.py** next to the **firmware** folder. Click File Explorer’s address bar, type `powershell`, and press **Enter**. In that window run `py -3 --version` and `arduino-cli version`. Each should print a version. If Python is installed as `python` on your PC, check `python --version` and use `python` in place of `py -3` below. If the CLI cannot be found, finish its PATH setup and reopen PowerShell.
3. For the bare host, enter `notepad .\firmware\backplane_serial\backplane_serial.ino`. In the line below, change **heartbeat** to **hello from my PC**. Keep the quotation marks and the space before the closing quote. Press **Ctrl+S**.

   ```cpp
   Serial.print("FAB backplane J7 | hello from my PC ");
   ```

4. In the same PowerShell window, run the build command for your board. Wait for it to finish and print the UF2 path. The helper selects the project’s RP2350B, flash size and USB settings.

   | Board | Sketch in `firmware` | Build command from `tools\bringup` | New UF2 in `tools\bringup` |
   | --- | --- | --- | --- |
   | Backplane | [backplane_serial.ino](../../tools/bringup/firmware/backplane_serial/backplane_serial.ino) | `py -3 build_firmware.py --install backplane_serial` | `build\backplane_serial\backplane_serial.ino.uf2` |
   | Motion | [motion_serial.ino](../../tools/bringup/firmware/motion_serial/motion_serial.ino) | `py -3 build_firmware.py --install motion_serial` | `build\motion_serial\motion_serial.ino.uf2` |

5. Close the serial reader. Use the target board’s [BOOT and RESET buttons](#2-find-your-usb-socket-buttons-and-led) to bring back the **RP2350** drive. Copy the **new UF2 from the build folder** onto the drive. The file in the downloaded USB kit still contains the original program.
6. When the board restarts, reopen **diagnostics/Read-serial.cmd** from the USB kit. For the backplane example you should see **FAB backplane J7 | hello from my PC 1**, followed by a higher count. For motion, retain the sketch’s **FAB motion J18** prefix when editing. Restore the board’s first-test firmware below once you finish.

## 5. Restore the program for your setup

Repeat the BOOT/RESET and copy procedure, this time using a UF2 from the **top folder** of the extracted kit. Choose **nano_host.ino.uf2** for the bare backplane or the motion/encoder system, **sputter_host.ino.uf2** for the backplane in the sputtering system, and **nano_card.ino.uf2** for the motion controller. Once each controller in your setup has its intended program, follow [Test one PCB](flash-and-test.md#5-test-one-pcb) and open **Test-a-board.cmd** in the top folder.

## If the test stops here

[LED and serial problems with fixes and expected results](troubleshooting.md#led-and-serial-tests) · [USB drive and flashing problems](troubleshooting.md#usb-and-flashing)

| What you see | What to try |
| --- | --- |
| No RP2350 drive | Try a cable that has transferred files. Match J7 or powered J18 and both switch numbers to the diagram. Repeat the button sequence. |
| Drive disappears but the LED stays steady or dark | Verify the **blink** filename, USB socket and exact LED label. On motion, check backplane power. Repeat the blink copy before moving on. |
| Reader lists no ports | Check that the serial UF2 finished copying and the board has rebooted. Check Device Manager while reconnecting the data cable. |
| Port busy or no lines | Close the board checker and any other serial monitor. Match the disappearing COM entry and the serial UF2 to this board, then reopen the reader. |
| The name belongs to the other board | Use the map to identify the socket and reload the matching serial UF2. The name comes from the firmware file you copied. |
| Board checker reports an unrecognized program | Restore the first-test UF2 in step 5 before running the checker. |

On the ordered Rev 1 boards, the backplane LED is wired from GPIO34 through R53 to D9, and the motion LED from GPIO25 through R9 to D3. Each lights when its pin goes high. [Backplane design](../../hardware/backplane/HackerfabBackplane.kicad_pcb) · [Motion design](../../daughterboards/micromanipulator/hardware/daughterboard/FabNanoDaughterboard.kicad_pcb)

The Windows reader lives beside its launcher in the kit. [Reader source](../../tools/bringup/read_serial.ps1) · [Launcher source](../../tools/bringup/Read-serial.cmd) · [Build these sketches yourself](../../tools/bringup/README.md#build-firmware)
