//
//  FakeData.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import Foundation

struct Item: Codable, Identifiable {
    let id: UUID = UUID()
    let name: String
    let price: Double
    let imageUrl: URL?
    let category: String

    enum CodingKeys: String, CodingKey {
        case name, price, imageUrl, category
    }
}

let fakeItems: [String: Item] = [
    // Shirts
    "item1": Item(name: "Classic White T-Shirt", price: 19.99, imageUrl: URL(string: "https://example.com/images/white_tshirt.jpg"), category: "Shirts"),
    "item2": Item(name: "Black Oversized Tee", price: 24.99, imageUrl: URL(string: "https://example.com/images/oversized_black.jpg"), category: "Shirts"),
    "item3": Item(name: "Striped Long Sleeve", price: 29.50, imageUrl: URL(string: "https://example.com/images/striped_ls.jpg"), category: "Shirts"),
    "item4": Item(name: "Denim Shirt", price: 45.00, imageUrl: URL(string: "https://example.com/images/denim_shirt.jpg"), category: "Shirts"),
    "item5": Item(name: "Linen Button-Up", price: 39.99, imageUrl: URL(string: "https://example.com/images/linen_buttonup.jpg"), category: "Shirts"),

    // Pants
    "item6": Item(name: "Slim Fit Jeans", price: 59.99, imageUrl: URL(string: "https://example.com/images/jeans_slim.jpg"), category: "Pants"),
    "item7": Item(name: "Cargo Pants", price: 49.99, imageUrl: URL(string: "https://example.com/images/cargo_pants.jpg"), category: "Pants"),
    "item8": Item(name: "Black Chinos", price: 44.99, imageUrl: URL(string: "https://example.com/images/black_chinos.jpg"), category: "Pants"),
    "item9": Item(name: "Wide Leg Trousers", price: 54.99, imageUrl: URL(string: "https://example.com/images/wide_trousers.jpg"), category: "Pants"),
    "item10": Item(name: "Linen Pants", price: 39.50, imageUrl: URL(string: "https://example.com/images/linen_pants.jpg"), category: "Pants"),

    // Hoodies
    "item11": Item(name: "Grey Pullover Hoodie", price: 34.99, imageUrl: URL(string: "https://example.com/images/grey_hoodie.jpg"), category: "Hoodies"),
    "item12": Item(name: "Zip Hoodie Navy", price: 42.00, imageUrl: URL(string: "https://example.com/images/navy_ziphoodie.jpg"), category: "Hoodies"),
    "item13": Item(name: "Beige Oversized Hoodie", price: 49.99, imageUrl: URL(string: "https://example.com/images/beige_hoodie.jpg"), category: "Hoodies"),
    "item14": Item(name: "Graphic Hoodie", price: 45.00, imageUrl: URL(string: "https://example.com/images/graphic_hoodie.jpg"), category: "Hoodies"),
    "item15": Item(name: "Fleece Hoodie", price: 39.99, imageUrl: URL(string: "https://example.com/images/fleece_hoodie.jpg"), category: "Hoodies"),

    // Shoes
    "item21": Item(name: "White Sneakers", price: 74.99, imageUrl: URL(string: "https://example.com/images/white_sneakers.jpg"), category: "Shoes"),
    "item22": Item(name: "Running Shoes", price: 89.99, imageUrl: URL(string: "https://example.com/images/running_shoes.jpg"), category: "Shoes"),
    "item23": Item(name: "Leather Boots", price: 119.99, imageUrl: URL(string: "https://example.com/images/leather_boots.jpg"), category: "Shoes"),
    "item24": Item(name: "Sandals", price: 34.99, imageUrl: URL(string: "https://example.com/images/sandals.jpg"), category: "Shoes"),
    "item25": Item(name: "Slip-On Canvas", price: 29.99, imageUrl: URL(string: "https://example.com/images/slipon_canvas.jpg"), category: "Shoes"),

    // Accessories — Bags
    "item26": Item(name: "Leather Backpack", price: 89.99, imageUrl: URL(string: "https://example.com/images/leather_backpack.jpg"), category: "Bags"),
    "item27": Item(name: "Canvas Tote", price: 22.50, imageUrl: URL(string: "https://example.com/images/canvas_tote.jpg"), category: "Bags"),
    "item28": Item(name: "Messenger Bag", price: 59.99, imageUrl: URL(string: "https://example.com/images/messenger_bag.jpg"), category: "Bags"),
    "item29": Item(name: "Travel Duffel", price: 99.00, imageUrl: URL(string: "https://example.com/images/duffel_bag.jpg"), category: "Bags"),
    "item30": Item(name: "Mini Crossbody", price: 39.99, imageUrl: URL(string: "https://example.com/images/crossbody.jpg"), category: "Bags"),

    // Accessories — Watches
    "item31": Item(name: "Chronograph Watch", price: 149.99, imageUrl: URL(string: "https://example.com/images/chrono_watch.jpg"), category: "Watches"),
    "item32": Item(name: "Leather Strap Watch", price: 89.99, imageUrl: URL(string: "https://example.com/images/leather_watch.jpg"), category: "Watches"),
    "item33": Item(name: "Digital Sports Watch", price: 59.99, imageUrl: URL(string: "https://example.com/images/sports_watch.jpg"), category: "Watches"),
    "item34": Item(name: "Minimalist Watch", price: 79.99, imageUrl: URL(string: "https://example.com/images/minimal_watch.jpg"), category: "Watches"),
    "item35": Item(name: "Luxury Gold Watch", price: 249.99, imageUrl: URL(string: "https://example.com/images/gold_watch.jpg"), category: "Watches"),

    // Hats
    "item36": Item(name: "Baseball Cap", price: 19.99, imageUrl: URL(string: "https://example.com/images/baseball_cap.jpg"), category: "Hats"),
    "item37": Item(name: "Bucket Hat", price: 22.99, imageUrl: URL(string: "https://example.com/images/bucket_hat.jpg"), category: "Hats"),
    "item38": Item(name: "Beanie", price: 15.99, imageUrl: URL(string: "https://example.com/images/beanie.jpg"), category: "Hats"),
    "item39": Item(name: "Wide Brim Hat", price: 34.99, imageUrl: URL(string: "https://example.com/images/wide_hat.jpg"), category: "Hats"),
    "item40": Item(name: "Corduroy Cap", price: 24.99, imageUrl: URL(string: "https://example.com/images/corduroy_cap.jpg"), category: "Hats"),

    // Filling items 41–100
    "item41": Item(name: "Graphic Tee 1", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic1.jpg"), category: "Shirts"),
    "item42": Item(name: "Graphic Tee 2", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic2.jpg"), category: "Shirts"),
    "item43": Item(name: "Graphic Tee 3", price: 21.99, imageUrl: URL(string: "https://example.com/images/graphic3.jpg"), category: "Shirts"),
    "item44": Item(name: "Sport Shorts", price: 25.99, imageUrl: URL(string: "https://example.com/images/shorts1.jpg"), category: "Pants"),
    "item45": Item(name: "Sport Shorts 2", price: 25.99, imageUrl: URL(string: "https://example.com/images/shorts2.jpg"), category: "Pants"),
    "item46": Item(name: "Track Pants", price: 35.99, imageUrl: URL(string: "https://example.com/images/trackpants.jpg"), category: "Pants"),
    "item47": Item(name: "Wind Pants", price: 33.99, imageUrl: URL(string: "https://example.com/images/windpants.jpg"), category: "Pants"),
    "item48": Item(name: "Joggers", price: 29.99, imageUrl: URL(string: "https://example.com/images/joggers.jpg"), category: "Pants"),
    "item49": Item(name: "Joggers Slim", price: 31.99, imageUrl: URL(string: "https://example.com/images/joggers_slim.jpg"), category: "Pants"),
    "item50": Item(name: "Fleece Joggers", price: 34.99, imageUrl: URL(string: "https://example.com/images/fleece_joggers.jpg"), category: "Pants"),

    "item51": Item(name: "Athletic Hoodie", price: 44.99, imageUrl: URL(string: "https://example.com/images/athletic_hoodie.jpg"), category: "Hoodies"),
    "item52": Item(name: "Cotton Hoodie", price: 32.99, imageUrl: URL(string: "https://example.com/images/cotton_hoodie.jpg"), category: "Hoodies"),
    "item53": Item(name: "Thermal Hoodie", price: 48.99, imageUrl: URL(string: "https://example.com/images/thermal_hoodie.jpg"), category: "Hoodies"),
    "item54": Item(name: "Urban Hoodie", price: 52.99, imageUrl: URL(string: "https://example.com/images/urban_hoodie.jpg"), category: "Hoodies"),
    "item55": Item(name: "Street Hoodie", price: 46.99, imageUrl: URL(string: "https://example.com/images/street_hoodie.jpg"), category: "Hoodies"),

    "item56": Item(name: "High Top Sneakers", price: 79.99, imageUrl: URL(string: "https://example.com/images/hightop.jpg"), category: "Shoes"),
    "item57": Item(name: "Slip-On Sneakers", price: 45.99, imageUrl: URL(string: "https://example.com/images/slipons.jpg"), category: "Shoes"),
    "item58": Item(name: "Trail Runners", price: 99.99, imageUrl: URL(string: "https://example.com/images/trailrunners.jpg"), category: "Shoes"),
    "item59": Item(name: "Formal Oxfords", price: 129.99, imageUrl: URL(string: "https://example.com/images/oxfords.jpg"), category: "Shoes"),
    "item60": Item(name: "Loafers", price: 89.99, imageUrl: URL(string: "https://example.com/images/loafers.jpg"), category: "Shoes"),

    "item61": Item(name: "Leather Shoulder Bag", price: 70.99, imageUrl: URL(string: "https://example.com/images/shoulderbag.jpg"), category: "Bags"),
    "item62": Item(name: "Tech Backpack", price: 110.99, imageUrl: URL(string: "https://example.com/images/tech_backpack.jpg"), category: "Bags"),
    "item63": Item(name: "Gym Bag", price: 49.99, imageUrl: URL(string: "https://example.com/images/gymbag.jpg"), category: "Bags"),
    "item64": Item(name: "Mini Tote", price: 29.99, imageUrl: URL(string: "https://example.com/images/minitote.jpg"), category: "Bags"),
    "item65": Item(name: "Passport Pouch", price: 19.99, imageUrl: URL(string: "https://example.com/images/pouch.jpg"), category: "Bags"),

    "item66": Item(name: "Steel Watch", price: 139.99, imageUrl: URL(string: "https://example.com/images/steel_watch.jpg"), category: "Watches"),
    "item67": Item(name: "Sport Watch 2", price: 64.99, imageUrl: URL(string: "https://example.com/images/sport_watch2.jpg"), category: "Watches"),
    "item68": Item(name: "Classic Watch", price: 109.99, imageUrl: URL(string: "https://example.com/images/classic_watch.jpg"), category: "Watches"),
    "item69": Item(name: "Silver Mesh Watch", price: 89.99, imageUrl: URL(string: "https://example.com/images/mesh_watch.jpg"), category: "Watches"),
    "item70": Item(name: "Dual Time Watch", price: 159.99, imageUrl: URL(string: "https://example.com/images/dual_watch.jpg"), category: "Watches"),

    "item71": Item(name: "Summer Cap", price: 17.99, imageUrl: URL(string: "https://example.com/images/summer_cap.jpg"), category: "Hats"),
    "item72": Item(name: "Winter Beanie", price: 19.99, imageUrl: URL(string: "https://example.com/images/winter_beanie.jpg"), category: "Hats"),
    "item73": Item(name: "Fisherman Hat", price: 23.99, imageUrl: URL(string: "https://example.com/images/fisherman_hat.jpg"), category: "Hats"),
    "item74": Item(name: "Sport Cap", price: 16.99, imageUrl: URL(string: "https://example.com/images/sportcap.jpg"), category: "Hats"),
    "item75": Item(name: "Retro Hat", price: 27.99, imageUrl: URL(string: "https://example.com/images/retro_hat.jpg"), category: "Hats"),

    // Additional clothes
    "item76": Item(name: "V-Neck Shirt", price: 18.99, imageUrl: URL(string: "https://example.com/images/vneck.jpg"), category: "Shirts"),
    "item77": Item(name: "Polo Shirt", price: 28.99, imageUrl: URL(string: "https://example.com/images/polo.jpg"), category: "Shirts"),
    "item78": Item(name: "Henley Shirt", price: 26.99, imageUrl: URL(string: "https://example.com/images/henley.jpg"), category: "Shirts"),
    "item79": Item(name: "Sleeveless Tee", price: 14.99, imageUrl: URL(string: "https://example.com/images/sleeveless.jpg"), category: "Shirts"),
    "item80": Item(name: "Thermal Shirt", price: 32.99, imageUrl: URL(string: "https://example.com/images/thermal.jpg"), category: "Shirts"),

    // More Shoes
    "item81": Item(name: "Chelsea Boots", price: 139.99, imageUrl: URL(string: "https://example.com/images/chelsea.jpg"), category: "Shoes"),
    "item82": Item(name: "High Performance Runner", price: 129.99, imageUrl: URL(string: "https://example.com/images/hprunner.jpg"), category: "Shoes"),
    "item83": Item(name: "Flip Flops", price: 12.99, imageUrl: URL(string: "https://example.com/images/flipflops.jpg"), category: "Shoes"),
    "item84": Item(name: "Formal Derby Shoes", price: 119.99, imageUrl: URL(string: "https://example.com/images/derby.jpg"), category: "Shoes"),
    "item85": Item(name: "Trail Boots", price: 149.99, imageUrl: URL(string: "https://example.com/images/trail_boots.jpg"), category: "Shoes"),

    // More Accessories
    "item86": Item(name: "Large Tote Bag", price: 49.99, imageUrl: URL(string: "https://example.com/images/large_tote.jpg"), category: "Bags"),
    "item87": Item(name: "Slim Wallet", price: 19.99, imageUrl: URL(string: "https://example.com/images/wallet.jpg"), category: "Accessories"),
    "item88": Item(name: "Leather Belt", price: 29.99, imageUrl: URL(string: "https://example.com/images/belt.jpg"), category: "Accessories"),
    "item89": Item(name: "Sunglasses", price: 59.99, imageUrl: URL(string: "https://example.com/images/sunglasses.jpg"), category: "Accessories"),
    "item90": Item(name: "Keychain Holder", price: 12.99, imageUrl: URL(string: "https://example.com/images/keychain.jpg"), category: "Accessories"),

    // Final batch
    "item91": Item(name: "Classic Scarf", price: 22.99, imageUrl: URL(string: "https://example.com/images/scarf.jpg"), category: "Accessories"),
    "item92": Item(name: "Wool Scarf", price: 29.99, imageUrl: URL(string: "https://example.com/images/wool_scarf.jpg"), category: "Accessories"),
    "item93": Item(name: "Gloves", price: 24.99, imageUrl: URL(string: "https://example.com/images/gloves.jpg"), category: "Accessories"),
    "item94": Item(name: "Leather Gloves", price: 39.99, imageUrl: URL(string: "https://example.com/images/leather_gloves.jpg"), category: "Accessories"),
    "item95": Item(name: "Neck Warmer", price: 18.99, imageUrl: URL(string: "https://example.com/images/neckwarmer.jpg"), category: "Accessories"),

    "item96": Item(name: "Beanie 2", price: 17.99, imageUrl: URL(string: "https://example.com/images/beanie2.jpg"), category: "Hats"),
    "item97": Item(name: "Cap 2", price: 21.99, imageUrl: URL(string: "https://example.com/images/cap2.jpg"), category: "Hats"),
    "item98": Item(name: "Oversized Shirt", price: 33.99, imageUrl: URL(string: "https://example.com/images/oversized_shirt.jpg"), category: "Shirts"),
    "item99": Item(name: "Relaxed Pants", price: 41.99, imageUrl: URL(string: "https://example.com/images/relaxed_pants.jpg"), category: "Pants"),
    "item100": Item(name: "Running Tank", price: 19.99, imageUrl: URL(string: "https://example.com/images/running_tank.jpg"), category: "Shirts")
]
