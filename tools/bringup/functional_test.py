"""FAB Rev 1 functional acceptance. Python 3.9+; pyserial is only needed on hardware."""
import argparse
import json
import math
import re
import sys
import time
import unittest
from datetime import datetime, timezone
from pathlib import Path


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def pump_speed(frame, address=1):
    prefix = f"PUMP {address:03d}1030906"
    require(re.fullmatch(re.escape(prefix) + r"[0-9]{9}", frame), "unexpected P309 reply/address/action/length")
    body = frame[5:-3]
    require(sum(body.encode("ascii")) % 256 == int(frame[-3:]), "Pfeiffer checksum")
    return int(body[-6:])


def flow_frame(frame, unit_id, gas):
    fields = frame.split()
    require(len(fields) >= 5 and fields[:2] == ["MFC", unit_id], "MFC poll response or unit ID")
    require(fields[-1].casefold() == gas.casefold(), "gas label disagrees with the assigned physical port")
    numbers = [float(x) for x in fields[2:-1]]
    require(all(math.isfinite(x) for x in numbers), "invalid flow telemetry")
    return fields[1:]


def gauge_volts(frame):
    require(re.fullmatch(r"ADC -?[0-9]{1,5}", frame), "invalid ADC response")
    count = int(frame[4:])
    require(-32768 < count < 32767, "ADC saturated or outside signed range")
    return count * 0.000125 * 3.2


def gauge_hpa(volts):
    require(1.82 <= volts <= 8.60, "outside MPT 200 AR measuring interval")
    return 10 ** ((volts - 6.8) / 0.6)


def crc8(data):
    crc = 0
    for value in data:
        crc ^= value
        for _ in range(8):
            crc = ((crc << 1) ^ (7 if crc & 128 else 0)) & 255
    return crc


def angle(frame, channel):
    match = re.fullmatch(rf"ENC {channel} ([0-9A-F]{{8}})", frame)
    require(match, "wrong sensor or malformed angle burst")
    raw = bytes.fromhex(match[1])
    require(crc8(raw[:3]) == raw[3], "MT6835 CRC mismatch")
    require((raw[2] & 7) == 0, "MT6835 reports overspeed, weak field or undervoltage")
    return int.from_bytes(raw[:3], "big") >> 3


def circular_distance(a, b):
    return abs((a-b + (1 << 20)) % (1 << 21) - (1 << 20))


def inputs(frame):
    m = re.fullmatch(r"INPUTS ([01]) ([0-9]{1,4}) ([0-9]{1,4})", frame)
    require(m, "bad endstop or ADC frame")
    switch, temp, supply = map(int, m.groups())
    require(0 <= temp <= 4095 and 0 <= supply <= 4095, "ADC outside 12-bit range")
    return switch, temp, supply


def matcher_frame(frame):
    fields = frame.split(",")
    require(len(fields) == 8 and fields[0] == "VSWR_CSV", "matcher telemetry schema")
    tick = int(fields[1])
    require(0 <= tick < 2**32 and fields[-1] in ("0","1"), "invalid matcher clock or state")
    require(all(math.isfinite(float(v)) for v in fields[2:-1]), "nonfinite matcher sample")
    return tick


class Link:
    def __init__(self, port):
        import serial
        self.io = serial.Serial(port, 115200, timeout=2.8, write_timeout=1)
        time.sleep(0.35)
        self.io.reset_input_buffer()

    def line(self, command):
        raw = self.io.read_until(b"\n", 256)
        require(raw.endswith(b"\n"), f"{command} timed out or reply was too long")
        reply = raw.decode("ascii").rstrip("\r\n")
        require(not reply.startswith("ERR"), f"{command} returned {reply}")
        return reply

    def query(self, command):
        self.io.write((command + "\n").encode("ascii"))
        return self.line(command)


