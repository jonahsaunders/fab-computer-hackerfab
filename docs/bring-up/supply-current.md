# What should the 24 V bench supply read?

For **first power on a bare Rev 1 backplane**, set **24.0 V** and a **0.10 A (100 mA) current limit** with the output off. Leave all cards, USB cables and external loads disconnected. After startup, expect **roughly 0.015–0.040 A (15–40 mA)** on the supply’s **actual current** display. This range is a design estimate. The project has no measured first-article idle range yet.

![Example bench-supply settings and live readings. Set 24.0 V and a 0.100 A limit with the output off. After enabling it, an illustrative reading is 24.0 V, 0.025 A, CV.](images/supply-readout.svg)

## Make the first measurement

1. Complete the [power-off checks and J4 wiring steps](README.md#power-off--screen-for-shorts). Enable the supply and watch **actual volts**, **actual amps** and the **CV/CC** indicator. In CV (constant voltage), the supply holds the chosen voltage while the board draws the current it needs.
2. The input and card capacitors charge at switch-on. A brief change on the display can occur. **Switch off if the supply stays in CC, the voltage fails to reach 24 V, a part heats unexpectedly or a rail is wrong.** Disconnect power and USB, then investigate before trying again. A supply display can miss a short startup peak. [Troubleshoot first power](troubleshooting.md#power-and-meter-readings)
3. When the readings settle, record the J4 voltage and current, the seven [rail readings](README.md#power-on--measure-dc-voltage), the boards fitted, and the firmware or boot state. This is your baseline. Repeat under the same conditions after changing one item. Take the baseline with **USB disconnected**. Backplane J7 can also supply the shared 5 V rail, so a reading at J4 with a PC attached can miss some of the board’s power.
4. If the reading is outside the estimate but the supply stays in CV, check the display units, USB connections, firmware and loads, then compare the rail readings. A surprisingly low reading can also mean that a regulator never started. Use the meter in DC volts for the rails and read total current from the supply.

## Add one item at a time

All currents below refer to the **24 V supply at J4**. The first row is a total. Each **+** value is the estimated increase over your **measured** current immediately before adding that item to its system. Turn off and disconnect all power before changing boards, sensors or wiring. Keep motors, heater, vacuum, matcher, gauge and gas controllers unplugged during these checks.

| What is fitted | Estimated settled J4 reading or increase | Proposed J4 trial limit |
| --- | --- | --- |
| Bare backplane | **15–40 mA total** | **0.10 A** for first power |
| Add motion in host J1, outputs idle, no sensors | **About +5–35 mA**. A host measuring 25 mA would then read roughly **30–60 mA**. | Start at **0.10 A** after the bare host passes. Its three 220 µF motor-rail capacitors add startup charging current. |
| Add encoder splitter in host J3, all sensor ports empty | Usually **less than +1 mA**. A coarse display may show the same number. | Keep **0.10 A** for this unloaded check. Verify the splitter’s local 3.3 V rail. |
| Add an unloaded pump/gauge card in host J1 or Alicat in host J2 | **Around +0.3–3 mA per card** with ports idle, no powered instruments, and no matcher on USB. Round-off can hide this change. | Start at **0.10 A**. Establish each card’s baseline before trying the pair. |
| Add three splitter sensors, optionally a fourth rotation sensor on motion | Allow about **+20–25 mA** for three or **+26–33 mA** for four at their specified maximum chip current. Actual draw can be lower. Add any sensor-board LEDs separately. | After the unloaded stack passes, retain **0.10 A** if its measured baseline plus the sensor allowance leaves startup margin. For a planned four-sensor test, **0.15 A** is a provisional setting if that calculation needs more headroom. Keep actuators off. |

For example, a qualified motion stack measuring **60 mA** plus four sensors budgeted at **33 mA** gives about **93 mA** before startup margin. Set the planned sensor-test limit with the output off. A sustained current limit or unexpected increase on the *unloaded* stack needs its own diagnosis before adding sensors.

## Where the estimates come from

- **Bare host.** The two TPS5450 regulators each specify about 3 mA typical under TI’s non-switching test condition. At 24 V the protection network adds approximately 5.3 mA through the 12 V gate clamp and two 1.13 kΩ resistors, and the input LED adds about 1.1 mA through 20 kΩ. That accounts for about **12 mA** before supplying the output rails. For a light-load model, allow about 2 mA on 12 V and **20–60 mA** on 5 V for the host logic, flash and indicators. At an assumed 70–90% incremental conversion efficiency, this works out to roughly 18–32 mA at J4. The rounded 15–40 mA range allows for switching losses and firmware differences. Raspberry Pi’s example USB application consumes about 53 mW in the RP2350 itself. [Input protection](../../hardware/backplane/Protection.kicad_sch) · [12 V stage](../../hardware/backplane/12V_Buck.kicad_sch) · [5 V stage](../../hardware/backplane/5V_Buck.kicad_sch) · [TI TPS5450](https://www.ti.com/lit/ds/symlink/tps5450.pdf) · [RP2350 datasheet, power consumption](https://datasheets.raspberrypi.com/rp2350/rp2350-datasheet.pdf)
- **Cards.** For unloaded motion, the estimate models 20–100 mA of extra 5 V logic draw plus a few mA of 12 V driver overhead. With the sensor ports empty the splitter adds mainly its regulator and pull-ups. For each idle sputtering card the model allows roughly 1–10 mA on 5 V for its indicator and interface electronics. These are planning assumptions. The project budgets up to **28 mA per MT6835** at the sensor. Its 3.3 V linear regulator draws approximately the same current from 5 V, so the *input power* calculation uses 5 V. [Motion power budget](../../daughterboards/micromanipulator/docs/power-budget.md) · [Splitter BOM](../manufacturing/encoder-splitter/BOM.csv) · [Pump/gauge BOM](../manufacturing/sputtering-pump-gauge-usb/BOM.csv) · [Alicat BOM](../manufacturing/sputtering-alicat/BOM.csv) · [MT6835 datasheet](https://www.magntek.com.cn/upload/pdf/202407/MT6835_Rev.1.3.pdf)

## When a real load is attached

Begin with your measured idle current. For added loads, estimate the extra J4 current with the formula below. Use **amps** throughout. The two efficiency terms are fractions, for example 0.85 for 85%.

```text
J4 amps ≈ measured idle amps + added 24 V amps
          + (12 × added 12 V amps) / (24 × 12 V converter efficiency)
          + (5 × added 5 V amps) / (24 × 5 V converter efficiency)
```

| Example load from the project | Current on its own rail | Extra current at 24 V, assuming 80–90% conversion |
| --- | --- | --- |
| One 100 Ω dummy resistor driven at 12 V | 0.12 A during the pulse | **0.067–0.075 A** during the pulse. A slow display may miss it. |
| Six nominal 30 Ω XYZ windings energized at 12 V | 2.4 A total at 12 V | **1.33–1.50 A**, before bridge losses and idle draw |
| Original heater board, cold, at 5 V | About 1.34 A at 5 V | **0.31–0.35 A**, before idle draw |

These are load calculations for later instrumented testing. For a live instrument powered by the card’s protected 24 V, add its specified startup and operating demand at 24 V as applicable. The pump communications connection carries data and the pump has its own supply. Obtain actual load and startup ratings before choosing a loaded-system limit. The host’s shared **5 V path through U6 has a 2.5 A continuous ceiling across all 5 V loads**. Budget the host, cards and tools together on that rail. The motion card’s 4 A branch fuses are secondary protection. Their rating is unsuitable as a bench-supply preset. [Load, fuse and thermal review](../../daughterboards/micromanipulator/docs/load-power-review.md) · [Dummy fixtures](parts/Bench-and-system-parts.csv) · [Instrument wiring](../../daughterboards/sputtering/README.md#wire-the-instruments) · [TPS2116 rating](https://www.ti.com/product/TPS2116)
