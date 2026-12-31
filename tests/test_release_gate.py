import importlib.util
import tempfile
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[1] / "scripts/release_gate.py"
SPEC = importlib.util.spec_from_file_location("release_gate", MODULE_PATH)
release_gate = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(release_gate)


class ReleaseGateTests(unittest.TestCase):
    def create_project(self, root, store_ids, checked=(), place=True):
        config = root / "src/shared/MonetizationConfig.lua"
        config.parent.mkdir(parents=True)
        offers = "\n".join(
            f"{offer_id} = {{\n  StoreId = {store_id}\n}}"
            for offer_id, store_id in zip(release_gate.OFFER_IDS, store_ids)
        )
        config.write_text(offers)
        checklist = root / "docs/owner_checklist_v1.md"
        checklist.parent.mkdir(parents=True)
        items = ("1b", "2", "3", "4", "5", "6", "7", "7b", "8")
        checklist.write_text("\n".join(f"- [{'x' if item in checked else ' '}] **{item}.** Evidence" for item in items))
        place_path = root / "ColossusHatch.rbxlx"
        if place:
            place_path.write_bytes(b"place")
        return place_path

    def test_ready_project_passes(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(release_gate.REQUIRED_CHECKLIST)
            place = self.create_project(root, range(101, 109), checked)
            self.assertEqual(release_gate.evaluate(root, place), [])

    def test_legacy_index_scope_decision_is_required(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(item for item in release_gate.REQUIRED_CHECKLIST if item != "7b")
            place = self.create_project(root, range(101, 109), checked)
            blockers = release_gate.evaluate(root, place)
            self.assertIn("legacy_index_scope_decision", blockers)
            self.assertNotIn("promo_live_ops_decision", blockers)

    def test_zero_and_duplicate_store_ids_are_blocked(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(release_gate.REQUIRED_CHECKLIST)
            place = self.create_project(root, (0, 2, 2, 4, 5, 6, 7, 8), checked)
            blockers = release_gate.evaluate(root, place)
            self.assertIn("store_ids_unconfigured", blockers)
            self.assertIn("store_ids_not_unique", blockers)

    def test_zero_ids_are_not_reported_as_duplicates(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(release_gate.REQUIRED_CHECKLIST)
            place = self.create_project(root, (0,) * 8, checked)
            blockers = release_gate.evaluate(root, place)
            self.assertIn("store_ids_unconfigured", blockers)
            self.assertNotIn("store_ids_not_unique", blockers)

    def test_unchecked_owner_items_and_missing_place_are_blocked(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.create_project(root, range(101, 109), place=False)
            blockers = release_gate.evaluate(root)
            for code in release_gate.REQUIRED_CHECKLIST.values():
                self.assertIn(code, blockers)
            self.assertIn("place_artifact_missing", blockers)

    def test_required_offer_cannot_be_replaced(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(release_gate.REQUIRED_CHECKLIST)
            place = self.create_project(root, range(101, 109), checked)
            config = root / "src/shared/MonetizationConfig.lua"
            config.write_text(config.read_text().replace("CombatBundle = {", "UnknownOffer = {", 1))
            self.assertIn("store_id_count", release_gate.evaluate(root, place))

    def test_wrong_store_id_count_is_blocked(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            checked = tuple(release_gate.REQUIRED_CHECKLIST)
            place = self.create_project(root, range(101, 108), checked)
            self.assertIn("store_id_count", release_gate.evaluate(root, place))


if __name__ == "__main__":
    unittest.main()