class Run:
    def __init__(self, link, report):
        self.link = link
        self.report = report

    def read(self, command):
        reply = self.link.query(command)
        self.report["traffic"].append([command, reply])
        return reply

    def check(self, label, fn):
        try:
            value = fn()
        except Exception as exc:
            self.report["checks"].append({"check":label, "status":"FAIL", "reason":str(exc)})
            raise
        self.report["checks"].append({"check":label, "status":"PASS", "result":value})
        print("PASS", label, value if value is not None else "")

    def expect(self, command, expected):
        got = self.read(command)
        require(got == expected, f"{command} expected {expected!r}, got {got!r}")
        return got


def verified(prompt):
    require(input(prompt + " [type yes] ").strip().lower() == "yes", "operator did not confirm")


def measured(prompt, low, high):
    v = float(input(prompt + " "))
    require(math.isfinite(v) and low <= v <= high, f"expected a meter reading in {low}..{high}")
    return v


def voltage_step(run, target):
    reference = measured(f"Set isolated gauge fixture near {target:.1f} V. Enter DMM volts across J2.2–J2.1:",
                         target - .05, target + .05)
    readings = [gauge_volts(run.read("ADC")) for _ in range(4)]
    require(all(abs(v-reference) <= max(.025, .01*abs(reference)) for v in readings),
            "gauge input differs from the DMM")
    return {"dmm_V": reference, "card_V": readings}


def sputter(run, args):
    run.check("host role", lambda: run.expect("ID", "FAB1 SPUTTER"))
    run.check("gauge fixture identified", lambda: verified("Actual gauge disconnected, calibrated input fixture connected?"))
    for v in (0, 3.2, 6.8):
        run.check(f"differential ADC at {v} V", lambda v=v: voltage_step(run, v))
    run.check("TC 110 P309, Hz", lambda: pump_speed(run.read("PUMP"), args.pump_id))
    for cmd, unit, gas in (("AR", args.ar_id, args.argon_label), ("O2", args.o2_id, args.oxygen_label)):
        run.check(cmd+" RS-232 poll", lambda cmd=cmd, unit=unit, gas=gas: flow_frame(run.read(cmd), unit, gas))


def enc_sweep(run, axis):
    def sample():
        return [angle(run.read(f"ENC {i}"), i) for i in range(1,5)]
    a = sample()
    verified(f"Move only the magnet/rotor at port {axis} a small fraction of an electrical cycle, then hold it still.")
    b = sample()
    movement = [circular_distance(x,y) for x,y in zip(a,b)]
    require(movement[axis-1] >= 2048, "selected channel did not change enough")
    require(max(v for i,v in enumerate(movement) if i != axis-1) < 1024, "another channel moved or a select is crossed")
    return {"before":a, "after":b, "change_counts":movement}


def nano_inputs(run):
    verified("Release the rotation endstop and hold the analog fixture at 0.400 V on J15.5 relative to J15.4.")
    before = inputs(run.read("INPUTS"))
    verified("Operate the rotation endstop and set the fixture to 1.180 V.")
    after = inputs(run.read("INPUTS"))
    require(before[0] != after[0], "endstop did not change")
    for row, volts in ((before,.400), (after,1.180)):
        require(abs(row[1]*3.3/4095 - volts) <= .05, "temperature input failed voltage check")
    # ADC1 divider is populated 100k high-side / 22k low-side in Rev 1.
    rail = measured("Enter measured 12 V branch voltage:", 11.4, 12.6)
    for row in (before, after):
        require(abs(row[2]*3.3/4095*(122/22) - rail) <= .5, "12 V sense path differs from DMM")
    return {"before":before,"after":after,"rail_V":rail}


def nano(run, args):
    run.check("host role",lambda:run.expect("ID","FAB1 NANO_HOST"))
    run.check("slot UART at 921600",lambda:run.expect("CARD","FAB1 NANO_CARD"))
    run.check("tool I2C v1 and stopped state",lambda:run.expect("TOOL","TOOL 1 3"))
    run.check("disable outputs",lambda:run.expect("OFF","OFF"))
    run.check("endstop and both ADC inputs",lambda:nano_inputs(run))
    for axis in range(1,5):
        run.check(f"encoder {axis} status, CRC, motion and channel isolation",lambda axis=axis:enc_sweep(run,axis))


