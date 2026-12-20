//
//  FakeData.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import Foundation

struct Item: Codable, Identifiable, Hashable {
    /// Stable identifier ("item1", "item2", ...). Decoded like the other fields,
    /// so an item keeps its identity across decodes and SwiftUI updates.
    let id: String
    let name: String
    let price: Double
    let imageUrl: URL?
    let category: String
}

/// All demo items, in display order. Numbering has gaps (there is no item16-item20).
let fakeItems: [Item] = [
    // Shirts
    Item(id: "item1", name: "Classic White T-Shirt", price: 19.99, imageUrl: URL(string: "https://example.com/images/white_tshirt.jpg"), category: "Shirts"),
    Item(id: "item2", name: "Black Oversized Tee", price: 24.99, imageUrl: URL(string: "https://example.com/images/oversized_black.jpg"), category: "Shirts"),
    Item(id: "item3", name: "Striped Long Sleeve", price: 29.50, imageUrl: URL(string: "https://example.com/images/striped_ls.jpg"), category: "Shirts"),
    Item(id: "item4", name: "Denim Shirt", price: 45.00, imageUrl: URL(string: "https://example.com/images/denim_shirt.jpg"), category: "Shirts"),
    Item(id: "item5", name: "Linen Button-Up", price: 39.99, imageUrl: URL(string: "https://example.com/images/linen_buttonup.jpg"), category: "Shirts"),

    // Pants
    Item(id: "item6", name: "Slim Fit Jeans", price: 59.99, imageUrl: URL(string: "https://example.com/images/jeans_slim.jpg"), category: "Pants"),
    Item(id: "item7", name: "Cargo Pants", price: 49.99, imageUrl: URL(string: "https://example.com/images/cargo_pants.jpg"), category: "Pants"),
    Item(id: "item8", name: "Black Chinos", price: 44.99, imageUrl: URL(string: "https://example.com/images/black_chinos.jpg"), category: "Pants"),
    Item(id: "item9", name: "Wide Leg Trousers", price: 54.99, imageUrl: URL(string: "https://example.com/images/wide_trousers.jpg"), category: "Pants"),
    Item(id: "item10", name: "Linen Pants", price: 39.50, imageUrl: URL(string: "https://example.com/images/linen_pants.jpg"), category: "Pants"),

    // Hoodies
    Item(id: "item11", name: "Grey Pullover Hoodie", price: 34.99, imageUrl: URL(string: "https://example.com/images/grey_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item12", name: "Zip Hoodie Navy", price: 42.00, imageUrl: URL(string: "https://example.com/images/navy_ziphoodie.jpg"), category: "Hoodies"),
    Item(id: "item13", name: "Beige Oversized Hoodie", price: 49.99, imageUrl: URL(string: "https://example.com/images/beige_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item14", name: "Graphic Hoodie", price: 45.00, imageUrl: URL(string: "https://example.com/images/graphic_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item15", name: "Fleece Hoodie", price: 39.99, imageUrl: URL(string: "https://example.com/images/fleece_hoodie.jpg"), category: "Hoodies"),

    // Shoes
    Item(id: "item21", name: "White Sneakers", price: 74.99, imageUrl: URL(string: "https://example.com/images/white_sneakers.jpg"), category: "Shoes"),
    Item(id: "item22", name: "Running Shoes", price: 89.99, imageUrl: URL(string: "https://example.com/images/running_shoes.jpg"), category: "Shoes"),
    Item(id: "item23", name: "Leather Boots", price: 119.99, imageUrl: URL(string: "https://example.com/images/leather_boots.jpg"), category: "Shoes"),
    Item(id: "item24", name: "Sandals", price: 34.99, imageUrl: URL(string: "https://example.com/images/sandals.jpg"), category: "Shoes"),
    Item(id: "item25", name: "Slip-On Canvas", price: 29.99, imageUrl: URL(string: "https://example.com/images/slipon_canvas.jpg"), category: "Shoes"),

    // Accessories — Bags
    Item(id: "item26", name: "Leather Backpack", price: 89.99, imageUrl: URL(string: "https://example.com/images/leather_backpack.jpg"), category: "Bags"),
    Item(id: "item27", name: "Canvas Tote", price: 22.50, imageUrl: URL(string: "https://example.com/images/canvas_tote.jpg"), category: "Bags"),
    Item(id: "item28", name: "Messenger Bag", price: 59.99, imageUrl: URL(string: "https://example.com/images/messenger_bag.jpg"), category: "Bags"),
    Item(id: "item29", name: "Travel Duffel", price: 99.00, imageUrl: URL(string: "https://example.com/images/duffel_bag.jpg"), category: "Bags"),
    Item(id: "item30", name: "Mini Crossbody", price: 39.99, imageUrl: URL(string: "https://example.com/images/crossbody.jpg"), category: "Bags"),

    // Accessories — Watches
    Item(id: "item31", name: "Chronograph Watch", price: 149.99, imageUrl: URL(string: "https://example.com/images/chrono_watch.jpg"), category: "Watches"),
    Item(id: "item32", name: "Leather Strap Watch", price: 89.99, imageUrl: URL(string: "https://example.com/images/leather_watch.jpg"), category: "Watches"),
    Item(id: "item33", name: "Digital Sports Watch", price: 59.99, imageUrl: URL(string: "https://example.com/images/sports_watch.jpg"), category: "Watches"),
    Item(id: "item34", name: "Minimalist Watch", price: 79.99, imageUrl: URL(string: "https://example.com/images/minimal_watch.jpg"), category: "Watches"),
    Item(id: "item35", name: "Luxury Gold Watch", price: 249.99, imageUrl: URL(string: "https://example.com/images/gold_watch.jpg"), category: "Watches"),

    // Hats
    Item(id: "item36", name: "Baseball Cap", price: 19.99, imageUrl: URL(string: "https://example.com/images/baseball_cap.jpg"), category: "Hats"),
    Item(id: "item37", name: "Bucket Hat", price: 22.99, imageUrl: URL(string: "https://example.com/images/bucket_hat.jpg"), category: "Hats"),
    Item(id: "item38", name: "Beanie", price: 15.99, imageUrl: URL(string: "https://example.com/images/beanie.jpg"), category: "Hats"),
    Item(id: "item39", name: "Wide Brim Hat", price: 34.99, imageUrl: URL(string: "https://example.com/images/wide_hat.jpg"), category: "Hats"),
    Item(id: "item40", name: "Corduroy Cap", price: 24.99, imageUrl: URL(string: "https://example.com/images/corduroy_cap.jpg"), category: "Hats"),

    // Filling items 41–100
    Item(id: "item41", name: "Graphic Tee 1", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic1.jpg"), category: "Shirts"),
    Item(id: "item42", name: "Graphic Tee 2", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic2.jpg"), category: "Shirts"),
    Item(id: "item43", name: "Graphic Tee 3", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic3.jpg"), category: "Shirts"),
    Item(id: "item44", name: "Sport Shorts", price: 25.99, imageUrl: URL(string: "https://example.com/images/shorts1.jpg"), category: "Pants"),
    Item(id: "item45", name: "Sport Shorts 2", price: 25.99, imageUrl: URL(string: "https://example.com/images/shorts2.jpg"), category: "Pants"),
    Item(id: "item46", name: "Track Pants", price: 35.99, imageUrl: URL(string: "https://example.com/images/trackpants.jpg"), category: "Pants"),
    Item(id: "item47", name: "Wind Pants", price: 33.99, imageUrl: URL(string: "https://example.com/images/windpants.jpg"), category: "Pants"),
    Item(id: "item48", name: "Joggers", price: 29.99, imageUrl: URL(string: "https://example.com/images/joggers.jpg"), category: "Pants"),
    Item(id: "item49", name: "Joggers Slim", price: 31.99, imageUrl: URL(string: "https://example.com/images/joggers_slim.jpg"), category: "Pants"),
    Item(id: "item50", name: "Fleece Joggers", price: 34.99, imageUrl: URL(string: "https://example.com/images/fleece_joggers.jpg"), category: "Pants"),

    Item(id: "item51", name: "Athletic Hoodie", price: 44.99, imageUrl: URL(string: "https://example.com/images/athletic_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item52", name: "Cotton Hoodie", price: 32.99, imageUrl: URL(string: "https://example.com/images/cotton_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item53", name: "Thermal Hoodie", price: 48.99, imageUrl: URL(string: "https://example.com/images/thermal_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item54", name: "Urban Hoodie", price: 52.99, imageUrl: URL(string: "https://example.com/images/urban_hoodie.jpg"), category: "Hoodies"),
    Item(id: "item55", name: "Street Hoodie", price: 46.99, imageUrl: URL(string: "https://example.com/images/street_hoodie.jpg"), category: "Hoodies"),

    Item(id: "item56", name: "High Top Sneakers", price: 79.99, imageUrl: URL(string: "https://example.com/images/hightop.jpg"), category: "Shoes"),
    Item(id: "item57", name: "Slip-On Sneakers", price: 45.99, imageUrl: URL(string: "https://example.com/images/slipons.jpg"), category: "Shoes"),
    Item(id: "item58", name: "Trail Runners", price: 99.99, imageUrl: URL(string: "https://example.com/images/trailrunners.jpg"), category: "Shoes"),
    Item(id: "item59", name: "Formal Oxfords", price: 129.99, imageUrl: URL(string: "https://example.com/images/oxfords.jpg"), category: "Shoes"),
    Item(id: "item60", name: "Loafers", price: 89.99, imageUrl: URL(string: "https://example.com/images/loafers.jpg"), category: "Shoes"),

    Item(id: "item61", name: "Leather Shoulder Bag", price: 70.99, imageUrl: URL(string: "https://example.com/images/shoulderbag.jpg"), category: "Bags"),
    Item(id: "item62", name: "Tech Backpack", price: 110.99, imageUrl: URL(string: "https://example.com/images/tech_backpack.jpg"), category: "Bags"),
    Item(id: "item63", name: "Gym Bag", price: 49.99, imageUrl: URL(string: "https://example.com/images/gymbag.jpg"), category: "Bags"),
    Item(id: "item64", name: "Mini Tote", price: 29.99, imageUrl: URL(string: "https://example.com/images/minitote.jpg"), category: "Bags"),
    Item(id: "item65", name: "Passport Pouch", price: 19.99, imageUrl: URL(string: "https://example.com/images/pouch.jpg"), category: "Bags"),

    Item(id: "item66", name: "Steel Watch", price: 139.99, imageUrl: URL(string: "https://example.com/images/steel_watch.jpg"), category: "Watches"),
    Item(id: "item67", name: "Sport Watch 2", price: 64.99, imageUrl: URL(string: "https://example.com/images/sport_watch2.jpg"), category: "Watches"),
    Item(id: "item68", name: "Classic Watch", price: 109.99, imageUrl: URL(string: "https://example.com/images/classic_watch.jpg"), category: "Watches"),
    Item(id: "item69", name: "Silver Mesh Watch", price: 89.99, imageUrl: URL(string: "https://example.com/images/mesh_watch.jpg"), category: "Watches"),
    Item(id: "item70", name: "Dual Time Watch", price: 159.99, imageUrl: URL(string: "https://example.com/images/dual_watch.jpg"), category: "Watches"),

    Item(id: "item71", name: "Summer Cap", price: 17.99, imageUrl: URL(string: "https://example.com/images/summer_cap.jpg"), category: "Hats"),
    Item(id: "item72", name: "Winter Beanie", price: 19.99, imageUrl: URL(string: "https://example.com/images/winter_beanie.jpg"), category: "Hats"),
    Item(id: "item73", name: "Fisherman Hat", price: 23.99, imageUrl: URL(string: "https://example.com/images/fisherman_hat.jpg"), category: "Hats"),
    Item(id: "item74", name: "Sport Cap", price: 16.99, imageUrl: URL(string: "https://example.com/images/sportcap.jpg"), category: "Hats"),
    Item(id: "item75", name: "Retro Hat", price: 27.99, imageUrl: URL(string: "https://example.com/images/retro_hat.jpg"), category: "Hats"),

    // Additional clothes
    Item(id: "item76", name: "V-Neck Shirt", price: 18.99, imageUrl: URL(string: "https://example.com/images/vneck.jpg"), category: "Shirts"),
    Item(id: "item77", name: "Polo Shirt", price: 28.99, imageUrl: URL(string: "https://example.com/images/polo.jpg"), category: "Shirts"),
    Item(id: "item78", name: "Henley Shirt", price: 26.99, imageUrl: URL(string: "https://example.com/images/henley.jpg"), category: "Shirts"),
    Item(id: "item79", name: "Sleeveless Tee", price: 14.99, imageUrl: URL(string: "https://example.com/images/sleeveless.jpg"), category: "Shirts"),
    Item(id: "item80", name: "Thermal Shirt", price: 32.99, imageUrl: URL(string: "https://example.com/images/thermal.jpg"), category: "Shirts"),

    // More Shoes
    Item(id: "item81", name: "Chelsea Boots", price: 139.99, imageUrl: URL(string: "https://example.com/images/chelsea.jpg"), category: "Shoes"),
    Item(id: "item82", name: "High Performance Runner", price: 129.99, imageUrl: URL(string: "https://example.com/images/hprunner.jpg"), category: "Shoes"),
    Item(id: "item83", name: "Flip Flops", price: 12.99, imageUrl: URL(string: "https://example.com/images/flipflops.jpg"), category: "Shoes"),
    Item(id: "item84", name: "Formal Derby Shoes", price: 119.99, imageUrl: URL(string: "https://example.com/images/derby.jpg"), category: "Shoes"),
    Item(id: "item85", name: "Trail Boots", price: 149.99, imageUrl: URL(string: "https://example.com/images/trail_boots.jpg"), category: "Shoes"),

    // More Accessories
    Item(id: "item86", name: "Large Tote Bag", price: 49.99, imageUrl: URL(string: "https://example.com/images/large_tote.jpg"), category: "Bags"),
    Item(id: "item87", name: "Slim Wallet", price: 19.99, imageUrl: URL(string: "https://example.com/images/wallet.jpg"), category: "Accessories"),
    Item(id: "item88", name: "Leather Belt", price: 29.99, imageUrl: URL(string: "https://example.com/images/belt.jpg"), category: "Accessories"),
    Item(id: "item89", name: "Sunglasses", price: 59.99, imageUrl: URL(string: "https://example.com/images/sunglasses.jpg"), category: "Accessories"),
    Item(id: "item90", name: "Keychain Holder", price: 12.99, imageUrl: URL(string: "https://example.com/images/keychain.jpg"), category: "Accessories"),

    // Final batch
    Item(id: "item91", name: "Classic Scarf", price: 22.99, imageUrl: URL(string: "https://example.com/images/scarf.jpg"), category: "Accessories"),
    Item(id: "item92", name: "Wool Scarf", price: 29.99, imageUrl: URL(string: "https://example.com/images/wool_scarf.jpg"), category: "Accessories"),
    Item(id: "item93", name: "Gloves", price: 24.99, imageUrl: URL(string: "https://example.com/images/gloves.jpg"), category: "Accessories"),
    Item(id: "item94", name: "Leather Gloves", price: 39.99, imageUrl: URL(string: "https://example.com/images/leather_gloves.jpg"), category: "Accessories"),
    Item(id: "item95", name: "Neck Warmer", price: 18.99, imageUrl: URL(string: "https://example.com/images/neckwarmer.jpg"), category: "Accessories"),

    Item(id: "item96", name: "Beanie 2", price: 17.99, imageUrl: URL(string: "https://example.com/images/beanie2.jpg"), category: "Hats"),
    Item(id: "item97", name: "Cap 2", price: 21.99, imageUrl: URL(string: "https://example.com/images/cap2.jpg"), category: "Hats"),
    Item(id: "item98", name: "Oversized Shirt", price: 33.99, imageUrl: URL(string: "https://example.com/images/oversized_shirt.jpg"), category: "Shirts"),
    Item(id: "item99", name: "Relaxed Pants", price: 41.99, imageUrl: URL(string: "https://example.com/images/relaxed_pants.jpg"), category: "Pants"),
    Item(id: "item100", name: "Running Tank", price: 19.99, imageUrl: URL(string: "https://example.com/images/running_tank.jpg"), category: "Shirts")
]

/// Lookup by id, e.g. `fakeItemsByID["item12"]`.
let fakeItemsByID: [String: Item] = Dictionary(uniqueKeysWithValues: fakeItems.map { ($0.id, $0) })
