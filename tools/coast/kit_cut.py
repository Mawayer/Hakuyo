"""Cuts the pieces the roadside uses out of Astra's island kit (pack 14): kit.bin and kit.json beside this file.

    python tools/coast/kit_cut.py "<...>/Deliverables/astra/14-island-kit"

The kit's own files are 6 MB; the pieces here are the same bytes. Every vertex is nine floats: place, normal, u, v and
shade. As on the island, a piece's u also says which of the four paint sheets it uses (sheet number + u).
"""
import json
import sys
from pathlib import Path

SHEETS = ["Joinery", "Festival", "Salvage", "Shore"]
PIECES = ["StoneLight", "LintelRuin", "MoonStone", "OfferingTable", "PearlDaisies", "SunPoppies", "ReedTuft", "SplitRail",
          "TeaCrate", "SakeCask", "CatchTray", "MooringCoil", "LanternLine", "Driftwood", "Shingle", "Reef", "DuneGrass",
          "MendingNet", "CinderFan", "FishingSkiff", "VotiveLantern"]
FLOATS = 9


def main(kit: Path) -> None:
    here = Path(__file__).resolve().parent
    study = json.loads((kit / "P1/source/study.json").read_text(encoding="utf-8"))
    found = {}
    sources = [(kit / "P1/source/parts.bin", [(n, sheet, v, i) for n, sheet, v, i in study["meshes"]])]
    for tag in ["Parts", "Infill"]:
        data = json.loads((kit / f"Coast/source/{tag}.json").read_text(encoding="utf-8"))
        sources.append((kit / f"Coast/source/{tag}.bin", [(n, data["materials"][n], v, i) for n, v, i in data["meshes"]]))
    for path, meshes in sources:
        raw = path.read_bytes()
        at = 0
        for name, sheet, verts, indices in meshes:
            size = verts * FLOATS * 4 + indices * 4
            if name in PIECES:
                found[name] = (sheet, verts, indices, raw[at:at + size])
            at += size
        assert at == len(raw), path
    missing = [n for n in PIECES if n not in found]
    assert not missing, missing
    out, table, at = bytearray(), {}, 0
    for name in PIECES:
        sheet, verts, indices, data = found[name]
        table[name] = {"sheet": SHEETS.index(sheet), "verts": verts, "indices": indices, "at": at}
        out += data
        at += len(data)
    (here / "kit.bin").write_bytes(bytes(out))
    (here / "kit.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(len(table), "pieces,", len(out), "bytes")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
