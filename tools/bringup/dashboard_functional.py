"""Run an existing fixture suite using the dashboard's JSON-lines protocol."""
import json
import sys
from types import SimpleNamespace

import functional_test as bench


def emit(kind, name="", status="", detail=""):
    print(json.dumps(dict(type=kind, name=name, status=status, detail=detail)), flush=True)


def operator(prompt):
    confirm = prompt.rstrip().endswith("[type yes]")
    emit("prompt", status="confirm" if confirm else "number",
         detail=prompt.replace(" [type yes]", "").strip())
    return input()


class VisualRun(bench.Run):
    def check(self, label, fn):
        emit("result", label, "RUNNING", "Checking...")
        try:
            value = fn()
        except Exception as exc:
            emit("result", label, "FAIL", str(exc))
            raise
        detail = "Operator confirmed." if value is None else (
            value if isinstance(value, str) else json.dumps(value, ensure_ascii=True))
        emit("result", label, "PASS", detail)

    def read(self, command):
        reply = super().read(command)
        emit("traffic", command, detail=reply)
        return reply


SUITES = {"nano": bench.nano, "sputter": bench.sputter, "sputter-live": bench.live,
          "matcher": bench.matcher_test, "outputs": bench.outputs, "xyz": bench.xyz}


def main(suite, port):
    try:
        import serial
        if not hasattr(serial, "Serial"):
            raise ImportError
    except ImportError:
        emit("result", "Instrumented tests", "BLOCKED",
             "Install pyserial for Python 3.9+ using the setup guide, then run again.")
        return 2
    try:
        link = bench.Link(port)
    except Exception as exc:
        emit("result", "Instrumented tests", "BLOCKED", f"Could not open {port}: {exc}")
        return 2
    try:
        bench.input = operator
        run = VisualRun(link, {"traffic": []})
        # The host can proxy CARD, so require the direct service-port ID again
        # on the newly opened port before allowing any fixture pulse.
        if suite == "outputs":
            def service_port():
                link.io.write(b"ID\n")
                reply = link.io.read_until(b"\n", 256)
                bench.require(reply.rstrip(b"\r\n") == b"ERR command" and reply.endswith(b"\n"),
                              "Connect the PC to the motion card's powered J18 service port.")
                return "Direct J18 firmware response verified."
            run.check("Motion service port identity", service_port)
        args = SimpleNamespace(pump_id=1, ar_id="A", o2_id="A",
                               argon_label="Ar", oxygen_label="O2")
        SUITES[suite](run, args)
        return 0
    except Exception as exc:
        emit("result", "Instrumented tests", "FAIL", str(exc) or type(exc).__name__)
        return 1
    finally:
        link.io.close()


if __name__ == "__main__":
    # Windows PowerShell may write a UTF-8 signature before the first answer.
    sys.stdin.reconfigure(encoding="utf-8-sig")
    sys.exit(main(*sys.argv[1:]))
