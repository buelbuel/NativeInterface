"""Build and validate the four-folder NativeUI suite from tracked files."""
from pathlib import Path
import re
import subprocess
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
FOLDERS = ["NativeUI", "NativeUI_Minimap", "NativeUI_DamageMeter", "NativeUI_SwingTimer"]
LICENSE = "NativeUI_SwingTimer/Libs/LibEditMode/LICENSE.txt"


def verify(z):
    paths = set(z.namelist())
    assert z.testzip() is None and len(paths) == len(z.namelist())
    assert {p.split("/")[0] for p in paths} == set(FOLDERS)
    assert "NativeUI_SwingTimer/Libs/LibEditMode/embed.xml" in paths
    manifests = {f"{n}/{n}.toc" for n in FOLDERS}
    assert manifests == {p for p in paths if p.endswith(".toc")}
    loaded = set()

    def load(path):
        assert path in paths and path not in loaded, path
        loaded.add(path)
        if path.endswith(".lua"):
            return
        data = z.read(path).decode()
        if path.endswith(".toc"):
            fields = dict(re.findall(r"^## (\w+): (.+)$", data, re.M))
            assert fields["Interface"] == "16001" and fields["Group"] == "NativeUI"
            assert fields["Version"] == version and fields["IconTexture"] and fields["Author"] == "buelbuel"
            if path == "NativeUI/NativeUI.toc":
                assert not fields.get("Dependencies") and not fields.get("OptionalDeps")
                assert fields["SavedVariables"] == "NativeUIDB"
            else:
                assert fields["Dependencies"] == "NativeUI"
            refs = [s.strip() for s in data.splitlines() if s.strip() and not s.startswith("#")]
        else:
            xml = re.sub(r"<!--.*?-->", "", data, flags=re.S)
            refs = re.findall(r"""<(?:Script|Include)\s+file=["']([^"']+)""", xml)
        for ref in refs:
            load((Path(path).parent / ref.replace("\\", "/")).as_posix())

    for toc in manifests:
        load(toc)
    assert paths == loaded | {LICENSE}, "Missing license or non-runtime files in ZIP"


version = re.search(r"^## Version: ([\d.]+)$", (ROOT/"NativeUI/NativeUI.toc").read_text(), re.M)[1]
target = ROOT / "dist" / f"NativeUI-{version}.zip"
target.parent.mkdir(exist_ok=True)
files = subprocess.check_output(["git", "ls-files", "-z", "--", *FOLDERS], cwd=ROOT)
with ZipFile(target, "w") as archive:
    for path in sorted(files.decode().split("\0")):
        if path == LICENSE or path.endswith((".toc", ".lua", ".xml")):
            info = ZipInfo(path)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, (ROOT / path).read_bytes(), ZIP_DEFLATED)
with ZipFile(target) as archive:
    verify(archive)
    print(f"PASS {target.name} ({len(archive.namelist())} files)")
