# Which way does the card plug in?

**Lay the backplane flat with its three long sockets facing up and its USB-C port J7 nearest you. Hold the plug-in card upright, with its long plug pointing down and the face carrying its large components pointing away from you, toward the “FAB Backplane” logo.** All four Rev 1 plug-in cards face that same edge.

![Top and side views of card insertion. J4 is on the left, J7 is near you and J3 is at the logo edge. The card goes straight down with its components facing the logo.](images/card-insertion.svg)

## Find the slot printed on the backplane

The table uses the slot names printed on the **large backplane**. The small card has its own connector numbers. On the encoder splitter, for example, **J4** is the long plug and **J1–J3** are the small sensor connectors.

| Setup for this guide | Host J1 · nearest J7 | Host J2 · middle | Host J3 · beside the logo |
| --- | --- | --- | --- |
| First power or backplane blink test | Empty | Empty | Empty |
| Motion card by itself | Motion controller | Empty | Empty |
| Motion and encoders | Motion controller | Empty | Encoder splitter |
| Sputtering pair | Pump/gauge/USB | Alicat | Empty |

For an individual pump/gauge or Alicat check, fit just that card in its listed host slot and leave the other two slots empty.

## Seat one card

1. **Remove power.** Turn off and disconnect 24 V, unplug USB from both controllers, and disconnect powered instruments and external loads. Use the [first-power guide](README.md) to verify the rails have discharged. Complete the unplugged card’s resistance checks before inserting it.
2. **Choose the face.** On motion, find the side with the chip and white motor sockets. On the splitter, find the three white sensor sockets. On the pump card, find the green screw terminals. On Alicat, find the two metal nine-pin connectors. Turn that face toward the logo edge. The opposite face points toward the backplane’s J7.
3. **Line up both ends.** Hold the card by its edges. Center the whole plug above the selected socket. The ends of the two plastic housings should line up and their shapes should match. The column marked **1** on the host is at the J4 power-input end of every socket. If you can see the contact markings, match the plug’s **A1** end to the socket’s **A1** end.
4. **Press straight down evenly near both ends.** Stop if one end catches, the board tilts, or the housing meets a hard stop before the ends engage. Lift the card straight out, inspect for bent pins or an obstruction, and check the face and slot again. Leave power off if a pin is bent or you cannot identify the orientation.
5. **Look from both ends before powering up.** The card should stand at a right angle to the host, with both ends of the plug seated to the same depth. Recheck the host slot label. Leave external loads unplugged, restore the qualified supply and measure the card’s incoming and local rails. [Motion and encoder probe maps](../../daughterboards/micromanipulator/README.md#bring-up) · [Sputtering probe maps](../../daughterboards/sputtering/README.md#bring-up)

<img src="../../daughterboards/micromanipulator/docs/host-single-front.png" width="620" alt="KiCad assembly viewed from the FAB Backplane logo edge. The component face of the upright motion card faces the viewer in J1. The two empty sockets are between the viewer and the card.">

*View from the logo edge looking back toward J7.* The motion card is in J1. You can see its white motor sockets and chip from this side. [Full-size motion render](../../daughterboards/micromanipulator/docs/host-single-front.png) · [Sputtering pair from the logo edge](../../daughterboards/sputtering/docs/host-adjacent-front.png) · [Host contact numbering](../connector-pinout.md#orientation-and-fixed-contacts)

If installing the card changes a previously good voltage, switch off and use the [plug-in card troubleshooting table](troubleshooting.md#plug-in-cards).