def matcher_test(run, args):
    run.check("USB host image",lambda:run.expect("ID","FAB1 MATCHER"))
    def frames():
        first = matcher_frame(run.read("MATCHER"))
        second = matcher_frame(run.read("MATCHER"))
        require(0 < ((second-first) % 2**32) < 30000, "stale or out-of-order telemetry")
        return [first,second]
    run.check("matcher USB CDC and two advancing telemetry records",frames)


def xyz(run, args):
    def transaction(cmd, n):
        lines=[run.read(cmd)]
        for _ in range(n):
            line=run.link.line(cmd)
            run.report["traffic"].append([cmd+" ...",line])
            lines.append(line)
        require(lines[-1]=="ok","missing CMU command acknowledgement")
        return lines[:-1]
    def pose():
        line,=transaction("M50",1)
        fields=line.split()
        require(len(fields)==3 and all(s.startswith(axis) and math.isfinite(float(s[1:]))
                for axis,s in zip("XYZ",fields)),"invalid CMU Cartesian response")
        return line
    def joints():
        rows=transaction("M51",3)
        result=[]
        for i,line in enumerate(rows):
            m=re.fullmatch(rf"Joint {i}:\s*([-+0-9.eE]+) deg\s+\(raw=([-+0-9.eE]+)\)",line)
            require(m and all(math.isfinite(float(x)) for x in m.groups()),"invalid M51 reply")
            result.append(float(m[2]))
        return result
    run.check("M50 through backplane UART",pose)
    def two_samples():
        a=joints()
        verified("Move the uncoupled joint 0 sensor slightly, then hold.")
        b=joints()
        require(abs(b[0]-a[0])>=2048,"M51 joint 0 remained stationary")
        return {"before":a,"after":b}
    run.check("M51 reports measured change",two_samples)


def live(run, args):
    run.check("sputter role",lambda:run.expect("ID","FAB1 SPUTTER"))
    def pressure():
        volts=gauge_volts(run.read("ADC"))
        return {"volts":volts,"nominal_pressure_hPa":gauge_hpa(volts)}
    run.check("MPT 200 AR operating range",pressure)
    run.check("TC 110 actual speed Hz",lambda:pump_speed(run.read("PUMP"),args.pump_id))
    for cmd,unit,gas in (("AR",args.ar_id,args.argon_label),("O2",args.o2_id,args.oxygen_label)):
        run.check(cmd+" device poll",lambda cmd=cmd,unit=unit,gas=gas:flow_frame(run.read(cmd),unit,gas))


def outputs(run, args):
    run.check("direct service port",lambda:run.expect("CARD","FAB1 NANO_CARD"))
    run.check("fixture identification",lambda:verified("All actuators unplugged, isolated dummy resistors and scope fitted per nanopositioner guide?"))
    for group, rail in (("1A",12),("1B",12),("2A",12),("2B",12),("3A",12),("3B",12),("RA",5),("RB",5),("HT",5),("VC",5),("T1",3.3),("T2",3.3)):
        signs = ("+","-") if group[-1] in "AB" else ("+",)
        for sign in signs:
            def pulse(group=group,rail=rail,sign=sign):
                verified(f"Select the prewired {group} scope test points as tabulated and arm single-shot capture.")
                run.expect(f"FIXTURE {group}{sign}","OFF")
                target = -rail if sign=="-" else rail
                peak = measured("Enter signed differential flat-top volts:", target-rail*.15, target+rail*.15)
                width = measured("Enter captured pulse duration in ms:",90,115)
                idle = measured("Enter differential volts after pulse:",-.25,.25)
                return {"flat_V":peak,"width_ms":width,"off_V":idle}
            run.check("dummy load "+group+sign,pulse)


