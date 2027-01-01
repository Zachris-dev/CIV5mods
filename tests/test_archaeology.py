"""Regression tests for the shipped SQL, not a simulation of Civ V gameplay."""
import sqlite3
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SQL = (ROOT / "mods/less-destructive-archaeology/Database/PreserveFeatures.sql").read_text()


class PreserveFeatures(unittest.TestCase):
    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.addCleanup(self.db.close)
        self.db.execute("""CREATE TABLE BuildFeatures (
            BuildType TEXT, Cost INTEGER, PrereqTech TEXT, FeatureType TEXT,
            Time INTEGER, Production INTEGER, Remove INTEGER,
            PRIMARY KEY (BuildType, FeatureType)
        )""")
        # BNW feature work/prerequisites and clearing values; minimal fixture.
        features = [
            ("FEATURE_FOREST", "TECH_MINING", 400, 20),
            ("FEATURE_JUNGLE", "TECH_BRONZE_WORKING", 700, 0),
            ("FEATURE_MARSH", "TECH_MASONRY", 600, 0),
        ]
        for feature, tech, time, production in features:
            self.db.executemany("INSERT INTO BuildFeatures VALUES (?, ?, ?, ?, ?, ?, ?)", [
                ("BUILD_ARCHAEOLOGY_DIG", 0, tech, feature, time, production, 1),
                ("BUILD_TRADING_POST", 0, tech, feature, time, 0, 0),
                ("BUILD_FARM", 0, tech, feature, time, production, 1),
            ])
        # A hypothetical feature introduced by another mod must not be changed.
        self.db.execute("INSERT INTO BuildFeatures VALUES (?, ?, ?, ?, ?, ?, ?)",
                        ("BUILD_ARCHAEOLOGY_DIG", 5, "TECH_TEST", "FEATURE_TEST", 250, 12, 1))

    def rows(self):
        return self.db.execute("SELECT * FROM BuildFeatures ORDER BY BuildType, FeatureType").fetchall()

    def test_only_vegetation_flags_change(self):
        before = self.rows()
        self.db.executescript(SQL)
        expected = [
            (*row[:5], 0, 0) if row[0] == "BUILD_ARCHAEOLOGY_DIG"
            and row[3] in ("FEATURE_FOREST", "FEATURE_JUNGLE", "FEATURE_MARSH")
            else row for row in before
        ]
        self.assertEqual(self.rows(), expected)

    def test_matches_trading_post(self):
        self.db.executescript(SQL)
        def feature_rules(build):
            return self.db.execute(
                "SELECT Cost, PrereqTech, FeatureType, Time, Production, Remove "
                "FROM BuildFeatures WHERE BuildType = ? AND FeatureType != 'FEATURE_TEST' "
                "ORDER BY FeatureType", (build,)).fetchall()
        self.assertEqual(feature_rules("BUILD_ARCHAEOLOGY_DIG"),
                         feature_rules("BUILD_TRADING_POST"))
        self.assertEqual(len(feature_rules("BUILD_ARCHAEOLOGY_DIG")), 3)

    def test_idempotent(self):
        self.db.executescript(SQL)
        once = self.rows()
        self.db.executescript(SQL)
        self.assertEqual(self.rows(), once)


if __name__ == "__main__":
    unittest.main()
