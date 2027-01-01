"""Independent manifests and actual manual-install archives."""
import hashlib
import sys
import tempfile
import unittest
import uuid
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import package_mods as pm


class Packaging(unittest.TestCase):
    def test_mod_ids_independent_and_manifests_current(self):
        ids = set()
        for project in pm.PROJECTS:
            path = pm.manifest_path(project)
            self.assertTrue(pm.manifest_check(project), str(path))
            root = ET.parse(path).getroot()
            ids.add(uuid.UUID(root.attrib["id"]))
            self.assertEqual(root.findtext("Properties/SupportsSinglePlayer"), "1")
            self.assertEqual(root.findtext("Properties/SupportsMultiplayer"), "0")
            self.assertEqual(root.findtext("Properties/AffectsSavedGames"), "1")
            self.assertEqual(root.find("Dependencies/Dlc").attrib["id"], pm.BNW)
            self.assertEqual(root.findall("Dependencies/Mod"), [])
            declared = {file.text: file for file in root.findall("Files/File")}
            self.assertEqual(set(declared), set(pm.content_files(project)))
            self.assertEqual(root.find("EntryPoints/EntryPoint").attrib["file"], project["entrypoint"])
            self.assertEqual([x.text for x in root.findall("Actions/OnModActivated/UpdateDatabase")],
                             list(project["database"]))
            for filename, file in declared.items():
                self.assertEqual(file.attrib["md5"], hashlib.md5((pm.folder(project)/filename).read_bytes()).hexdigest().upper())
                self.assertIn(file.attrib["import"], ("0", "1"))
                if filename.startswith("Art/") or (filename.endswith(".lua") and filename != project["entrypoint"]):
                    self.assertEqual(file.attrib["import"], "1")
        self.assertEqual(len(ids), 2)

    def test_manual_install_zip(self):
        with tempfile.TemporaryDirectory() as temp:
            for project in pm.PROJECTS:
                pm.package(project, Path(temp))
                name = f'{project["name"]} (v {pm.VERSION})'
                with zipfile.ZipFile(Path(temp)/f"{name}.zip") as z:
                    expected = [pm.manifest_path(project).name] + pm.content_files(project)
                    self.assertEqual(sorted(z.namelist()), sorted(f"{name}/{p}" for p in expected))
                    self.assertIsNone(z.testzip())
                    for p in expected:
                        self.assertEqual(z.read(f"{name}/{p}"), (pm.folder(project)/p).read_bytes())


if __name__ == "__main__":
    unittest.main()