class ProtocolTests(unittest.TestCase):
    def test_pfeiffer_manual_vector(self):
        self.assertEqual(pump_speed("PUMP 1231030906000633037",123),633)
    def test_rejected_pump(self):
        for msg in ("PUMP 1231030906000633038","PUMP 1230030902=?112","PUMP 1231030906NO_DEF000"):
            with self.assertRaises(ValueError): pump_speed(msg,123)
    def test_flow(self):
        self.assertEqual(flow_frame("MFC A 1 2 0 0 0 Ar","A","Ar")[-1],"Ar")
        for msg in ("MFC A","MFC B 1 2 3 Ar","MFC A nan 0 0 Ar","MFC A 1 0 0 O2"):
            with self.assertRaises(ValueError): flow_frame(msg,"A","Ar")
    def test_analog(self):
        self.assertAlmostEqual(gauge_volts("ADC 17000"),6.8)
        self.assertAlmostEqual(gauge_hpa(6.8),1)
        self.assertAlmostEqual(gauge_hpa(6.2),.1)
        for val in (0,1.81,8.61,10):
            with self.assertRaises(ValueError): gauge_hpa(val)
    def test_encoder(self):
        self.assertEqual(crc8(b"123456789"),0xF4)
        self.assertEqual(angle("ENC 2 8000000B",2),1<<20)
        self.assertEqual(circular_distance(1,(1<<21)-2),3)
        for msg in ("ENC 1 8000000B","ENC 2 8000000C","ENC 2 FFFFFFFF"):
            with self.assertRaises(ValueError): angle(msg,2)
    def test_input_and_matcher(self):
        self.assertEqual(inputs("INPUTS 1 1000 2500"),(1,1000,2500))
        self.assertEqual(matcher_frame("VSWR_CSV,100,1.2,0.4,0.1,0,0,1"),100)
        with self.assertRaises(ValueError): inputs("INPUTS 1 5555 0")
        with self.assertRaises(ValueError): matcher_frame("VSWR_CSV,100,nan,0,0,0,0,1")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    suites={"nano":nano,"sputter":sputter,"sputter-live":live,"matcher":matcher_test,"outputs":outputs,"xyz":xyz}
    parser.add_argument("suite",choices=["selftest",*suites])
    parser.add_argument("--port")
    parser.add_argument("--serial-number",help="board or assembly identifier recorded in the report")
    parser.add_argument("--report",type=Path,help="new JSON file; an existing file is preserved")
    parser.add_argument("--pump-id",default=1,type=int)
    parser.add_argument("--ar-id",default="A")
    parser.add_argument("--o2-id",default="A")
    parser.add_argument("--argon-label",default="Ar")
    parser.add_argument("--oxygen-label",default="O2")
    args = parser.parse_args()
    if args.suite == "selftest":
        result = unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(ProtocolTests))
        return 0 if result.wasSuccessful() else 1
    if not (args.port and args.report and args.serial_number):
        parser.error("hardware suites require --port, --report and --serial-number")
    state = {"suite":args.suite,"port":args.port,"board":args.serial_number,"revision":"b026dd1",
             "started_utc":datetime.now(timezone.utc).isoformat(),"checks":[],"traffic":[],"status":"INCOMPLETE"}
    try:
        output = args.report.open("x",encoding="utf-8")
    except OSError as exc:
        parser.error(str(exc))
    link = None
    with output:
        try:
            link = Link(args.port)
            suites[args.suite](Run(link,state),args)
            state["status"]="PASS"
        except (Exception, KeyboardInterrupt) as exc:
            state["status"]="FAIL"
            state["reason"]=str(exc) or type(exc).__name__
            print("FAIL",state["reason"],file=sys.stderr)
        finally:
            if link:
                link.io.close()
            state["finished_utc"]=datetime.now(timezone.utc).isoformat()
            json.dump(state,output,indent=2)
            output.write("\n")
    return 0 if state["status"]=="PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
