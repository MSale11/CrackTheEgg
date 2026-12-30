import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OFFER_IDS = (
    "CombatBundle",
    "CoinBoost",
    "DamageBoost",
    "TeamSlotI",
    "TeamSlotII",
    "AutoTurretMastery",
    "ServerLuckBoost",
    "RarityLuckBoost",
)
OFFER_COUNT = len(OFFER_IDS)
REQUIRED_CHECKLIST = {
    "1b": "live_group_test",
    "2": "store_products_and_prices",
    "3": "audio_assets_and_mix",
    "4": "asset_rights",
    "5": "studio_and_device_qa",
    "6": "store_presence_upload",
    "7": "promo_live_ops_decision",
    "7b": "legacy_index_scope_decision",
}


def read_offer_store_ids(text):
    store_ids = {}
    for offer_id in OFFER_IDS:
        offer = re.search(
            rf"^\s*{re.escape(offer_id)}\s*=\s*\{{(.*?)^\s*\}}",
            text,
            re.DOTALL | re.MULTILINE,
        )
        if offer is None:
            continue
        store_id = re.search(r"\bStoreId\s*=\s*(\d+)", offer.group(1))
        if store_id is not None:
            store_ids[offer_id] = int(store_id.group(1))
    return store_ids


def read_checklist(text):
    pattern = re.compile(r"- \[(?P<state>[ xX])\]\s+\*\*(?P<item>1b|7b|[2-8])\.")
    return {match.group("item"): match.group("state").lower() == "x" for match in pattern.finditer(text)}


def evaluate(root, place=None):
    root = Path(root)
    blockers = []
    config_path = root / "src/shared/MonetizationConfig.lua"
    checklist_path = root / "docs/owner_checklist_v1.md"

    if config_path.is_file():
        offer_store_ids = read_offer_store_ids(config_path.read_text())
        store_ids = list(offer_store_ids.values())
        if set(offer_store_ids) != set(OFFER_IDS) or len(store_ids) != OFFER_COUNT:
            blockers.append("store_id_count")
        if any(store_id <= 0 for store_id in store_ids):
            blockers.append("store_ids_unconfigured")
        positive_ids = [store_id for store_id in store_ids if store_id > 0]
        if len(set(positive_ids)) != len(positive_ids):
            blockers.append("store_ids_not_unique")
    else:
        blockers.append("monetization_config_missing")

    checklist = read_checklist(checklist_path.read_text()) if checklist_path.is_file() else {}
    for item, code in REQUIRED_CHECKLIST.items():
        if not checklist.get(item, False):
            blockers.append(code)

    if place is None:
        blockers.append("place_artifact_missing")
    else:
        place = Path(place)
        if not place.is_file() or place.stat().st_size == 0:
            blockers.append("place_artifact_invalid")

    return blockers


def main():
    parser = argparse.ArgumentParser(description="Block release until external owner evidence and a final place build exist.")
    parser.add_argument("--place", type=Path)
    args = parser.parse_args()
    blockers = evaluate(ROOT, args.place)
    for code in blockers:
        print(f"RELEASE_GATE_BLOCKED code={code}")
    if blockers:
        print(f"RELEASE_GATE_SUMMARY ready=false blocked={len(blockers)}")
        return 1
    print(f"RELEASE_GATE_OK store_ids={OFFER_COUNT} owner_checks={len(REQUIRED_CHECKLIST)} place={args.place}")
    print("RELEASE_GATE_SUMMARY ready=true blocked=0")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
