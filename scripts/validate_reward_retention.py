import argparse
import base64
import hashlib
import json
from pathlib import Path
import platform
import re
import statistics
import sys
import time
import tracemalloc
import uuid

ROOT = Path(__file__).resolve().parents[1]
GENERATED = ROOT / "docs/audits/reward_retention_2026-12-31.json"
BASELINE = "9762230da669ff40de25711f83f9643a376c9ea0"
CURRENT_CAPACITY = 4096
PROPOSED_CAPACITY = 5120
REQUIRED_COUNTS = (0, 3476, 4096)
REPRESENTATIONS = ("current", "fullUidArray", "r2")
CANONICAL_GUID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
BASE64URL_128 = re.compile(r"^[A-Za-z0-9_-]{22}$")


def canonical_json(value):
    return json.dumps(
        value,
        ensure_ascii=False,
        allow_nan=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")


def canonical_guid(index, salt="reward"):
    raw = bytearray(hashlib.sha256(f"{salt}:{index}".encode("utf-8")).digest()[:16])
    raw[6] = (raw[6] & 0x0F) | 0x40
    raw[8] = (raw[8] & 0x3F) | 0x80
    return str(uuid.UUID(bytes=bytes(raw)))


def legacy_uid(index):
    return f"legacy-v1-{index:016x}"


def make_uids(count, population):
    if population == "canonicalGuid":
        return [canonical_guid(index) for index in range(count)]
    if population == "legacyV1":
        return [legacy_uid(index) for index in range(count)]
    if population == "mixed90Guid10Legacy":
        return [legacy_uid(index) if index % 10 == 0 else canonical_guid(index, "mixed") for index in range(count)]
    raise ValueError(f"Unknown population: {population}")


def guid_token(uid):
    if not CANONICAL_GUID.fullmatch(uid):
        raise ValueError("Not a canonical lowercase GUID")
    return base64.urlsafe_b64encode(uuid.UUID(uid).bytes).decode("ascii").rstrip("=")


def token_guid(token):
    if not BASE64URL_128.fullmatch(token):
        raise ValueError("Invalid 128-bit Base64URL token")
    raw = base64.urlsafe_b64decode(token + "==")
    if len(raw) != 16:
        raise ValueError("Invalid decoded GUID length")
    uid = str(uuid.UUID(bytes=raw))
    if guid_token(uid) != token:
        raise ValueError("Non-canonical Base64URL encoding")
    return uid


def validate_uids(uids):
    for uid in uids:
        if not isinstance(uid, str) or not uid:
            raise ValueError("Invalid UID")
    if len(set(uids)) != len(uids):
        raise ValueError("Duplicate UID")


def encode_processed(uids, representation):
    validate_uids(uids)
    if representation == "current":
        return {uid: True for uid in uids}
    if representation == "fullUidArray":
        return list(uids)
    if representation != "r2":
        raise ValueError(f"Unknown representation: {representation}")
    guid = {}
    other = {}
    token_uids = {}
    for uid in uids:
        if CANONICAL_GUID.fullmatch(uid):
            token = guid_token(uid)
            if token in token_uids and token_uids[token] != uid:
                raise ValueError("GUID token collision")
            token_uids[token] = uid
            guid[token] = True
        else:
            other[uid] = True
    return {"format": "r2", "guid": guid, "other": other}


def is_r2_envelope(value):
    return (
        isinstance(value, dict)
        and set(value) == {"format", "guid", "other"}
        and value.get("format") == "r2"
        and isinstance(value.get("guid"), dict)
        and isinstance(value.get("other"), dict)
    )


def decode_processed(value, representation):
    if representation == "current":
        if not isinstance(value, dict):
            raise ValueError("Invalid current map")
        for uid, marker in value.items():
            if not isinstance(uid, str) or not uid or marker is not True:
                raise ValueError("Invalid current marker")
        uids = list(value)
    elif representation == "fullUidArray":
        if not isinstance(value, list):
            raise ValueError("Invalid full UID array")
        uids = list(value)
    elif representation == "r2":
        if not is_r2_envelope(value):
            raise ValueError("Ambiguous R2 envelope")
        for entries in (value["guid"], value["other"]):
            for uid, marker in entries.items():
                if not isinstance(uid, str) or not uid or marker is not True:
                    raise ValueError("Invalid R2 marker")
        uids = [token_guid(token) for token in value["guid"]]
        for uid in value["other"]:
            if CANONICAL_GUID.fullmatch(uid):
                raise ValueError("Canonical GUID in full-UID fallback")
            uids.append(uid)
    else:
        raise ValueError(f"Unknown representation: {representation}")
    validate_uids(uids)
    return uids


def marker_payload(uids, representation):
    return {
        "processedRewards": encode_processed(uids, representation),
        "processedRewardCount": len(uids),
    }


def decode_marker_payload(payload, representation):
    if set(payload) != {"processedRewards", "processedRewardCount"}:
        raise ValueError("Invalid marker payload fields")
    uids = decode_processed(payload["processedRewards"], representation)
    if payload["processedRewardCount"] != len(uids):
        raise ValueError("Processed count mismatch")
    return uids


def migrate_current_to_r2(payload):
    uids = decode_marker_payload(payload, "current")
    return marker_payload(uids, "r2")


def expand_r2_to_current(payload):
    uids = decode_marker_payload(payload, "r2")
    return marker_payload(uids, "current")


def processed_lookup(payload, uid, representation):
    processed = payload["processedRewards"]
    if representation == "current":
        return processed.get(uid) is True
    if representation == "fullUidArray":
        return uid in processed
    if representation == "r2":
        if not is_r2_envelope(processed):
            raise ValueError("Ambiguous R2 envelope")
        if CANONICAL_GUID.fullmatch(uid):
            return processed["guid"].get(guid_token(uid)) is True
        return processed["other"].get(uid) is True
    raise ValueError(f"Unknown representation: {representation}")


def has_reward_uid(uid, processed_payload, representation, pending=(), pets=(), deferred=None):
    if processed_lookup(processed_payload, uid, representation):
        return True
    if any(reward.get("petUid") == uid for reward in pending):
        return True
    if any(pet.get("uid") == uid for pet in pets):
        return True
    if deferred is not None:
        entitlement = deferred.get("entitlements", {}).get(uid)
        if isinstance(entitlement, dict) and entitlement.get("entitlementId") == uid:
            return True
    return False


def make_pending():
    rarities = ("Common", "Rare", "Epic", "Legendary")
    traits = (None, "Splitter", "Shatter", "Volt", "Greed", "Overclock")
    rewards = []
    for index in range(8):
        reward = {
            "cycleId": 1700000000 + index,
            "petUid": canonical_guid(index, "stock"),
            "petId": ("Hamster", "Frog", "Goldfish", "Owl")[index % 4],
            "rarity": rarities[index % len(rarities)],
            "tier": index % 8 + 1,
            "bossTier": index % 8 + 1,
            "damageShare": 0.125,
            "tierPenalty": index % 3,
            "variant": ("Base", "Gold", "Diamond", "Rainbow")[index % 4],
            "acquiredAt": 1700000100 + index,
            "pityAfter": index,
            "skipReveal": index % 2 == 0,
        }
        trait = traits[index % len(traits)]
        if trait is not None:
            reward["trait"] = trait
        rewards.append(reward)
    return rewards


def make_pets():
    pets = []
    for index in range(8):
        pet = {
            "uid": canonical_guid(index + 4, "stock"),
            "petId": ("Hamster", "Frog", "Goldfish", "Owl")[index % 4],
            "rarity": ("Common", "Rare", "Epic", "Legendary")[index % 4],
            "tier": index % 8 + 1,
            "variant": ("Base", "Gold", "Diamond", "Rainbow")[index % 4],
            "acquiredAt": 1700000100 + index + 4,
        }
        if index % 3 == 0:
            pet["trait"] = "Greed"
        pets.append(pet)
    return pets


def make_quarantines():
    reward_reasons = (
        "AmbiguousLegacyReward",
        "LegacyRewardAlreadyProcessed",
        "LegacyRewardUidCollision",
        "InvalidLegacyRewardIdentity",
    )
    pet_reasons = (
        "LegacyPetUidCollision",
        "InvalidLegacyPetIdentity",
        "InvalidLegacyPetUid",
        "LegacyPetUidCollision",
    )
    rewards = []
    pets = []
    for index in range(4):
        reward = {
            "petId": "Frog",
            "cycleId": 3 + index,
            "acquiredAt": 50 + index,
            "rarity": "Rare",
            "tier": 2,
            "variant": "Base",
        }
        if index % 2 == 0:
            reward["petUid"] = canonical_guid(index, "quarantine-reward")
        rewards.append({"reason": reward_reasons[index], "reward": reward})
        pet = {
            "uid": canonical_guid(index, "quarantine-pet") if index != 2 else "",
            "petId": "Hamster",
            "acquiredAt": 75 + index,
            "rarity": "Epic",
            "tier": 3,
            "variant": "Gold",
            "trait": "Shatter",
        }
        pets.append({"reason": pet_reasons[index], "pet": pet})
    return rewards, pets


def make_deferred():
    entitlements = {}
    for index in range(8):
        uid = canonical_guid(index, "deferred")
        entitlements[uid] = {
            "version": 1,
            "entitlementId": uid,
            "cycleId": 1700000200 + index,
            "bossTier": index % 8 + 1,
            "tier": index % 8 + 1,
            "damageShare": 0.125,
            "tierPenalty": index % 3,
            "acquiredAt": 1700000300 + index,
            "skipReveal": True,
        }
    return {"version": 1, "entitlements": entitlements}


def combined_payload(uids, representation):
    quarantined_rewards, quarantined_pets = make_quarantines()
    return {
        "pets": make_pets(),
        "pendingRewards": make_pending(),
        "petIndex": {
            "processedRewards": encode_processed(uids, representation),
            "processedRewardCount": len(uids),
            "quarantinedRewards": quarantined_rewards,
            "quarantinedPets": quarantined_pets,
        },
    }


def size_row(payload):
    raw = canonical_json(payload)
    return {"bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest()}


def measure_marker_case(count, population):
    uids = make_uids(count, population)
    row = {"markers": count, "population": population, "representations": {}}
    for representation in REPRESENTATIONS:
        payload = marker_payload(uids, representation)
        decoded = decode_marker_payload(payload, representation)
        row["representations"][representation] = {
            **size_row(payload),
            "roundTrip": set(decoded) == set(uids) and len(decoded) == len(uids),
        }
    current = row["representations"]["current"]["bytes"]
    for representation in ("fullUidArray", "r2"):
        compact = row["representations"][representation]["bytes"]
        row["representations"][representation]["savingsBytesVsCurrent"] = current - compact
        row["representations"][representation]["savingsPercentVsCurrent"] = round((current - compact) * 100 / current, 3) if current else 0.0
    migrated = migrate_current_to_r2(marker_payload(uids, "current"))
    expanded = expand_r2_to_current(migrated)
    row["migrationRoundTrip"] = expand_r2_to_current(migrated) == marker_payload(uids, "current")
    row["r2MatchesDirectEncoding"] = migrated == marker_payload(uids, "r2")
    row["rollbackRoundTrip"] = expanded == marker_payload(uids, "current")
    return row


def measure_combined_case(count, population):
    uids = make_uids(count, population)
    deferred = make_deferred()
    deferred_bytes = size_row(deferred)["bytes"]
    row = {"markers": count, "population": population, "deferredBytes": deferred_bytes, "representations": {}}
    for representation in REPRESENTATIONS:
        main_bytes = size_row(combined_payload(uids, representation))["bytes"]
        row["representations"][representation] = {
            "mainRewardSubsetBytes": main_bytes,
            "mainPlusSeparateDeferredBytes": main_bytes + deferred_bytes,
        }
    current = row["representations"]["current"]["mainPlusSeparateDeferredBytes"]
    for representation in ("fullUidArray", "r2"):
        compact = row["representations"][representation]["mainPlusSeparateDeferredBytes"]
        row["representations"][representation]["savingsBytesVsCurrent"] = current - compact
        row["representations"][representation]["savingsPercentVsCurrent"] = round((current - compact) * 100 / current, 3) if current else 0.0
    return row


def build_report():
    cases = [(count, "canonicalGuid") for count in (*REQUIRED_COUNTS, PROPOSED_CAPACITY)]
    cases += [(count, "legacyV1") for count in (3476, 4096, PROPOSED_CAPACITY)]
    cases += [(count, "mixed90Guid10Legacy") for count in (4096, PROPOSED_CAPACITY)]
    marker_cases = [measure_marker_case(count, population) for count, population in cases]
    combined_cases = [measure_combined_case(count, population) for count, population in cases]
    quarantined_rewards, quarantined_pets = make_quarantines()
    stocks = {
        "pendingRewards": {"count": 8, **size_row(make_pending())},
        "pets": {"count": 8, "sharedPendingUids": 4, **size_row(make_pets())},
        "quarantinedRewards": {"count": 4, **size_row(quarantined_rewards)},
        "quarantinedPets": {"count": 4, **size_row(quarantined_pets)},
        "deferred": {"count": 8, **size_row(make_deferred())},
    }
    current_combined = next(
        row for row in combined_cases if row["markers"] == CURRENT_CAPACITY and row["population"] == "canonicalGuid"
    )
    proposed_combined = next(
        row for row in combined_cases if row["markers"] == PROPOSED_CAPACITY and row["population"] == "canonicalGuid"
    )
    current_bytes = current_combined["representations"]["current"]["mainPlusSeparateDeferredBytes"]
    proposed_bytes = proposed_combined["representations"]["r2"]["mainPlusSeparateDeferredBytes"]
    legacy_proposed = next(
        row for row in combined_cases if row["markers"] == PROPOSED_CAPACITY and row["population"] == "legacyV1"
    )
    legacy_current = next(
        row for row in combined_cases if row["markers"] == CURRENT_CAPACITY and row["population"] == "legacyV1"
    )
    mixed_proposed = next(
        row
        for row in combined_cases
        if row["markers"] == PROPOSED_CAPACITY and row["population"] == "mixed90Guid10Legacy"
    )
    mixed_current = next(
        row
        for row in combined_cases
        if row["markers"] == CURRENT_CAPACITY and row["population"] == "mixed90Guid10Legacy"
    )
    mixed_current_bytes = mixed_current["representations"]["current"]["mainPlusSeparateDeferredBytes"]
    mixed_proposed_bytes = mixed_proposed["representations"]["r2"]["mainPlusSeparateDeferredBytes"]
    legacy_current_bytes = legacy_current["representations"]["current"]["mainPlusSeparateDeferredBytes"]
    legacy_proposed_bytes = legacy_proposed["representations"]["r2"]["mainPlusSeparateDeferredBytes"]
    capacity = {
        "status": "PROPOSED_LOCAL_ESTIMATE_NOT_APPROVED",
        "currentCapacity": CURRENT_CAPACITY,
        "recommendedCapacity": PROPOSED_CAPACITY,
        "additionalMarkers": PROPOSED_CAPACITY - CURRENT_CAPACITY,
        "capacityIncreasePercent": round((PROPOSED_CAPACITY - CURRENT_CAPACITY) * 100 / CURRENT_CAPACITY, 3),
        "additionalMarkersBeyondLevel80": PROPOSED_CAPACITY - 3476,
        "currentCanonicalCombinedBytes": current_bytes,
        "proposedR2CanonicalCombinedBytes": proposed_bytes,
        "canonicalHeadroomBytes": current_bytes - proposed_bytes,
        "canonicalHeadroomPercentOfCurrent": round((current_bytes - proposed_bytes) * 100 / current_bytes, 3),
        "mixedCurrentCombinedBytes": mixed_current_bytes,
        "mixedProposedR2CombinedBytes": mixed_proposed_bytes,
        "mixedHeadroomBytes": mixed_current_bytes - mixed_proposed_bytes,
        "mixedHeadroomPercentOfCurrent": round((mixed_current_bytes - mixed_proposed_bytes) * 100 / mixed_current_bytes, 3),
        "legacyCurrentCombinedBytes": legacy_current_bytes,
        "legacyProposedR2CombinedBytes": legacy_proposed_bytes,
        "legacyHeadroomBytes": legacy_current_bytes - legacy_proposed_bytes,
        "legacyHeadroomPercentOfCurrent": round((legacy_current_bytes - legacy_proposed_bytes) * 100 / legacy_current_bytes, 3),
        "safetyPolicy": "Provisional 5120 only with at least 10 percent modeled byte headroom for the measured UID mix; 10 percent is a planning margin, not a Roblox limit",
        "condition": "Final number requires real test-copy UID-mix and Roblox serialization measurement; no DataStore limit is assumed",
    }
    return {
        "schema": "reward-retention-measurement-v1",
        "baseline": BASELINE,
        "dataStoreVersion": 9,
        "deferredVersion": 1,
        "measurementClass": "LOCAL_ESTIMATE_NOT_ROBLOX_MEASUREMENT",
        "serialization": {
            "format": "UTF-8 compact JSON",
            "sortKeys": True,
            "separators": [",", ":"],
            "ensureAscii": False,
            "excluded": ["DataStore key names", "Roblox internal metadata", "network overhead", "full unrelated player-data fields"],
        },
        "maxProcessedRewards": CURRENT_CAPACITY,
        "representativeStocks": stocks,
        "stockModel": "8 pending and 8 pets with 4 shared retry UIDs; 4 quarantined rewards; 4 quarantined pets; 8 deferred entitlements in the separate existing key",
        "markerCases": marker_cases,
        "combinedCases": combined_cases,
        "capacityProposal": capacity,
        "scope": {
            "productionCodeChanged": False,
            "newDataStoreKeys": False,
            "eviction": False,
            "legacyTruncation": False,
            "xpCap": False,
            "realDataStoreAccess": False,
        },
    }


def self_test():
    special = [
        canonical_guid(1),
        canonical_guid(2).upper(),
        "{" + canonical_guid(3) + "}",
        legacy_uid(4),
        legacy_uid(5) + "-2",
        "guid-00000001",
        "u:already-prefixed",
        "reward-€-1",
    ]
    current = marker_payload(special, "current")
    r2 = migrate_current_to_r2(current)
    assert expand_r2_to_current(r2) == current
    assert set(decode_marker_payload(r2, "r2")) == set(special)
    assert guid_token(canonical_guid(6)) != guid_token(canonical_guid(7))
    assert len(guid_token(canonical_guid(6))) == 22
    assert token_guid(guid_token(canonical_guid(6))) == canonical_guid(6)
    for invalid in ("", "abc", guid_token(canonical_guid(6)) + "A", guid_token(canonical_guid(6))[:-1] + "+"):
        try:
            token_guid(invalid)
        except (ValueError, TypeError):
            pass
        else:
            raise AssertionError("Invalid token accepted")
    try:
        encode_processed([special[0], special[0]], "r2")
    except ValueError:
        pass
    else:
        raise AssertionError("Duplicate UID accepted")
    ambiguous = {"format": "r2", "guid": {}, "other": {canonical_guid(8): True}}
    try:
        decode_processed(ambiguous, "r2")
    except ValueError:
        pass
    else:
        raise AssertionError("Fallback invariant violation accepted")
    uid = canonical_guid(9)
    pending = [{"petUid": uid}]
    pets = [{"uid": uid}]
    deferred = make_deferred()
    deferred_uid = next(iter(deferred["entitlements"]))
    empty = marker_payload([], "r2")
    assert has_reward_uid(uid, empty, "r2", pending=pending)
    assert has_reward_uid(uid, empty, "r2", pets=pets)
    assert has_reward_uid(deferred_uid, empty, "r2", deferred=deferred)
    processed = marker_payload([uid, legacy_uid(10)], "r2")
    assert has_reward_uid(uid, processed, "r2")
    assert has_reward_uid(legacy_uid(10), processed, "r2")
    assert not has_reward_uid(canonical_guid(11), processed, "r2")


def validate_report(report):
    errors = []
    if report.get("baseline") != BASELINE:
        errors.append("Baseline mismatch")
    if report.get("dataStoreVersion") != 9 or report.get("deferredVersion") != 1:
        errors.append("DataStore versions changed")
    if report.get("measurementClass") != "LOCAL_ESTIMATE_NOT_ROBLOX_MEASUREMENT":
        errors.append("Local-estimate label missing")
    if report.get("maxProcessedRewards") != CURRENT_CAPACITY:
        errors.append("Current capacity changed")
    config = (ROOT / "src/shared/PetIndexConfig.lua").read_text()
    if "MaxProcessedRewards = 4096" not in config:
        errors.append("Production MaxProcessedRewards is not 4096")
    for case_type in ("markerCases", "combinedCases"):
        cases = report.get(case_type, [])
        for count in REQUIRED_COUNTS:
            if not any(row.get("markers") == count and row.get("population") == "canonicalGuid" for row in cases):
                errors.append(f"Missing {case_type} canonical case {count}")
    for row in report.get("markerCases", []):
        for representation, result in row.get("representations", {}).items():
            if not result.get("roundTrip"):
                errors.append(f"Roundtrip failed: {row['population']}/{row['markers']}/{representation}")
        if not row.get("migrationRoundTrip") or not row.get("rollbackRoundTrip") or not row.get("r2MatchesDirectEncoding"):
            errors.append(f"Migration proof failed: {row['population']}/{row['markers']}")
    capacity = report.get("capacityProposal", {})
    if capacity.get("recommendedCapacity") != PROPOSED_CAPACITY or capacity.get("status") != "PROPOSED_LOCAL_ESTIMATE_NOT_APPROVED":
        errors.append("Capacity is not explicitly provisional")
    for key in ("canonicalHeadroomPercentOfCurrent", "mixedHeadroomPercentOfCurrent"):
        if capacity.get(key, 0) < 10:
            errors.append(f"Provisional capacity lacks 10 percent planning margin: {key}")
    if capacity.get("legacyHeadroomPercentOfCurrent", 0) >= 10:
        errors.append("Legacy sensitivity no longer demonstrates the UID-mix dependency")
    scope = report.get("scope", {})
    if any(scope.get(key) for key in ("productionCodeChanged", "newDataStoreKeys", "eviction", "legacyTruncation", "xpCap", "realDataStoreAccess")):
        errors.append("Forbidden scope flag set")
    return errors


def median_timing(operation, repeats=7):
    values = []
    for _ in range(repeats):
        started = time.perf_counter()
        operation()
        values.append(time.perf_counter() - started)
    return {"medianSeconds": statistics.median(values), "minSeconds": min(values), "maxSeconds": max(values)}


def peak_memory(operation):
    tracemalloc.start()
    result = operation()
    _, peak = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    return result, peak


def benchmark():
    uids = make_uids(CURRENT_CAPACITY, "canonicalGuid")
    sample = [uids[index] for index in range(0, len(uids), 16)]
    rows = {}
    payloads = {}
    for representation in REPRESENTATIONS:
        payload = marker_payload(uids, representation)
        payloads[representation] = payload
        raw = canonical_json(payload)
        encode = median_timing(lambda: canonical_json(payload))
        decode = median_timing(lambda: json.loads(raw))
        _, encode_peak = peak_memory(lambda: canonical_json(payload))
        _, decode_peak = peak_memory(lambda: json.loads(raw))
        decoded = json.loads(raw)

        def lookups():
            for uid in sample:
                processed_lookup(decoded, uid, representation)

        lookup = median_timing(lookups)
        rows[representation] = {
            "bytes": len(raw),
            "encode": encode,
            "decode": decode,
            "encodePeakBytes": encode_peak,
            "decodePeakBytes": decode_peak,
            "lookupMicrosecondsEach": lookup["medianSeconds"] * 1_000_000 / len(sample),
        }
    migration = median_timing(lambda: migrate_current_to_r2(payloads["current"]))
    _, migration_peak = peak_memory(lambda: migrate_current_to_r2(payloads["current"]))
    return {
        "measurementClass": "SYNTHETIC_PYTHON_NOT_LUAU_NOT_ROBLOX",
        "python": platform.python_version(),
        "platform": platform.platform(),
        "repeats": 7,
        "lookupsPerTiming": len(sample),
        "markers": CURRENT_CAPACITY,
        "population": "canonicalGuid",
        "representations": rows,
        "currentToR2Migration": {**migration, "peakBytes": migration_peak},
    }


def main():
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--write-generated", action="store_true")
    mode.add_argument("--check-generated", action="store_true")
    mode.add_argument("--benchmark", action="store_true")
    parser.add_argument("--place", type=Path, help=argparse.SUPPRESS)
    args = parser.parse_args()
    self_test()
    report = build_report()
    errors = validate_report(report)
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    rendered = json.dumps(report, ensure_ascii=False, sort_keys=True, indent=2) + "\n"
    reproducible = None
    if args.write_generated:
        GENERATED.write_text(rendered)
        reproducible = True
    elif args.check_generated:
        reproducible = GENERATED.is_file() and GENERATED.read_text() == rendered
        if not reproducible:
            print(f"Generated retention measurement differs: {GENERATED}", file=sys.stderr)
            return 1
    if args.benchmark:
        print(json.dumps(benchmark(), sort_keys=True, indent=2))
        return 0
    print(
        "REWARD_RETENTION_OK "
        f"selfTests=OK markerCases={len(report['markerCases'])} combinedCases={len(report['combinedCases'])} "
        f"maxProcessedRewards={CURRENT_CAPACITY} proposed={PROPOSED_CAPACITY} reproducible={reproducible}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
