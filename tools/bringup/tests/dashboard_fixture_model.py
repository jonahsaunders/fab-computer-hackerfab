"""In-memory sputter endpoint for the Windows fixture-report regression test."""
import sys
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0, str(Path.cwd()))  # Kit selected by the test harness
import dashboard_functional as adapter


class FixtureLink:
    def __init__(self, port):
        assert port == "SIMULATED"
        self.io = SimpleNamespace(close=lambda: None)
        # Four ADS1115 samples at each fixture setting, in raw counts.
        self.adc = iter([0, 1, 0, 1, 8000, 8001, 7999, 8000,
                         17000, 17001, 16999, 17000])

    def query(self, command):
        if command == "ADC":
            return f"ADC {next(self.adc)}"
        body = "0011030906000633"
        checksum = sum(body.encode("ascii")) % 256
        return {"ID": "FAB1 SPUTTER", "PUMP": f"PUMP {body}{checksum:03}",
                "AR": "MFC A 1 2 0 0 Ar", "O2": "MFC A 1 2 0 0 O2"}[command]


if __name__ == "__main__":
    sys.stdin.reconfigure(encoding="utf-8-sig")
    with patch.dict(sys.modules, serial=SimpleNamespace(Serial=object)), \
            patch.object(adapter.bench, "Link", FixtureLink):
        sys.exit(adapter.main("sputter", "SIMULATED"))
