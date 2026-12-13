"""Build installable, reproducible ZIPs from tracked add-on files."""
import re
import subprocess
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "dist"


def verify(archive, name):
    paths = set(archive.namelist())
    if archive.testzip() or any(not p.startswith(name + "/") for p in paths):
        raise ValueError(f"Bad archive for {name}")
    for path in paths:
        if path.endswith(".toc"):
            lines = archive.read(path).decode().splitlines()
            refs = [s.strip() for s in lines if s.strip() and not s.startswith("#")]
        elif path.endswith(".xml"):
            xml = re.sub(r"<!--.*?-->", "", archive.read(path).decode(), flags=re.S)
            refs = re.findall(r"""<(?:Script|Include)\s+file=["']([^"']+)""", xml)
        else:
            continue
        for ref in refs:
            if (Path(path).parent / ref.replace("\\", "/")).as_posix() not in paths:
                raise ValueError(f"{path} references missing {ref}")
    for lib in ("oUF", "LibEditMode"):
        folder = f"{name}/Libs/{lib}/"
        if any(p.startswith(folder) for p in paths) and folder + "LICENSE.txt" not in paths:
            raise ValueError(f"Missing {lib} license")


def package(toc):
    name = toc.stem
    version = re.search(r"^## Version: ([\d.]+)$", toc.read_text(), re.M)[1]
    files = subprocess.check_output(["git", "ls-files", "-z", "--", name], cwd=ROOT)
    target = OUT / f"{name}-{version}.zip"
    with ZipFile(target, "w") as archive:
        for path in sorted(files.decode().split("\0")):
            if path and not path.startswith(name + "/tests/"):
                info = ZipInfo(path)
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                archive.writestr(info, (ROOT / path).read_bytes(), ZIP_DEFLATED)
    with ZipFile(target) as archive:
        verify(archive, name)
        print(f"{target.name} verified ({len(archive.namelist())} files)")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for addon in ("NativeCleanDamageMeter", "NativeSquareMinimap", "NativeSwingTimer", "NativeUnitFrames"):
        package(ROOT / addon / (addon + ".toc"))
