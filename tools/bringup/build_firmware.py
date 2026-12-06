"""Compile FAB Rev 1 Arduino-Pico sketches to separate UF2 output directories."""
from pathlib import Path
import argparse
import shutil
import subprocess

ROOT=Path(__file__).resolve().parent
ROLES = (
    "sputter_host", "nano_host", "nano_card", "matcher_host", "xyz_bridge", "cmu_xyz",
    "backplane_blink", "backplane_serial", "motion_blink", "motion_serial",
)
INDEX="https://github.com/earlephilhower/arduino-pico/releases/download/global/package_rp2040_index.json"
CORE="rp2040:rp2040@5.4.3"

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("roles",nargs="*",choices=None)
    ap.add_argument("--install",action="store_true",help="install the pinned core and PIO USB dependency")
    args=ap.parse_args()
    roles=args.roles or ROLES
    if any(r not in ROLES for r in roles): ap.error("roles: "+", ".join(ROLES))
    cli=shutil.which("arduino-cli")
    if not cli: ap.error("install Arduino CLI and put it on PATH")
    def run(*cmd): subprocess.run([cli,*map(str,cmd)],check=True)
    if args.install:
        run("core","update-index","--additional-urls",INDEX)
        run("core","install",CORE,"--additional-urls",INDEX)
        if "matcher_host" in roles: run("lib","install","Pico PIO USB@0.7.1")
    for role in roles:
        usb="tinyusb" if role=="matcher_host" else "picosdk"
        # RP2530B is the exact spelling of the B-package menu key in core 5.4.3.
        fqbn=("rp2040:rp2040:generic_rp2350:variantchip=RP2530B,arch=arm,"
              "flash=16777216_2097152,psram=0mb,psramcs=GPIOnone,"
              f"freq={120 if role=='matcher_host' else 150},usbstack={usb}")
        dest=ROOT/"build"/role
        dest.mkdir(parents=True,exist_ok=True)
        run("compile","--fqbn",fqbn,"--libraries",ROOT/"firmware"/"libraries",
            "--output-dir",dest,ROOT/"firmware"/role)
        uf2=dest/(role+".ino.uf2")
        if not uf2.is_file(): raise SystemExit("Missing UF2: "+str(uf2))
        print(uf2)
if __name__=="__main__": main()
