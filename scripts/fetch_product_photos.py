#!/usr/bin/env python3
"""Finds one free stock photo per product, from Unsplash (default) or Pexels.

Unsplash (--provider unsplash): needs a free access key from an app registered
at https://unsplash.com/developers, in UNSPLASH_ACCESS_KEY or
Config/unsplash.local.key (gitignored). The Unsplash API guidelines say photos
must be shown from Unsplash's own servers (hotlinked) and each use reported, so
nothing is downloaded: the credits file records the image URL, which the app
loads with size parameters (w, h, fit=crop, fm=webp), and the script calls each
photo's download endpoint as required. The free "demo" tier allows 50 requests
an hour; the script waits when it runs out and skips products already done, so
it can be stopped and started again.

Pexels (--provider pexels, new keys paused since 2026-12) works as below.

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
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATALOG = ROOT / "FakeShoppe" / "Resources" / "catalog.json"
CREDITS = ROOT / "docs" / "redesign" / "image-credits.csv"
KEY_FILE = ROOT / "Config" / "pexels.local.key"
UNSPLASH_KEY_FILE = ROOT / "Config" / "unsplash.local.key"
PEOPLE = re.compile(r"\b(man|men|woman|women|person|people|girl|boy|guy|lady|model|child|kid|face|portrait|elderly)\b", re.I)
# Brands named in a photo's description: the catalog's products are unbranded,
# so these are dropped on sight (docs/redesign/image-rejects.csv lists the rest).
BRANDS = re.compile(
    r"\b(nike|adidas|puma|reebok|new balance|converse|vans|jordan|supreme|gucci|dior|chanel|prada|"
    r"louis vuitton|rolex|omega|casio|g-?shock|timex|seiko|fossil|apple|samsung|levi'?s|"
    r"yankees|nba|nfl|mlb|north face|patagonia|carhartt|champion|fila|asics|skechers|ray-?ban)\b", re.I)
HINTS = {  # nudges searches toward product shots on a plain ground
    "shirts": "folded shirt", "pants": "trousers", "hoodies": "hoodie", "shoes": "shoes",
    "bags": "bag", "watches": "wristwatch", "hats": "hat", "accessories": "",
}


# What a photo's description must mention to be this kind of product at all. Search
# results drift to street lights and waterfalls once the good matches run out.
SUBJECT = {
    "shirts": r"shirt|tee|blouse|polo|top|henley|flannel|sweater|jersey",
    "pants": r"pants|trousers|jeans|denim|shorts|joggers|chinos|leggings|sweatpants|slacks",
    "hoodies": r"hoodie|hooded|sweatshirt|sweater|pullover|fleece|jumper",
    "shoes": r"shoes?|sneakers?|boots?|loafers?|sandals?|trainers?|heels?|slippers?|footwear|espadrilles?|clogs?",
    "bags": r"bag|bags|backpack|tote|duffel|duffle|purse|handbag|satchel|briefcase|pouch|rucksack|luggage",
    "watches": r"watch|watches|wristwatch|chronograph|timepiece",
    "hats": r"hat|hats|cap|caps|beanie|fedora|beret|visor|snapback",
    "accessories": r"sunglasses|glasses|belt|scarf|gloves?|wallet|socks?|tie|necklace|bracelet|ring|umbrella|earrings?|jewel\w*|keychain|bandana",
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


def pick(photos, used, skipped, category="", allow_brands=False):
    subject = re.compile(rf"\b({SUBJECT[category]})\b", re.I) if category in SUBJECT else None
    for photo in photos:
        if str(photo["id"]) in used or str(photo["id"]) in skipped:
            continue
        alt = photo.get("alt") or ""
        if PEOPLE.search(alt) or (BRANDS.search(alt) and not allow_brands):
            continue
        if subject and not subject.search(alt):
            continue
        return photo
    return None


def unsplash_key():
    key = os.environ.get("UNSPLASH_ACCESS_KEY") or (
        UNSPLASH_KEY_FILE.read_text().strip() if UNSPLASH_KEY_FILE.exists() else "")
    if not key:
        sys.exit("No Unsplash access key: set UNSPLASH_ACCESS_KEY or put it in Config/unsplash.local.key")
    return key


def unsplash_get(key, url):
    """GETs an Unsplash API URL, waiting out the hourly limit when it's used up."""
    while True:
        request = urllib.request.Request(url, headers={
            "Authorization": f"Client-ID {key}", "Accept-Version": "v1", "User-Agent": "catalog-photo-script"})
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                body = json.load(response)
                if response.headers.get("X-Ratelimit-Remaining") == "0":
                    print("Hourly limit reached; waiting an hour.", flush=True)
                    time.sleep(3605)
                return body
        except urllib.error.HTTPError as error:
            if error.code in (403, 429):
                print("Rate limited; waiting an hour.", flush=True)
                time.sleep(3605)
                continue
            raise


def unsplash_search(key, query):
    url = "https://api.unsplash.com/search/photos?" + urllib.parse.urlencode(
        {"query": query, "orientation": "portrait", "per_page": 30, "content_filter": "high"})
    return [{"id": p["id"], "alt": p.get("alt_description") or p.get("description") or "",
             "url": p["links"]["html"], "photographer": p["user"]["name"],
             "image": p["urls"]["raw"], "download_location": p["links"]["download_location"]}
            for p in unsplash_get(key, url)["results"]]


