import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("validate_reward_retention", ROOT / "scripts/validate_reward_retention.py")
RETENTION = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(RETENTION)


class RewardRetentionMeasurementTests(unittest.TestCase):
    def test_full_width_guid_and_full_uid_fallback_roundtrip(self):
        uids = [
            RETENTION.canonical_guid(1),
            RETENTION.canonical_guid(2).upper(),
            "{" + RETENTION.canonical_guid(3) + "}",
            RETENTION.legacy_uid(4),
            RETENTION.legacy_uid(5) + "-2",
            "u:already-prefixed",
            "reward-€-1",
        ]
        payload = RETENTION.marker_payload(uids, "r2")
        self.assertEqual(set(RETENTION.decode_marker_payload(payload, "r2")), set(uids))
        self.assertEqual(RETENTION.expand_r2_to_current(payload), RETENTION.marker_payload(uids, "current"))
        token = RETENTION.guid_token(uids[0])
        self.assertEqual(len(token), 22)
        self.assertEqual(RETENTION.token_guid(token), uids[0])
        self.assertNotEqual(token, RETENTION.guid_token(RETENTION.canonical_guid(99)))

    def test_current_r2_migration_and_rollback_are_lossless(self):
        for count in (0, 1, 17, 3476, 4096):
            with self.subTest(count=count):
                uids = RETENTION.make_uids(count, "mixed90Guid10Legacy")
                current = RETENTION.marker_payload(uids, "current")
                compact = RETENTION.migrate_current_to_r2(current)
                self.assertEqual(compact, RETENTION.marker_payload(uids, "r2"))
                self.assertEqual(RETENTION.expand_r2_to_current(compact), current)

    def test_ambiguous_or_colliding_encodings_are_rejected(self):
        uid = RETENTION.canonical_guid(10)
        with self.assertRaises(ValueError):
            RETENTION.encode_processed([uid, uid], "r2")
        with self.assertRaises(ValueError):
            RETENTION.decode_processed({"format": "r2", "guid": {}, "other": {uid: True}}, "r2")
        with self.assertRaises(ValueError):
            RETENTION.token_guid(RETENTION.guid_token(uid)[:-1])
        with self.assertRaises(ValueError):
            RETENTION.decode_processed({uid: False}, "current")
        with self.assertRaises(ValueError):
            RETENTION.decode_processed({"format": "r2", "guid": {}}, "r2")

    def test_dedup_model_covers_processed_pending_pets_and_deferred(self):
        pending_uid = RETENTION.canonical_guid(20)
        pet_uid = RETENTION.canonical_guid(21)
        processed_uid = RETENTION.canonical_guid(22)
        legacy_uid = RETENTION.legacy_uid(23)
        deferred = RETENTION.make_deferred()
        deferred_uid = next(iter(deferred["entitlements"]))
        for representation in RETENTION.REPRESENTATIONS:
            with self.subTest(representation=representation):
                empty = RETENTION.marker_payload([], representation)
                processed = RETENTION.marker_payload([processed_uid, legacy_uid], representation)
                self.assertTrue(RETENTION.has_reward_uid(pending_uid, empty, representation, pending=[{"petUid": pending_uid}]))
                self.assertTrue(RETENTION.has_reward_uid(pet_uid, empty, representation, pets=[{"uid": pet_uid}]))
                self.assertTrue(RETENTION.has_reward_uid(deferred_uid, empty, representation, deferred=deferred))
                self.assertTrue(RETENTION.has_reward_uid(processed_uid, processed, representation))
                self.assertTrue(RETENTION.has_reward_uid(legacy_uid, processed, representation))
                self.assertFalse(RETENTION.has_reward_uid(RETENTION.canonical_guid(24), processed, representation))

    def test_generated_measurement_is_deterministic_and_pins_key_sizes(self):
        report = RETENTION.build_report()
        generated = json.loads(RETENTION.GENERATED.read_text())
        self.assertEqual(report, generated)
        marker = next(row for row in report["markerCases"] if row["markers"] == 4096 and row["population"] == "canonicalGuid")
        self.assertEqual(marker["representations"]["current"]["bytes"], 180274)
        self.assertEqual(marker["representations"]["fullUidArray"]["bytes"], 159794)
        self.assertEqual(marker["representations"]["r2"]["bytes"], 122964)
        combined = next(row for row in report["combinedCases"] if row["markers"] == 4096 and row["population"] == "canonicalGuid")
        self.assertEqual(combined["representations"]["current"]["mainPlusSeparateDeferredBytes"], 186672)
        self.assertEqual(combined["representations"]["r2"]["mainPlusSeparateDeferredBytes"], 129362)

    def test_capacity_is_provisional_and_production_scope_is_unchanged(self):
        report = RETENTION.build_report()
        capacity = report["capacityProposal"]
        self.assertEqual(report["maxProcessedRewards"], 4096)
        self.assertEqual(capacity["recommendedCapacity"], 5120)
        self.assertEqual(capacity["status"], "PROPOSED_LOCAL_ESTIMATE_NOT_APPROVED")
        self.assertGreaterEqual(capacity["canonicalHeadroomPercentOfCurrent"], 10)
        self.assertGreaterEqual(capacity["mixedHeadroomPercentOfCurrent"], 10)
        self.assertLess(capacity["legacyHeadroomPercentOfCurrent"], 10)
        self.assertIn("MaxProcessedRewards = 4096", (ROOT / "src/shared/PetIndexConfig.lua").read_text())
        self.assertTrue(all(not value for value in report["scope"].values()))


if __name__ == "__main__":
    unittest.main()
