"""Generate Civ V manifests and build independent Workshop / manual-install packages."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BNW = "6DA07636-4123-4018-B643-6575B4EC336B"
GK = "0E3751A1-F840-4E1B-9706-519BF484E59D"
PROJECTS = (
    {
        "folder": "preserve-and-relocate",
        "name": "Preserve and Relocate",
        "id": "b60f82b3-e7c8-4210-a3e8-4547c17a604f",
        "description": "Pack Great Person improvements when a revealed strategic resource or antiquity site conflicts with them. Recover a worker when deploying a packed improvement. Dismantle Holy Sites and Citadels for a one-time reward. Requires Brave New World.",
        "entrypoint": "UI/PRPanel.lua",
        "database": ("Database/Transports.sql",),
        "reload_units": True,
    },
    {
        "folder": "less-destructive-archaeology",
        "name": "Less Destructive Archaeology",
        "id": "4b5c8687-718e-4ad0-8498-df344ee63df4",
        "description": "Dig without clearing forests, jungles or marshes. Recovering an artifact or culture leaves the existing improvement intact; choosing a landmark replaces it. Requires Brave New World.",
        "entrypoint": "Lua/LAArchaeology.lua",
        "database": ("Database/PreserveFeatures.sql",),
        "reload_units": False,
    },
)
VERSION = 1


def folder(project):
    return ROOT / "mods" / project["folder"]


def manifest_path(project):
    return folder(project) / f'{project["name"]} (v {VERSION}).modinfo'


def content_files(project):
    # Explicit content types and subdirectories: no tests, source control,
    # documentation, third-party executables or game assets in the package.
    base = folder(project)
    return sorted(
        p.relative_to(base).as_posix()
        for directory in ("Art", "Database", "Lua", "UI")
        for p in (base / directory).rglob("*")
        if p.is_file() and p.suffix.lower() in (".lua", ".xml", ".sql", ".dds")
    )


def manifest_bytes(project):
    base = folder(project)
    root = ET.Element("Mod", id=project["id"], version=str(VERSION))
    props = ET.SubElement(root, "Properties")
    for tag, value in (
        ("Name", project["name"]), ("Teaser", project["description"]),
        ("Description", project["description"]), ("Authors", "Zachris"),
        ("Stability", "Alpha"), ("HideSetupGame", "0"),
        ("AffectsSavedGames", "1"), ("MinCompatibleSaveVersion", "0"),
        ("SupportsSinglePlayer", "1"), ("SupportsMultiplayer", "0"),
        ("SupportsHotSeat", "0"), ("SupportsMac", "1"),
        ("ReloadAudioSystem", "0"), ("ReloadLandmarkSystem", "0"),
        ("ReloadStrategicViewSystem", "1" if project["reload_units"] else "0"),
        ("ReloadUnitSystem", "1" if project["reload_units"] else "0"),
    ):
        ET.SubElement(props, tag).text = value
    deps = ET.SubElement(root, "Dependencies")
    # BNW includes all gameplay features needed; G&K is deliberately not a
    # separate requirement (players may own BNW without the first expansion).
    ET.SubElement(deps, "Dlc", id=BNW, minversion="0", maxversion="999")
    ET.SubElement(root, "References")
    ET.SubElement(root, "Blocks")
    files = ET.SubElement(root, "Files")
    for relative in content_files(project):
        path = base / relative
        digest = hashlib.md5(path.read_bytes()).hexdigest().upper()
        # Included Lua modules and art need VFS. Entrypoint Lua/XML are loaded
        # by the entrypoint, and SQL is loaded by UpdateDatabase.
        entry = project["entrypoint"]
        import_vfs = (
            relative.startswith("Art/") or
            relative.endswith(".lua") and relative != entry
        )
        ET.SubElement(files, "File", md5=digest, import_=str(int(import_vfs))).text = relative
    # 'import' is a reserved Python keyword but the Civ V attribute is literal.
    for item in files:
        item.set("import", item.attrib.pop("import_"))
    actions = ET.SubElement(root, "Actions")
    activated = ET.SubElement(actions, "OnModActivated")
    for relative in project["database"]:
        ET.SubElement(activated, "UpdateDatabase").text = relative
    entrypoints = ET.SubElement(root, "EntryPoints")
    entry = ET.SubElement(entrypoints, "EntryPoint", type="InGameUIAddin", file=project["entrypoint"])
    ET.SubElement(entry, "Name").text = project["name"]
    ET.SubElement(entry, "Description").text = project["description"]
    ET.indent(root, space="  ")
    return ET.tostring(root, encoding="utf-8", xml_declaration=True) + b"\n"


def manifest_check(project):
    path = manifest_path(project)
    return path.is_file() and path.read_bytes() == manifest_bytes(project)


def package(project, dest, sevenzip=None):
    if not manifest_check(project):
        raise SystemExit(f"Manifest out of date: {manifest_path(project)}")
    base = folder(project)
    name = f'{project["name"]} (v {VERSION})'
    paths = [manifest_path(project).name] + content_files(project)
    dest.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(dest / f'{name}.zip', "w", zipfile.ZIP_DEFLATED) as z:
        for path in paths:
            z.write(base / path, f"{name}/{path}")
    if sevenzip is not None:
        out = (dest / f'{name}.civ5mod').resolve()
        out.unlink(missing_ok=True)
        with tempfile.TemporaryDirectory() as temp:
            stage = Path(temp)
            for relative in paths:
                to = stage / relative
                to.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(base / relative, to)
            subprocess.run([sevenzip, "a", "-t7z", "-mx=7", str(out), *paths],
                           cwd=stage, check=True)
            subprocess.run([sevenzip, "t", str(out)], check=True)
            # Verify extraction, exact root manifest, and unchanged bytes.
            extracted = stage / "__check_extracted"
            subprocess.run([sevenzip, "x", f"-o{extracted}", str(out), "-y"],
                           check=True)
            extracted_files = sorted(p.relative_to(extracted).as_posix()
                                     for p in extracted.rglob("*") if p.is_file())
            if extracted_files != sorted(paths):
                raise RuntimeError(f"Bad archive layout: {extracted_files}")
            for path in paths:
                if (extracted / path).read_bytes() != (base / path).read_bytes():
                    raise RuntimeError(f"Archive bytes differ: {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write-manifests", action="store_true")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--build", action="store_true")
    parser.add_argument("--zip-only", action="store_true",
                        help="Build manual-install ZIPs without Workshop .civ5mod archives.")
    parser.add_argument("--output", type=Path, default=ROOT / "dist")
    args = parser.parse_args()
    if not (args.write_manifests or args.check or args.build):
        parser.error("Choose --write-manifests, --check and/or --build")
    if args.write_manifests:
        for p in PROJECTS:
            manifest_path(p).write_bytes(manifest_bytes(p))
    if args.check or args.build:
        for p in PROJECTS:
            if not manifest_check(p):
                raise SystemExit(f"Manifest out of date: {manifest_path(p)}")
    if args.build:
        sevenzip = None if args.zip_only else (shutil.which("7z") or shutil.which("7zz") or shutil.which("7za"))
        if sevenzip is None and not args.zip_only:
            raise SystemExit("Install 7-Zip, or use --zip-only for manual-install packages.")
        for p in PROJECTS:
            package(p, args.output, sevenzip)


if __name__ == "__main__":
    main()
