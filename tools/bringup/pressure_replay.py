"""Evaluate the CMU flow proposal against timestamped MPT 200 AR samples offline."""
import argparse
import csv
import math
import sys
from collections import deque
from functional_test import gauge_hpa, require

class PressureReplay:
    def __init__(self,target,limit):
        require(math.isfinite(target) and target>0 and math.isfinite(limit) and 0<limit<=50,
                "target must be positive and the legacy proposal cap must be within (0,50]")
        self.target=target
        self.limit=limit
        # Preserve the behavior of upstream PID.cpp, including the -2 fall-through.
        self.kp={-3:1000,-4:800,-5:400}.get(math.floor(math.log10(target)),600)
        self.errors=deque(maxlen=10)
        self.pressures=deque(maxlen=10)
        self.flow=0.0

    def sample(self,volts):
        from statistics import pstdev
        p=gauge_hpa(volts)
        self.pressures.append(p)
        scale=10**math.floor(math.log10(self.target))
        if len(self.pressures)<10 or pstdev(self.pressures)/scale>=.1:
            return p,self.flow,"settling"
        error=self.target-p
        if abs(error)/self.target<.01:
            return p,self.flow,"deadband"
        prop=self.kp*error
        if abs(prop)<.01:
            self.errors.append(error)
        else:
            self.errors.clear()
        delta=prop + (500*sum(self.errors) if len(self.errors)==10 else 0)
        if abs(delta)>=.01:
            self.flow=min(self.limit,max(0,self.flow+delta))
        return p,self.flow,"proposed"

def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument("csv",help="CSV with seconds,gauge_volts sampled every two seconds")
    a.add_argument("--target-hpa",type=float,required=True)
    a.add_argument("--cap",type=float,default=50,help="legacy flow-unit proposal cap")
    args=a.parse_args()
    replay=PressureReplay(args.target_hpa,args.cap)
    previous=None
    w=csv.writer(sys.stdout); w.writerow(["seconds","pressure_hPa","proposed_flow_device_units","state"])
    with open(args.csv,encoding="utf-8-sig",newline="") as f:
        for row in csv.DictReader(f):
            stamp=float(row["seconds"])
            require(math.isfinite(stamp),"invalid time")
            if previous is not None: require(1.9<=stamp-previous<=2.1,"missing or non-2 s sample")
            previous=stamp
            w.writerow([stamp,*replay.sample(float(row["gauge_volts"]))])
    require(previous is not None,"empty capture")
if __name__=="__main__": main()
