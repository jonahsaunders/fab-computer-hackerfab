# FAB Computer · HackerFab

A reusable power and control backplane with plug-in boards for HackerFab tools.

[Software](#software) · [Revision 1](#revision-1) · [Bring-up](#bring-up) · [Backplane](#backplane) · [Motion controller](#motion-controller) · [Encoder splitter](#encoder-splitter) · [Sputtering cards](#sputtering-cards) · [Plug-in assembly](#plug-in-assembly) · [Enclosure](#enclosure)

## Software

**First board?** Start with the [illustrated first-power checks](docs/bring-up/README.md). Then [blink the onboard LED and read your first USB serial message](docs/bring-up/controller-debug.md). To change the code, [build and flash your own message from a PC](docs/bring-up/controller-debug.md#change-the-program-on-your-pc). Both tests use the [Windows USB kit (ZIP)](downloads/FAB-Rev1-USB-Bringup.zip?raw=1).

**Run the board tests from one window.** Open **Board-test-dashboard.cmd** in the extracted Windows kit, choose your board and click **Run tests**. Each check shows its result, the board reply or the next step. [Dashboard walkthrough and screenshot](docs/bring-up/dashboard.md)

| Where to find a script | Backplane (PC cable in J7) | Motion controller (PC cable in powered J18) |
| --- | --- | --- |
| Blink the LED | [backplane_blink.ino](tools/bringup/firmware/backplane_blink/backplane_blink.ino) | [motion_blink.ino](tools/bringup/firmware/motion_blink/motion_blink.ino) |
| Print over USB serial | [backplane_serial.ino](tools/bringup/firmware/backplane_serial/backplane_serial.ino) | [motion_serial.ino](tools/bringup/firmware/motion_serial/motion_serial.ino) |

To check an assembled stack, open **Check-card-links.cmd** in the extracted kit. It tests each populated data path through host J7 and saves a per-link report. [Card communication guide](docs/bring-up/card-links.md) · [Checker script](tools/bringup/check_card_links.ps1)

To run a sketch, extract the kit and choose its ready-to-copy UF2 from **diagnostics**. For the three cards without a microcontroller and for further checks on either controller, use the [individual board test guide](docs/bring-up/flash-and-test.md).

**[Download the Rev 1 firmware and test scripts (ZIP)](https://github.com/jonahsaunders/fab-computer-hackerfab/raw/refs/heads/main/downloads/FAB-Computer-Rev1-software-f94e7d8.zip)** · [Setup and firmware builds](tools/bringup/README.md) · [Browse the source](tools/bringup)

The ZIP contains the Python bench tests and firmware source for the sputtering controller and nanopositioner. Extract it, open a terminal in the folder containing `functional_test.py`, and run the offline check with Python 3.9 or later.

```sh
python functional_test.py selftest
```

For hardware tests, follow the [sputtering](daughterboards/sputtering/README.md#bring-up) or [nanopositioner](daughterboards/micromanipulator/README.md#bring-up) guide. The USB kit contains the first-test firmware. The system guides cover the additional firmware roles and instrumented checks.

## Revision 1

These five boards were ordered from the designs at [commit `b026dd1`](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50). [Download the complete revision (ZIP)](https://github.com/jonahsaunders/fab-computer-hackerfab/archive/b026dd1613977d3e2c2fa096ce1b872e2afbed50.zip) to open the projects and their local libraries in [KiCad 10](https://www.kicad.org/download/).

[Manufacturing guide, JLCPCB files, and part alternatives](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/README.md)

### Design files

| Board | Purpose | Open in KiCad 10 | Order files |
| --- | --- | --- | --- |
| Backplane | RP2350B host, three DIN96 slots, shared power and buses | [Project](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/hardware/backplane/HackerfabBackplane.kicad_pro) · [Schematics](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/schematics/README.md) | [Gerbers and drills](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/backplane/Gerbers.zip) · [BOM](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/backplane/BOM.csv) · [CPL](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/backplane/CPL.csv) |
| Motion controller | Bare RP2350B; XYZ motion, rotation, heater, vacuum and USB-C; 100 × 60 mm | [Project](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/hardware/daughterboard/FabNanoDaughterboard.kicad_pro) · [Schematic](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/schematic-review.pdf) | [Gerbers and drills](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/motion-controller/Gerbers.zip) · [BOM](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/motion-controller/BOM.csv) · [CPL](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/motion-controller/CPL.csv) |
| Encoder splitter | Existing backplane SPI0 to three original PH6 sensor interfaces; 100 × 26 mm | [Project](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/hardware/encoder-backplane/EncoderBackplane.kicad_pro) · [Schematic](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/encoder-backplane-schematic.pdf) | [Gerbers and drills](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/encoder-splitter/Gerbers.zip) · [BOM](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/encoder-splitter/BOM.csv) · [CPL](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/encoder-splitter/CPL.csv) |
| Sputtering pump + gauge + USB | Pump, gauge and impedance-matcher USB; 100 × 65 mm | [Project](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/hardware/pump-gauge-usb/sputtering-pump-gauge-usb.kicad_pro) · [Schematic](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/docs/sputtering-pump-gauge-usb-schematic.pdf) | [Gerbers and drills](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-pump-gauge-usb/Gerbers.zip) · [BOM](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-pump-gauge-usb/BOM.csv) · [CPL](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-pump-gauge-usb/CPL.csv) |
| Sputtering Alicat | Two Alicat flow controllers; 100 × 85 mm | [Project](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/hardware/alicat/sputtering-alicat.kicad_pro) · [Schematic](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/docs/sputtering-alicat-schematic.pdf) | [Gerbers and drills](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-alicat/Gerbers.zip) · [BOM](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-alicat/BOM.csv) · [CPL](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing/sputtering-alicat/CPL.csv) |

The motion and encoder cards are four-layer designs with no development modules. The sputtering cards are two-layer designs controlled by the host.

## Bring-up

Use the [Rev 1 functional acceptance checklist](docs/bring-up/functional-acceptance-checklist.md) to match each board function to its test, pass condition and required evidence.

[Start at the bench with an empty backplane](docs/bring-up/README.md). The guide shows the meter sockets, how to wire the supply with its output off, where to put each probe, and when to stop. After the readings pass, run the [controller LED and serial checks](docs/bring-up/controller-debug.md), then follow the instructions for your plug-in cards.

[24 V current limits and expected readings](docs/bring-up/supply-current.md) · [How to orient and seat each card](docs/bring-up/card-orientation.md) · [Bring-up problems and fixes](docs/bring-up/troubleshooting.md)

| Assembly | Bench procedure and marked probe locations |
| --- | --- |
| Backplane, both systems | [Unpowered checks, first power and rail fault isolation](docs/bring-up/README.md) · [Backplane probe map](docs/bring-up/images/backplane.png) |
| Sputtering | [Sputtering bring-up](daughterboards/sputtering/README.md#bring-up) · [Pump, gauge and USB map](docs/bring-up/images/sputtering-pump-gauge-usb.png) · [Alicat map](docs/bring-up/images/sputtering-alicat.png) |
| Nanopositioner | [Nanopositioner bring-up](daughterboards/micromanipulator/README.md#bring-up) · [Motion controller map](docs/bring-up/images/motion-controller.png) · [Encoder splitter map](docs/bring-up/images/encoder-splitter.png) |

[Functional tests and CMU firmware port](tools/bringup/README.md) · [Parts, instruments and supplier links](docs/bring-up/parts/README.md)

## Boards

### Backplane

[Full-size board render](docs/images/backplane.png) · [L3 inductor close-up](docs/images/backplane-regulator.png)

<a href="docs/images/backplane.png"><img src="docs/images/backplane.png" width="620" alt="Component side of the updated FAB Computer backplane with three DIN96 slots"></a>

*KiCad 3D render of the November 10 backplane layout with revised 12 V and 5 V buck regulator placement.*

### Motion controller

<a href="daughterboards/micromanipulator/docs/board-3d.png"><img src="daughterboards/micromanipulator/docs/board-3d.png" width="620" alt="Motion controller card with its DIN96 connector, USB-C port and motor outputs"></a>

### Encoder splitter

<a href="daughterboards/micromanipulator/docs/encoder-backplane.png"><img src="daughterboards/micromanipulator/docs/encoder-backplane.png" width="620" alt="Encoder splitter card with its DIN96 connector and three encoder ports"></a>

### Sputtering cards

<a href="daughterboards/sputtering/docs/sputtering-pump-gauge-usb-3d.png"><img src="daughterboards/sputtering/docs/sputtering-pump-gauge-usb-3d.png" width="620" alt="Sputtering pump, gauge and USB card with its DIN96 connector, two screw terminals and a USB-C port"></a>

<a href="daughterboards/sputtering/docs/sputtering-alicat-3d.png"><img src="daughterboards/sputtering/docs/sputtering-alicat-3d.png" width="620" alt="Sputtering Alicat card with a DIN96 connector and two RS-232 ports"></a>

[Card details and renders](daughterboards/sputtering/README.md) · [Card validation](daughterboards/sputtering/docs/validation.md)

## Plug-in assembly

<a href="daughterboards/micromanipulator/docs/host-adjacent-front.png"><img src="daughterboards/micromanipulator/docs/host-adjacent-front.png" width="700" alt="The motion controller and encoder splitter plugged into the backplane"></a>

*KiCad render with the motion controller in J1 and the encoder splitter in J2.* [Reverse view](daughterboards/micromanipulator/docs/host-adjacent-back.png)

<a href="daughterboards/sputtering/docs/host-adjacent-front.png"><img src="daughterboards/sputtering/docs/host-adjacent-front.png" width="700" alt="The sputtering pump, gauge and USB card in J1 and the Alicat card in J2 on the backplane, with J3 empty"></a>

*KiCad render with the pump, gauge and USB card in J1 and the Alicat card in J2.* [Reverse view](daughterboards/sputtering/docs/host-adjacent-back.png)

Use host **J1 or J2 for motion**, and another slot for the splitter. **The motion controller owns SPI0; host GPIO16–21 must remain inputs with no pulls.** Other cards must leave SPI0 undriven. See the [bus map and firmware requirements](daughterboards/micromanipulator/docs/backplane-encoder-bus.md).

The motion and encoder cards pass ERC, DRC, connectivity and schematic parity. Physical fit, actual load/thermal measurements, encoder signal integrity and firmware integration remain open. The backplane has its [separate validation record](docs/validation.md). All 5 V loads share the host's **2.5 A power-mux limit**; see [load limits](daughterboards/micromanipulator/docs/load-power-review.md).

[Card details and renders](daughterboards/micromanipulator/README.md) · [Card validation](daughterboards/micromanipulator/docs/validation.md) · [Architecture](docs/architecture.md) · [Connector pinout](docs/connector-pinout.md) · [Contributing](CONTRIBUTING.md)

## Enclosure

The Rev 03 case holds the nanopositioner backplane with the motion controller in **J1** and the encoder splitter in **J3**. Both versions leave J2 open and route the tool and encoder harnesses through separate side gates.

| Build | Download | Assembly and parts |
| --- | --- | --- |
| 3D-printed PETG | [STLs and STEP models (ZIP)](https://github.com/jonahsaunders/fab-computer-hackerfab/raw/refs/heads/main/hardware/enclosure/FAB-Computer-Enclosure-CAD.zip) | [Printed assembly](docs/enclosure/README.md#assembly-and-fit-check) · [BOM](hardware/enclosure/mechanical-bom.csv) |
| Laser-cut 3 mm cast acrylic | [DXF, SVG and STEP (ZIP)](https://github.com/jonahsaunders/fab-computer-hackerfab/raw/refs/heads/main/hardware/enclosure/FAB-Computer-Laser-Cut.zip) | [Laser-cut assembly](docs/enclosure/README.md#laser-cut-assembly-guide) · [BOM](hardware/enclosure/laser-cut-bom.csv) |

[Enclosure guide](docs/enclosure/README.md) · [Cable routing](docs/enclosure/README.md#cable-routing) · [Modeled clearances and bench checks](docs/enclosure/README.md#rev-03-fit-check)

### Printed PETG assembly

<a href="docs/enclosure/images/wired-exploded.webp"><img src="docs/enclosure/images/wired-exploded.webp" width="740" alt="Eight-step animation of the printed enclosure build. Fit the inserts and DC gland, mount the backplane, seat the J1 motion and J3 encoder cards, fit the keepers and gates, connect the harnesses and USB, then fasten the lid."></a>

*Rev 03 printed enclosure, in assembly order.* [Step-by-step instructions](docs/enclosure/README.md#assembly-and-fit-check) · [Still exploded view](docs/enclosure/images/exploded-still.webp) · [CAD cutaway and service ports](docs/enclosure/images/wired-case.webp)

### Laser-cut acrylic assembly

<a href="docs/enclosure/images/laser-cut-assembly-order.webp"><img src="docs/enclosure/images/laser-cut-assembly-order.webp" width="740" alt="Assembly animation of the laser-cut acrylic case. The floor hardware and walls go in first, followed by the backplane, J1 and J3 cards, keeper bars, cable gates, tie shelves, harnesses, USB plugs and lid."></a>

*Rev 03 laser-cut enclosure, in assembly order.* [Step-by-step instructions](docs/enclosure/README.md#laser-cut-assembly-guide) · [Illustrated steps (still)](docs/enclosure/images/assemble-laser-cut.webp)

Backplane sources: **Jonah Saunders**. Project background: **Jonah Saunders and Jacob Rohozen**. [Source history](docs/provenance.md) and [upstream licenses](daughterboards/micromanipulator/licenses/) are retained; no overall project license has been specified.
