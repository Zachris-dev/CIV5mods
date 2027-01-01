"""SQL contract tests using a deliberately small, BNW-shaped database."""
import sqlite3
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SQL = (ROOT / "mods/preserve-and-relocate/Database/Transports.sql").read_text()


class TransportDefinitions(unittest.TestCase):
    def setUp(self):
        db = self.db = sqlite3.connect(":memory:")
        self.addCleanup(db.close)
        db.executescript("""
        CREATE TABLE UnitClasses(Type TEXT PRIMARY KEY, Description TEXT, DefaultUnit TEXT);
        CREATE TABLE Improvements(Type TEXT PRIMARY KEY, IconAtlas TEXT, PortraitIndex INTEGER);
        CREATE TABLE Units(
          Type TEXT PRIMARY KEY, Class TEXT, Description TEXT, Civilopedia TEXT,
          Strategy TEXT, Help TEXT, Cost INTEGER, FaithCost INTEGER, Moves INTEGER,
          Combat INTEGER, RangedCombat INTEGER, CombatLimit INTEGER, Domain TEXT,
          DefaultUnitAI TEXT, Capture TEXT, CivilianAttackPriority TEXT,
          HurryCostModifier INTEGER, AdvancedStartCost INTEGER, WorkRate INTEGER,
          UnitArtInfo TEXT, MoveRate TEXT, IconAtlas TEXT, PortraitIndex INTEGER,
          UnitFlagAtlas TEXT, UnitFlagIconOffset INTEGER);
        CREATE TABLE Builds(Type TEXT PRIMARY KEY, ImprovementType TEXT, Kill INTEGER);
        CREATE TABLE Unit_Builds(UnitType TEXT, BuildType TEXT, PRIMARY KEY(UnitType,BuildType));
        CREATE TABLE Unit_AITypes(UnitType TEXT, UnitAIType TEXT, PRIMARY KEY(UnitType,UnitAIType));
        CREATE TABLE IconTextureAtlases(Atlas TEXT,IconSize INTEGER,Filename TEXT,IconsPerRow INTEGER,IconsPerColumn INTEGER);
        CREATE TABLE Language_en_US(Tag TEXT PRIMARY KEY, Text TEXT);
        INSERT INTO Units(Type,UnitArtInfo,MoveRate,Moves,WorkRate)
        VALUES ('UNIT_SS_BOOSTER','ART_DEF_UNIT_SS_BOOSTER','WHEELED',2,0),
               ('UNIT_WORKER','ART_DEF_UNIT_WORKER','BIPED',4,250);
        INSERT INTO Unit_Builds VALUES('UNIT_WORKER','BUILD_MINE');
        """)
        for idx, name in enumerate(("ACADEMY", "CUSTOMS_HOUSE", "MANUFACTORY")):
            db.execute("INSERT INTO Improvements VALUES(?,?,?)",
                       (f"IMPROVEMENT_{name}", "TERRAIN_ATLAS", idx + 7))
            db.execute("INSERT INTO Builds VALUES(?,?,?)",
                       (f"BUILD_{name}", f"IMPROVEMENT_{name}", 1))
            # Non-consuming variants must not become deploy actions.
            db.execute("INSERT INTO Builds VALUES(?,?,?)",
                       (f"BUILD_TEST_{name}", f"IMPROVEMENT_{name}", 0))
        db.executescript(SQL)

    def test_units_are_vulnerable_non_trainable_and_self_capturing(self):
        rows = self.db.execute("""SELECT Class, Capture, Cost, FaithCost, Moves, Combat,
            RangedCombat, Domain, DefaultUnitAI, UnitArtInfo, MoveRate, WorkRate
            FROM Units WHERE Type LIKE 'UNIT_PR_%'""").fetchall()
        self.assertEqual(len(rows), 3)
        for cls, capture, *values in rows:
            self.assertEqual(cls, capture)
            self.assertEqual(values, [-1,-1,2,0,0,"DOMAIN_LAND","UNITAI_UNKNOWN",
                                      "ART_DEF_UNIT_SS_BOOSTER","WHEELED",1000])

    def test_one_native_consuming_build_and_correct_portrait_per_transport(self):
        names = [("ACADEMY", "ACADEMY"), ("CUSTOMS", "CUSTOMS_HOUSE"),
                 ("MANUFACTORY", "MANUFACTORY")]
        for index, (unit, imp) in enumerate(names):
            name = f"UNIT_PR_PACKED_{unit}"
            row = self.db.execute("""SELECT Unit_Builds.BuildType, Units.IconAtlas,
                Units.PortraitIndex, Units.UnitFlagIconOffset
                FROM Unit_Builds JOIN Units ON Unit_Builds.UnitType=Units.Type
                WHERE Units.Type=?""", (name,)).fetchall()
            self.assertEqual(row, [(f"BUILD_{imp}","TERRAIN_ATLAS",index+7,index)])

    def test_advancing_worker_and_existing_booster_untouched(self):
        self.assertEqual(self.db.execute("SELECT Moves, WorkRate FROM Units WHERE Type='UNIT_WORKER'").fetchone(), (4,250))
        self.assertEqual(self.db.execute("SELECT BuildType FROM Unit_Builds WHERE UnitType='UNIT_WORKER'").fetchall(), [("BUILD_MINE",)])
        self.assertEqual(self.db.execute("SELECT UnitArtInfo FROM Units WHERE Type='UNIT_SS_BOOSTER'").fetchone(),
                         ("ART_DEF_UNIT_SS_BOOSTER",))

    def test_flag_atlas_layout_matches_texture(self):
        atlas = self.db.execute("SELECT IconSize,Filename,IconsPerRow,IconsPerColumn FROM IconTextureAtlases").fetchone()
        self.assertEqual(atlas, (32,"PRPackedFlags32.dds",4,1))
        dds = (ROOT / "mods/preserve-and-relocate/Art" / atlas[1]).read_bytes()
        self.assertEqual(dds[:4], b"DDS ")
        self.assertEqual(int.from_bytes(dds[12:16],"little"), 32)
        self.assertEqual(int.from_bytes(dds[16:20],"little"), 128)


if __name__ == "__main__":
    unittest.main()
