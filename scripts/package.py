"""Build and verify the ZIP players extract into Interface/AddOns."""
from pathlib import Path
import re
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parents[1]
addon = root / "ActiveWhisperTab"
toc = addon / f"{addon.name}.toc"
metadata = toc.read_text(encoding="utf-8")
version = re.search(r"^## Version: (.+)$", metadata, re.MULTILINE).group(1).strip()
output = root / "dist" / f"WhisperTabReply-{version}.zip"
output.parent.mkdir(exist_ok=True)

files = {toc.name: toc, "LICENSE": root / "LICENSE"}
for line in metadata.splitlines():
    entry = line.strip().replace("\\", "/")
    if entry and not entry.startswith("#"):
        files[entry] = addon / entry

with TemporaryDirectory(dir=output.parent) as staging:
    candidate = Path(staging) / output.name
    with ZipFile(candidate, "w", ZIP_DEFLATED) as archive:
        for entry, path in files.items():
            archive.write(path, f"{addon.name}/{entry}")
    with ZipFile(candidate) as archive:
        assert archive.testzip() is None
        assert set(archive.namelist()) == {f"{addon.name}/{entry}" for entry in files}
    candidate.replace(output)

print(output)
