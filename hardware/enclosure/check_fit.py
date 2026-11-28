"""Check enclosure solids, installed keep-outs and straight-up card service paths."""
import argparse
from itertools import combinations
from pathlib import Path

from OCP.BRepAlgoAPI import BRepAlgoAPI_Common
from OCP.BRepCheck import BRepCheck_Analyzer

import build_enclosure as case
import build_wired_assembly as wired
import laser_cut as laser


def bounds_overlap(a, b):
    return all(min(a[i + 3], b[i + 3]) - max(a[i], b[i]) > 1e-5 for i in range(3))


def verify(label, scene, shell_group, hardware_groups):
    shell = [p for p in scene if p.group == shell_group]
    for p in shell:
        if not BRepCheck_Analyzer(p.solid).IsValid() or len(list(case.shapes_of_type(p.solid, case.TopAbs_SOLID))) != 1:
            raise ValueError(f"{label}, {p.name} must be one valid solid")

    extents = {id(p): case.bounds(p.solid) for p in scene}
    issues = []
    # The lid's flat underside spans both exits. Its locating tabs are checked
    # separately by the solid intersection test below.
    harness_top = max(extents[id(p)][5] for p in scene if p.group in
                      (wired.TOOLS, wired.ENCODERS) or "cable tie" in p.name)
    headroom = case.BODY_HEIGHT - harness_top
    if headroom < 3.0:
        issues.append(f"Only {headroom:.2f} mm above the harness and ties")

    def check_pair(a, b):
        if bounds_overlap(extents[id(a)], extents[id(b)]):
            overlap = case.volume(case.boolean(BRepAlgoAPI_Common, a.solid, [b.solid]))
            if overlap > 0.001:
                issues.append(f"{a.name} / {b.name} ({overlap:.3f} mm³)")

    def check_box(name, low, high, obstacles):
        probe = wired.part("Check", name, case.box(*low, *wired.sub(high, low)), (0, 0, 0))
        extents[id(probe)] = (*low, *high)
        for obstacle in obstacles:
            check_pair(probe, obstacle)
        del extents[id(probe)]

    for a, b in combinations(shell, 2):
        check_pair(a, b)
    screws = [p for p in scene if "screw" in p.name and p.group in hardware_groups]
    for a, b in combinations(screws, 2):
        check_pair(a, b)
    for p in scene:
        if p.group == shell_group:
            continue
        for wall in shell:
            # Only the knurl touching the base is an intended interference fit.
            if wall.name == "01-base" and p.name.endswith(("heat-set insert", "insert 1", "insert 2")):
                continue
            check_pair(wall, p)

    # At host installation the case walls, PCB supports and DC gland are in
    # place. Bounding each component separately preserves gaps between them.
    fixed = [p for p in scene if p.name == "01-base" or
             (p.group == laser.PANEL and (p.name == "01-floor" or "wall" in p.name)) or
             (p.group == laser.BLOCKS and ("standoff" in p.name or p.name.startswith(("floor", "lid")))) or
             p.name.startswith("PMS12")]
    for p in scene:
        if p.group == wired.PCBS["host"][2]:
            bb = extents[id(p)]
            check_box("host installation / " + p.name, bb[:3], (*bb[3:5], bb[5]+case.BODY_HEIGHT), fixed)

    for key, other, harness in (("motion", "encoder", wired.ENCODERS), ("encoder", "motion", wired.TOOLS)):
        components = [extents[id(p)] for p in scene if p.group == wired.PCBS[key][2]]
        # This box encloses the entire populated card at every point on its
        # way out. The lid, this card's keeper(s), and its leads are removed.
        low = [min(b[i] for b in components) for i in range(3)]
        high = [max(b[i] for b in components) for i in range(3, 6)]
        high[2] += case.BODY_HEIGHT
        groups = {shell_group, *hardware_groups, wired.PCBS[other][2], harness}
        obstacles = [p for p in scene if p.group in groups and not
                     (p.group == shell_group and ("lid" in p.name or (key in p.name and "keeper" in p.name)))]
        check_box(f"{key} straight lift", low, high, obstacles)

    # Sweep the full boot cross-section along its insertion axis to the outside.
    for name, axis in (("Host USB-C boot", 1), ("Motion USB-C boot", 0)):
        boot = next(p for p in scene if p.name == name)
        bb = extents[id(boot)]
        low = list(bb[:3])
        low[axis] = min(low[axis], -30)
        check_box(name + " access", low, bb[3:], shell)

    if issues:
        raise ValueError("\n".join([label, *issues]))
    print(f"{label}: {len(shell)} case parts, {len(scene)-len(shell)} installed parts, "
          f"host installation, two card lifts, both USB boot paths, {headroom:.2f} mm harness headroom", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pcb-steps", type=Path, required=True)
    parser.add_argument("--variant", choices=("printed", "laser", "both"), default="both")
    parser.add_argument("--thickness", type=float, nargs="+", default=[2.8, 3.0, 3.25])
    args = parser.parse_args()
    scene = wired.build_scene(args.pcb_steps)
    if args.variant != "laser":
        verify("PETG", scene, wired.CASE, {wired.FIXINGS})
    if args.variant != "printed":
        for t in args.thickness:
            installed = laser.models(t, *laser.kit(t)) + laser.electronics(t, scene)
            verify(f"Acrylic {t:.2f} mm", installed, laser.PANEL, {laser.BLOCKS, laser.SCREWS})


if __name__ == "__main__":
    main()
