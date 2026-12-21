#!/usr/bin/env python3
"""Finds and downloads one free stock photo per product from Pexels.

Follows docs/redesign/imagery.md: Pexels License only, portrait 4:5 at
1080 x 1350, a 360 x 450 thumbnail, both WebP at quality 80; photos whose
description mentions a person are skipped (no model releases), and each photo's
page, photographer and licence go into docs/redesign/image-credits.csv.

Needs a free Pexels API key (https://www.pexels.com/api/) in the environment as
PEXELS_API_KEY, or in Config/pexels.local.key (gitignored). Needs cwebp
(brew install webp).

    python3 -I scripts/fetch_product_photos.py --out <empty folder> [--only item1,item2]

Downloads go to <out>/raw (untouched) and <out>/catalog (processed, laid out as
the Storage bucket: products/<id>/1.webp and 1-thumb.webp). It writes
<out>/review.html, a contact sheet to check every photo by eye before upload:
reject any with a visible logo, then re-run with --only and --skip-photo.
"""

import argparse
import csv
import datetime
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATALOG = ROOT / "FakeShoppe" / "Resources" / "catalog.json"
CREDITS = ROOT / "docs" / "redesign" / "image-credits.csv"
KEY_FILE = ROOT / "Config" / "pexels.local.key"
PEOPLE = re.compile(r"\b(man|men|woman|women|person|people|girl|boy|guy|lady|model|child|kid|face|portrait)\b", re.I)
HINTS = {  # nudges searches toward product shots on a plain ground
    "shirts": "folded shirt", "pants": "trousers", "hoodies": "hoodie", "shoes": "shoes",
    "bags": "bag", "watches": "wristwatch", "hats": "hat", "accessories": "",
}


def api_key():
    key = os.environ.get("PEXELS_API_KEY") or (KEY_FILE.read_text().strip() if KEY_FILE.exists() else "")
    if not key:
        sys.exit("No Pexels API key: set PEXELS_API_KEY or put it in Config/pexels.local.key")
    return key


def search(key, query):
    url = "https://api.pexels.com/v1/search?" + urllib.parse.urlencode(
        {"query": query, "orientation": "portrait", "per_page": 30})
    request = urllib.request.Request(url, headers={"Authorization": key, "User-Agent": "catalog-photo-script"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)["photos"]


def pick(photos, used, skipped):
    for photo in photos:
        if photo["id"] in used or photo["id"] in skipped:
            continue
        if PEOPLE.search(photo.get("alt") or ""):
            continue
        return photo
    return None


def download(url, path):
    request = urllib.request.Request(url, headers={"User-Agent": "catalog-photo-script"})
    with urllib.request.urlopen(request, timeout=60) as response:
        path.write_bytes(response.read())


def webp(source, target, width, height):
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cwebp", "-quiet", "-q", "80", "-resize", str(width), str(height),
                    str(source), "-o", str(target)], check=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, type=pathlib.Path)
    parser.add_argument("--only", default="", help="comma-separated product ids")
    parser.add_argument("--skip-photo", default="", help="comma-separated Pexels photo ids to avoid")
    args = parser.parse_args()

    key = api_key()
    catalog = json.loads(CATALOG.read_text())
    only = {x for x in args.only.split(",") if x}
    skipped = {int(x) for x in args.skip_photo.split(",") if x}
    raw, processed = args.out / "raw", args.out / "catalog"
    raw.mkdir(parents=True, exist_ok=True)

    credits = {}
    if CREDITS.exists():
        with CREDITS.open() as f:
            credits = {row["item_id"]: row for row in csv.DictReader(f)}
    used = {int(row["photo_id"]) for row in credits.values() if row.get("photo_id")}

    for product in catalog["products"]:
        if only and product["id"] not in only:
            continue
        if not only and product["id"] in credits:
            continue
        query = f'{product["name"]} {HINTS.get(product["category"], "")}'.strip()
        photo = pick(search(key, query), used, skipped) or pick(search(key, product["name"]), used, skipped)
        if not photo:
            print(f'{product["id"]}: nothing suitable for "{query}"')
            continue
        used.add(photo["id"])
        master = raw / f'{product["id"]}.jpg'
        # Pexels serves resized crops through these query parameters.
        download(photo["src"]["original"] + "?auto=compress&cs=srgb&fit=crop&w=1080&h=1350", master)
        folder = processed / "products" / product["id"]
        webp(master, folder / "1.webp", 1080, 1350)
        webp(master, folder / "1-thumb.webp", 360, 450)
        credits[product["id"]] = {
            "item_id": product["id"], "file": f'products/{product["id"]}/1.webp',
            "photo_id": photo["id"], "source_url": photo["url"], "photographer": photo["photographer"],
            "licence": "Pexels License", "alt_text": photo.get("alt") or product["name"],
            "downloaded_on": datetime.date.today().isoformat(),
        }
        print(f'{product["id"]}: {photo["url"]}')
        time.sleep(0.5)  # well inside the free plan's 200 requests an hour

    fields = ["item_id", "file", "photo_id", "source_url", "photographer", "licence", "alt_text", "downloaded_on"]
    order = {p["id"]: i for i, p in enumerate(catalog["products"])}
    with CREDITS.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        for row in sorted(credits.values(), key=lambda r: order.get(r["item_id"], 1e9)):
            writer.writerow({k: row.get(k, "") for k in fields})

    names = {p["id"]: p["name"] for p in catalog["products"]}
    cards = "".join(
        f'<figure><img src="catalog/{row["file"]}" loading="lazy"><figcaption>{row["item_id"]} · '
        f'{names.get(row["item_id"], "")}<br><a href="{row["source_url"]}">photo {row["photo_id"]}</a></figcaption></figure>'
        for row in sorted(credits.values(), key=lambda r: order.get(r["item_id"], 1e9)))
    (args.out / "review.html").write_text(
        "<!doctype html><meta charset=utf-8><title>Product photos</title><style>"
        "body{font:13px system-ui;margin:24px;background:#F4F4F2}main{display:grid;"
        "grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:16px}img{width:100%;"
        "aspect-ratio:4/5;object-fit:cover;border-radius:8px}figure{margin:0}</style>"
        f"<h1>Product photos ({len(credits)})</h1><p>Reject any with a visible logo or a face.</p><main>{cards}</main>")
    print(f"Done: {len(credits)} photos. Review {args.out / 'review.html'}")


if __name__ == "__main__":
    main()
