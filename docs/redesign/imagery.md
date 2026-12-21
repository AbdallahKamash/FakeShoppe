# Product imagery (redesign step 1.13)

Decided on 2026-12-21. Source: **licensed stock photography** (confirmed by Abdallah).

The catalog has **95 products** in 8 categories (`FakeShoppe/FakeData.swift`). Each product needs 1 primary photo; the 12 products featured in heroes and rails get a second (on-model) shot. There are also 8 category covers and 3 collection heroes. The total is about 118 images.

## Licence rules

- **Source:** Unsplash (Unsplash License: free for commercial use, no permission needed, no reselling the photos as-is) or Pexels (Pexels License: same terms). No paid stock unless Abdallah approves the spend.
- **Rejected:** photos with a **visible brand logo or trademark**, and photos of **identifiable people** unless the license page says model-released (Unsplash and Pexels don't guarantee releases, so prefer flat-lays, mannequins and cropped on-model shots without faces).
- Each photo's page URL, photographer, and licence are recorded in `docs/redesign/image-credits.csv` (columns: `item_id, file, photo_id, source_url, photographer, licence, alt_text, downloaded_on`), written by `scripts/fetch_product_photos.py`. The app shows the credits in **Account → About & credits** (step 10.10). Credit isn't required by either license, but it's the honest thing to do in a portfolio.
- **Never** label a stock photo as a real FakeShoppe product shoot.

## Where product photos come from (updated 2026-12-21)

Pexels has paused new API keys, so product photos come from the **Unsplash API**
(free demo tier). Its guidelines require apps to show API photos from Unsplash's
own servers and to report each use, so product photos are **hotlinked**, not
copied: `image-credits.csv` stores each photo's `images.unsplash.com` URL, and
the app adds size parameters (for example `&w=1080&h=1350&fit=crop&fm=webp&q=80`,
or `w=360&h=450` for thumbnails). The table below still gives the sizes to ask
for. Category covers and collection heroes we make ourselves go in the `catalog`
bucket.

## Sizes and processing

| Use | Ratio | Master size | Delivered as |
|---|---|---|---|
| Product primary (cards, gallery) | 4:5 | 1080 × 1350 | WebP/HEIC at q≈80 plus a 360 × 450 thumbnail, in the public Storage bucket `catalog`, under `products/<item_id>/` |
| Product second shot | 4:5 | 1080 × 1350 | same |
| Category cover | 1:1 | 1200 × 1200 | same, `categories/<slug>.webp` |
| Collection hero | 4:5 crop safe for 3:2 | 1290 × 1600 | same, `collections/<slug>.webp` |

Every image is colour-corrected to sit on the off-white `#F4F4F2` card ground (no heavy shadows, neutral backgrounds preferred). Each gets an `alt` description stored with the product row for VoiceOver.

## The list


### Shirts (15)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item1 | Classic White T-Shirt | $19.99 | "classic white t-shirt" flat lay · "classic white t-shirt" product | 1 |
| item2 | Black Oversized Tee | $24.99 | "black oversized tee" flat lay · "black oversized tee" product | 1 |
| item3 | Striped Long Sleeve | $29.50 | "striped long sleeve" flat lay · "striped long sleeve" product | 1 |
| item4 | Denim Shirt | $45.00 | "denim shirt" flat lay · "denim shirt" product | 1 |
| item5 | Linen Button-Up | $39.99 | "linen button-up" flat lay · "linen button-up" product | 1 |
| item41 | Graphic Tee 1 | $21.99 | "graphic tee 1" flat lay · "graphic tee 1" product | 1 |
| item42 | Graphic Tee 2 | $21.99 | "graphic tee 2" flat lay · "graphic tee 2" product | 1 |
| item43 | Graphic Tee 3 | $21.99 | "graphic tee 3" flat lay · "graphic tee 3" product | 1 |
| item76 | V-Neck Shirt | $18.99 | "v-neck shirt" flat lay · "v-neck shirt" product | 1 |
| item77 | Polo Shirt | $28.99 | "polo shirt" flat lay · "polo shirt" product | 1 |
| item78 | Henley Shirt | $26.99 | "henley shirt" flat lay · "henley shirt" product | 1 |
| item79 | Sleeveless Tee | $14.99 | "sleeveless tee" flat lay · "sleeveless tee" product | 1 |
| item80 | Thermal Shirt | $32.99 | "thermal shirt" flat lay · "thermal shirt" product | 1 |
| item98 | Oversized Shirt | $33.99 | "oversized shirt" flat lay · "oversized shirt" product | 1 |
| item100 | Running Tank | $19.99 | "running tank" flat lay · "running tank" product | 1 |

### Pants (13)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item6 | Slim Fit Jeans | $59.99 | "slim fit jeans" flat lay · "slim fit jeans" product | 1 |
| item7 | Cargo Pants | $49.99 | "cargo pants" flat lay · "cargo pants" product | 1 |
| item8 | Black Chinos | $44.99 | "black chinos" flat lay · "black chinos" product | 1 |
| item9 | Wide Leg Trousers | $54.99 | "wide leg trousers" flat lay · "wide leg trousers" product | 1 |
| item10 | Linen Pants | $39.50 | "linen pants" flat lay · "linen pants" product | 1 |
| item44 | Sport Shorts | $25.99 | "sport shorts" flat lay · "sport shorts" product | 1 |
| item45 | Sport Shorts 2 | $25.99 | "sport shorts 2" flat lay · "sport shorts 2" product | 1 |
| item46 | Track Pants | $35.99 | "track pants" flat lay · "track pants" product | 1 |
| item47 | Wind Pants | $33.99 | "wind pants" flat lay · "wind pants" product | 1 |
| item48 | Joggers | $29.99 | "joggers" flat lay · "joggers" product | 1 |
| item49 | Joggers Slim | $31.99 | "joggers slim" flat lay · "joggers slim" product | 1 |
| item50 | Fleece Joggers | $34.99 | "fleece joggers" flat lay · "fleece joggers" product | 1 |
| item99 | Relaxed Pants | $41.99 | "relaxed pants" flat lay · "relaxed pants" product | 1 |

### Hoodies (10)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item11 | Grey Pullover Hoodie | $34.99 | "grey pullover hoodie" flat lay · "grey pullover hoodie" product | 1 |
| item12 | Zip Hoodie Navy | $42.00 | "zip hoodie navy" flat lay · "zip hoodie navy" product | 1 |
| item13 | Beige Oversized Hoodie | $49.99 | "beige oversized hoodie" flat lay · "beige oversized hoodie" product | 1 |
| item14 | Graphic Hoodie | $45.00 | "graphic hoodie" flat lay · "graphic hoodie" product | 1 |
| item15 | Fleece Hoodie | $39.99 | "fleece hoodie" flat lay · "fleece hoodie" product | 1 |
| item51 | Athletic Hoodie | $44.99 | "athletic hoodie" flat lay · "athletic hoodie" product | 1 |
| item52 | Cotton Hoodie | $32.99 | "cotton hoodie" flat lay · "cotton hoodie" product | 1 |
| item53 | Thermal Hoodie | $48.99 | "thermal hoodie" flat lay · "thermal hoodie" product | 1 |
| item54 | Urban Hoodie | $52.99 | "urban hoodie" flat lay · "urban hoodie" product | 1 |
| item55 | Street Hoodie | $46.99 | "street hoodie" flat lay · "street hoodie" product | 1 |

### Shoes (15)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item21 | White Sneakers | $74.99 | "white sneakers" flat lay · "white sneakers" product | 1 |
| item22 | Running Shoes | $89.99 | "running shoes" flat lay · "running shoes" product | 1 |
| item23 | Leather Boots | $119.99 | "leather boots" flat lay · "leather boots" product | 1 |
| item24 | Sandals | $34.99 | "sandals" flat lay · "sandals" product | 1 |
| item25 | Slip-On Canvas | $29.99 | "slip-on canvas" flat lay · "slip-on canvas" product | 1 |
| item56 | High Top Sneakers | $79.99 | "high top sneakers" flat lay · "high top sneakers" product | 1 |
| item57 | Slip-On Sneakers | $45.99 | "slip-on sneakers" flat lay · "slip-on sneakers" product | 1 |
| item58 | Trail Runners | $99.99 | "trail runners" flat lay · "trail runners" product | 1 |
| item59 | Formal Oxfords | $129.99 | "formal oxfords" flat lay · "formal oxfords" product | 1 |
| item60 | Loafers | $89.99 | "loafers" flat lay · "loafers" product | 1 |
| item81 | Chelsea Boots | $139.99 | "chelsea boots" flat lay · "chelsea boots" product | 1 |
| item82 | High Performance Runner | $129.99 | "high performance runner" flat lay · "high performance runner" product | 1 |
| item83 | Flip Flops | $12.99 | "flip flops" flat lay · "flip flops" product | 1 |
| item84 | Formal Derby Shoes | $119.99 | "formal derby shoes" flat lay · "formal derby shoes" product | 1 |
| item85 | Trail Boots | $149.99 | "trail boots" flat lay · "trail boots" product | 1 |

### Bags (11)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item26 | Leather Backpack | $89.99 | "leather backpack" flat lay · "leather backpack" product | 1 |
| item27 | Canvas Tote | $22.50 | "canvas tote" flat lay · "canvas tote" product | 1 |
| item28 | Messenger Bag | $59.99 | "messenger bag" flat lay · "messenger bag" product | 1 |
| item29 | Travel Duffel | $99.00 | "travel duffel" flat lay · "travel duffel" product | 1 |
| item30 | Mini Crossbody | $39.99 | "mini crossbody" flat lay · "mini crossbody" product | 1 |
| item61 | Leather Shoulder Bag | $70.99 | "leather shoulder bag" flat lay · "leather shoulder bag" product | 1 |
| item62 | Tech Backpack | $110.99 | "tech backpack" flat lay · "tech backpack" product | 1 |
| item63 | Gym Bag | $49.99 | "gym bag" flat lay · "gym bag" product | 1 |
| item64 | Mini Tote | $29.99 | "mini tote" flat lay · "mini tote" product | 1 |
| item65 | Passport Pouch | $19.99 | "passport pouch" flat lay · "passport pouch" product | 1 |
| item86 | Large Tote Bag | $49.99 | "large tote bag" flat lay · "large tote bag" product | 1 |

### Watches (10)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item31 | Chronograph Watch | $149.99 | "chronograph watch" flat lay · "chronograph watch" product | 1 |
| item32 | Leather Strap Watch | $89.99 | "leather strap watch" flat lay · "leather strap watch" product | 1 |
| item33 | Digital Sports Watch | $59.99 | "digital sports watch" flat lay · "digital sports watch" product | 1 |
| item34 | Minimalist Watch | $79.99 | "minimalist watch" flat lay · "minimalist watch" product | 1 |
| item35 | Luxury Gold Watch | $249.99 | "luxury gold watch" flat lay · "luxury gold watch" product | 1 |
| item66 | Steel Watch | $139.99 | "steel watch" flat lay · "steel watch" product | 1 |
| item67 | Sport Watch 2 | $64.99 | "sport watch 2" flat lay · "sport watch 2" product | 1 |
| item68 | Classic Watch | $109.99 | "classic watch" flat lay · "classic watch" product | 1 |
| item69 | Silver Mesh Watch | $89.99 | "silver mesh watch" flat lay · "silver mesh watch" product | 1 |
| item70 | Dual Time Watch | $159.99 | "dual time watch" flat lay · "dual time watch" product | 1 |

### Hats (12)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item36 | Baseball Cap | $19.99 | "baseball cap" flat lay · "baseball cap" product | 1 |
| item37 | Bucket Hat | $22.99 | "bucket hat" flat lay · "bucket hat" product | 1 |
| item38 | Beanie | $15.99 | "beanie" flat lay · "beanie" product | 1 |
| item39 | Wide Brim Hat | $34.99 | "wide brim hat" flat lay · "wide brim hat" product | 1 |
| item40 | Corduroy Cap | $24.99 | "corduroy cap" flat lay · "corduroy cap" product | 1 |
| item71 | Summer Cap | $17.99 | "summer cap" flat lay · "summer cap" product | 1 |
| item72 | Winter Beanie | $19.99 | "winter beanie" flat lay · "winter beanie" product | 1 |
| item73 | Fisherman Hat | $23.99 | "fisherman hat" flat lay · "fisherman hat" product | 1 |
| item74 | Sport Cap | $16.99 | "sport cap" flat lay · "sport cap" product | 1 |
| item75 | Retro Hat | $27.99 | "retro hat" flat lay · "retro hat" product | 1 |
| item96 | Beanie 2 | $17.99 | "beanie 2" flat lay · "beanie 2" product | 1 |
| item97 | Cap 2 | $21.99 | "cap 2" flat lay · "cap 2" product | 1 |

### Accessories (9)

| ID | Product | Price | Search terms | Shots |
|---|---|---|---|---|
| item87 | Slim Wallet | $19.99 | "slim wallet" flat lay · "slim wallet" product | 1 |
| item88 | Leather Belt | $29.99 | "leather belt" flat lay · "leather belt" product | 1 |
| item89 | Sunglasses | $59.99 | "sunglasses" flat lay · "sunglasses" product | 1 |
| item90 | Keychain Holder | $12.99 | "keychain holder" flat lay · "keychain holder" product | 1 |
| item91 | Classic Scarf | $22.99 | "classic scarf" flat lay · "classic scarf" product | 1 |
| item92 | Wool Scarf | $29.99 | "wool scarf" flat lay · "wool scarf" product | 1 |
| item93 | Gloves | $24.99 | "gloves" flat lay · "gloves" product | 1 |
| item94 | Leather Gloves | $39.99 | "leather gloves" flat lay · "leather gloves" product | 1 |
| item95 | Neck Warmer | $18.99 | "neck warmer" flat lay · "neck warmer" product | 1 |

### Featured (second shot, on-model, no faces)

These are the products the Shop hero and rails feature first. The final list is fixed in step 7.3, but these 12 are the starting set: the first two of each category with 5+ items, up to 12.

### Category covers and collection heroes

- One cover per category above.
- Three collection heroes for launch: **"Layers for cold mornings"** (hoodies, overshirts, chinos), **"Linen season"** (linen shirt, pants, button-up) and **"Everyday denim"** (jeans, denim shirt).

