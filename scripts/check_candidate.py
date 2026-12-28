"""Check the published rollups and their dated prices in the archived UI."""

import json
import sys
from pathlib import Path


def check(root: Path) -> None:
    for name in ("index.html", "metodologie.html", "privacy.html", "replica.html",
                 "lang.js", "vendor/civic-ui/native.css"):
        if not (root / name).stat().st_size:
            raise ValueError(f"Empty page or asset: {name}")

    data = root / "data"
    manifest = json.loads((data / "manifest.json").read_text())
    if not manifest["datasets"] or not manifest["indicatori"]:
        raise ValueError("Empty published bundle")
    files = manifest["datasets"] + manifest["indicatori"]
    files.extend(manifest[key] for key in ("panorama", "deflator", "ruti", "furnizori_profil"))
    history = manifest["preturi_arhiva"]
    if len(history["fisiere"]) != manifest["preturi_unitare"]["zile_arhivate"]:
        raise ValueError("Archived day count does not match the manifest")
    files.extend({"file": f"{history['baza']}/{day}"} for day in history["fisiere"])
    for entry in files:
        path = data / entry["file"]
        if not path.resolve().is_relative_to(data.resolve()) or not path.is_file():
            raise ValueError(f"Missing or unsafe manifest entry: {path}")
        size = path.stat().st_size
        if not size or size != entry.get("bytes", size):
            raise ValueError(f"Invalid file size: {path}")
        if path.suffix == ".parquet":
            with path.open("rb") as stream:
                header = stream.read(4)
                stream.seek(-4, 2)
                if header != b"PAR1" or stream.read(4) != b"PAR1":
                    raise ValueError(f"Invalid parquet framing: {path}")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
