"""Exercise the GUI adapter with simulated USB traffic and operator answers."""
import contextlib
import io
import json
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import dashboard_functional as dashboard


class FixtureAdapterTests(unittest.TestCase):
    def run_case(self, suite, replies=(), answers=(), direct=b"ERR command\n"):
        link = Mock()
        link.query.side_effect = replies
        link.io.read_until.return_value = direct
        output = io.StringIO()
        with patch.dict(sys.modules, serial=SimpleNamespace(Serial=object)), \
                patch.object(dashboard.bench, "Link", return_value=link), \
                patch.object(dashboard.bench, "input", create=True), \
                patch("builtins.input", side_effect=answers), contextlib.redirect_stdout(output):
            code = dashboard.main(suite, "COM4")
        link.io.close.assert_called_once()
        return code, [json.loads(line) for line in output.getvalue().splitlines()], link

    def test_matcher(self):
        code, events, _ = self.run_case("matcher", ["FAB1 MATCHER",
            "VSWR_CSV,99,1,2,3,4,5,0", "VSWR_CSV,100,1,2,3,4,5,0"])
        self.assertEqual(code, 0)
        self.assertEqual([e["status"] for e in events if e["type"] == "result"],
                         ["RUNNING", "PASS", "RUNNING", "PASS"])
        self.assertEqual(len([e for e in events if e["type"] == "traffic"]), 3)

    def test_outputs_require_direct_service_port(self):
        code, events, link = self.run_case("outputs", direct=b"FAB1 NANO_HOST\n")
        self.assertEqual(code, 1)
        self.assertTrue(any(e["status"] == "FAIL" for e in events))
        link.query.assert_not_called()

    def test_operator_before_pulse_and_failing_measurement(self):
        code, events, link = self.run_case("outputs", ["FAB1 NANO_CARD", "OFF"],
                                           ["yes", "yes", "0.2"])
        self.assertEqual(code, 1)
        self.assertEqual([c.args[0] for c in link.query.call_args_list], ["CARD", "FIXTURE 1A+"])
        self.assertEqual([e["status"] for e in events if e["type"] == "prompt"],
                         ["confirm", "confirm", "number"])
        self.assertTrue(any(e["name"] == "dummy load 1A+" and e["status"] == "FAIL" for e in events))

    def test_fixture_declined(self):
        code, _, link = self.run_case("outputs", ["FAB1 NANO_CARD"], ["no"])
        self.assertEqual(code, 1)
        self.assertEqual([c.args[0] for c in link.query.call_args_list], ["CARD"])

    def test_missing_dependency_is_blocked(self):
        output = io.StringIO()
        with patch.dict(sys.modules, serial=None), contextlib.redirect_stdout(output):
            self.assertEqual(dashboard.main("nano", "COM4"), 2)
        self.assertEqual(json.loads(output.getvalue())["status"], "BLOCKED")


if __name__ == "__main__":
    unittest.main()
