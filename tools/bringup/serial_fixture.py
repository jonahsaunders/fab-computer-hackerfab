"""Three instrument emulators on external USB adapters. Connect data pins only."""
import argparse
import threading
import time
import serial

def run(port, baud, query, reply, stop):
    with serial.Serial(port, baud, timeout=.3, write_timeout=.5) as io:
        while not stop.is_set():
            data = io.read_until(b"\r", 96)
            if not data:
                continue
            if data == query:
                time.sleep(.015)
                io.write(reply)
            else:
                print(port, "unexpected request", repr(data), flush=True)

def frame(body):
    return body + f"{sum(body)%256:03d}\r".encode("ascii")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("pump","ar","o2"):
        p.add_argument("--"+name, required=True, help="external adapter port")
    args=p.parse_args()
    ports=[args.pump,args.ar,args.o2]
    if len({v.casefold() for v in ports}) != 3:
        p.error("use three distinct USB adapters")
    configs=[(args.pump,9600,frame(b"0010030902=?"),frame(b"0011030906000633")),
             (args.ar,19200,b"A\r",b"A 14.70 24.50 0.00 0.00 0.00 Ar\r"),
             (args.o2,19200,b"A\r",b"A 14.70 24.50 0.00 0.00 0.00 O2\r")]
    stop=threading.Event()
    workers=[threading.Thread(target=run,args=(*cfg,stop)) for cfg in configs]
    for thread in workers: thread.start()
    try:
        while all(t.is_alive() for t in workers): time.sleep(.2)
        raise SystemExit("An adapter stopped. Check its port and wiring.")
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        for thread in workers: thread.join()
if __name__=="__main__": main()