def download(url, path):
    request = urllib.request.Request(url, headers={"User-Agent": "catalog-photo-script"})
    with urllib.request.urlopen(request, timeout=60) as response:
        path.write_bytes(response.read())


def webp(source, target, width, height):
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cwebp", "-quiet", "-q", "80", "-resize", str(width), str(height),
                    str(source), "-o", str(target)], check=True)


def image_src(row):
    """The contact sheet's image: hotlinked for Unsplash, the local WebP for Pexels."""
    if row["file"].startswith("https://"):
        return row["file"] + "&w=360&h=450&fit=crop&fm=webp&q=80"
    return "catalog/" + row["file"]


def write_outputs(out, catalog, credits):
    """Writes the credits file and the contact sheet (after every photo, so a stopped run keeps its work)."""
    fields = ["item_id", "file", "photo_id", "source_url", "photographer", "licence", "alt_text", "downloaded_on"]
    order = {p["id"]: i for i, p in enumerate(catalog["products"])}
    with CREDITS.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        for row in sorted(credits.values(), key=lambda r: order.get(r["item_id"], 1e9)):
            writer.writerow({k: row.get(k, "") for k in fields})

    names = {p["id"]: p["name"] for p in catalog["products"]}
    cards = "".join(
        f'<figure><img src="{image_src(row)}" loading="lazy"><figcaption>{row["item_id"]} · '
        f'{names.get(row["item_id"], "")}<br><a href="{row["source_url"]}">photo {row["photo_id"]}</a></figcaption></figure>'
        for row in sorted(credits.values(), key=lambda r: order.get(r["item_id"], 1e9)))
    (out / "review.html").write_text(
        "<!doctype html><meta charset=utf-8><title>Product photos</title><style>"
        "body{font:13px system-ui;margin:24px;background:#F4F4F2}main{display:grid;"
        "grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:16px}img{width:100%;"
        "aspect-ratio:4/5;object-fit:cover;border-radius:8px}figure{margin:0}</style>"
        f"<h1>Product photos ({len(credits)})</h1><p>Reject any with a visible logo or a face.</p><main>{cards}</main>")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, type=pathlib.Path)
    parser.add_argument("--provider", choices=["unsplash", "pexels"], default="unsplash")
    parser.add_argument("--only", default="", help="comma-separated product ids")
    parser.add_argument("--skip-photo", default="", help="comma-separated photo ids to avoid, for example rejected ones")
    parser.add_argument("--plain", action="store_true",
                        help="search for plain product shots on a white ground, then flat lays")
    parser.add_argument("--allow-brands", action="store_true", help="keep photos whose description names a brand")
    args = parser.parse_args()

    unsplash = args.provider == "unsplash"
    key = unsplash_key() if unsplash else api_key()
    catalog = json.loads(CATALOG.read_text())
    only = {x for x in args.only.split(",") if x}
    skipped = {x for x in args.skip_photo.split(",") if x}
    raw, processed = args.out / "raw", args.out / "catalog"
    raw.mkdir(parents=True, exist_ok=True)

    credits = {}
    if CREDITS.exists():
        with CREDITS.open() as f:
            credits = {row["item_id"]: row for row in csv.DictReader(f)}
    used = {row["photo_id"] for row in credits.values() if row.get("photo_id")}

    for product in catalog["products"]:
        if only and product["id"] not in only:
            continue
        if not only and product["id"] in credits:
            continue
        query = f'{product["name"]} {HINTS.get(product["category"], "")}'.strip()
        find = (lambda q: unsplash_search(key, q)) if unsplash else (lambda q: search(key, q))
        if args.plain:
            # Plain product shots carry fewer logos and fewer people than lifestyle photos.
            kind = HINTS.get(product["category"]) or product["category"]
            queries = [f'plain {product["name"]} white background', f'{product["name"]} flat lay',
                       f'plain {kind} product photo white background']
        else:
            queries = [query, product["name"]]
        photo = None
        for q in queries:
            photo = pick(find(q), used, skipped, product["category"], args.allow_brands)
            if photo:
                break
        if not photo:
            print(f'{product["id"]}: nothing suitable for "{query}"')
            continue
        used.add(str(photo["id"]))
        if unsplash:
            unsplash_get(key, photo["download_location"])  # required by the API guidelines
            credits[product["id"]] = {
                "item_id": product["id"], "file": photo["image"],
                "photo_id": photo["id"], "source_url": photo["url"], "photographer": photo["photographer"],
                "licence": "Unsplash License", "alt_text": photo["alt"] or product["name"],
                "downloaded_on": datetime.date.today().isoformat(),
            }
            print(f'{product["id"]}: {photo["url"]}', flush=True)
            write_outputs(args.out, catalog, credits)
            continue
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

    write_outputs(args.out, catalog, credits)
    print(f"Done: {len(credits)} photos. Review {args.out / 'review.html'}")


if __name__ == "__main__":
    main()
