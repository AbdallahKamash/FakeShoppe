#!/usr/bin/env python3
"""Copies the photo picks in docs/redesign/image-credits.csv into catalog.json.

Each product with a row in the credits gets `imageUrl` (the Unsplash address,
hotlinked as Unsplash requires, with size parameters) and `imageAlt`. Products
without a row, and those listed in docs/redesign/image-rejects.csv (a logo, a
person, the wrong subject), keep the category symbol until a new photo is picked. Run it again whenever the credits
change, then run scripts/generate_seed.py.

    python3 scripts/apply_product_photos.py [--skip item48,item51]
"""
import argparse
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CREDITS = ROOT / "docs" / "redesign" / "image-credits.csv"
REJECTS = ROOT / "docs" / "redesign" / "image-rejects.csv"
CATALOG = ROOT / "FakeShoppe" / "Resources" / "catalog.json"
# 4:5, wide enough for the product page on a 3x screen without being heavy.
SIZE = "&w=800&h=1000&fit=crop&fm=webp&q=80"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--skip", default="", help="comma-separated product ids to leave without a photo")
    skipped = {s for s in parser.parse_args().skip.split(",") if s}

    if REJECTS.exists():
        with REJECTS.open(newline="") as file:
            skipped |= {row["item_id"] for row in csv.DictReader(file)}
    with CREDITS.open(newline="") as file:
        credits = {row["item_id"]: row for row in csv.DictReader(file) if row["item_id"] not in skipped}

    catalog = json.loads(CATALOG.read_text())
    count = 0
    for product in catalog["products"]:
        product.pop("imageUrl", None)
        product.pop("imageAlt", None)
        product.pop("imageCredit", None)
        row = credits.get(product["id"])
        if row and row["file"].startswith("https://images.unsplash.com/"):
            product["imageUrl"] = row["file"] + SIZE
            product["imageAlt"] = row["alt_text"]
            # Shown in Settings → Photo credits, linking back as Unsplash asks.
            product["imageCredit"] = {"photographer": row["photographer"], "sourceUrl": row["source_url"]}
            count += 1
    CATALOG.write_text(json.dumps(catalog, indent=1, ensure_ascii=False) + "\n")
    print(f"{count} of {len(catalog['products'])} products have a photo")


if __name__ == "__main__":
    main()
