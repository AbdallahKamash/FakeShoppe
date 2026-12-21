//
//  FakeData.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import Foundation

nonisolated struct Item: Codable, Identifiable, Hashable, Sendable {
    /// Stable identifier ("item1", "item2", ...). Decoded like the other fields,
    /// so an item keeps its identity across decodes and SwiftUI updates.
    let id: String
    let name: String
    let price: Double
    /// The product photo. nil until the licensed photos are uploaded (Phase 4); the
    /// image view then shows the category symbol.
    let imageUrl: URL?
    let category: String
}

/// All demo items, in display order. Numbering has gaps (there is no item16-item20).
nonisolated let fakeItems: [Item] = [
    // Shirts
    Item(id: "item1", name: "Classic White T-Shirt", price: 19.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item2", name: "Black Oversized Tee", price: 24.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item3", name: "Striped Long Sleeve", price: 29.50, imageUrl: nil, category: "Shirts"),
    Item(id: "item4", name: "Denim Shirt", price: 45.00, imageUrl: nil, category: "Shirts"),
    Item(id: "item5", name: "Linen Button-Up", price: 39.99, imageUrl: nil, category: "Shirts"),

    // Pants
    Item(id: "item6", name: "Slim Fit Jeans", price: 59.99, imageUrl: nil, category: "Pants"),
    Item(id: "item7", name: "Cargo Pants", price: 49.99, imageUrl: nil, category: "Pants"),
    Item(id: "item8", name: "Black Chinos", price: 44.99, imageUrl: nil, category: "Pants"),
    Item(id: "item9", name: "Wide Leg Trousers", price: 54.99, imageUrl: nil, category: "Pants"),
    Item(id: "item10", name: "Linen Pants", price: 39.50, imageUrl: nil, category: "Pants"),

    // Hoodies
    Item(id: "item11", name: "Grey Pullover Hoodie", price: 34.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item12", name: "Zip Hoodie Navy", price: 42.00, imageUrl: nil, category: "Hoodies"),
    Item(id: "item13", name: "Beige Oversized Hoodie", price: 49.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item14", name: "Graphic Hoodie", price: 45.00, imageUrl: nil, category: "Hoodies"),
    Item(id: "item15", name: "Fleece Hoodie", price: 39.99, imageUrl: nil, category: "Hoodies"),

    // Shoes
    Item(id: "item21", name: "White Sneakers", price: 74.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item22", name: "Running Shoes", price: 89.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item23", name: "Leather Boots", price: 119.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item24", name: "Sandals", price: 34.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item25", name: "Slip-On Canvas", price: 29.99, imageUrl: nil, category: "Shoes"),

    // Accessories — Bags
    Item(id: "item26", name: "Leather Backpack", price: 89.99, imageUrl: nil, category: "Bags"),
    Item(id: "item27", name: "Canvas Tote", price: 22.50, imageUrl: nil, category: "Bags"),
    Item(id: "item28", name: "Messenger Bag", price: 59.99, imageUrl: nil, category: "Bags"),
    Item(id: "item29", name: "Travel Duffel", price: 99.00, imageUrl: nil, category: "Bags"),
    Item(id: "item30", name: "Mini Crossbody", price: 39.99, imageUrl: nil, category: "Bags"),

    // Accessories — Watches
    Item(id: "item31", name: "Chronograph Watch", price: 149.99, imageUrl: nil, category: "Watches"),
    Item(id: "item32", name: "Leather Strap Watch", price: 89.99, imageUrl: nil, category: "Watches"),
    Item(id: "item33", name: "Digital Sports Watch", price: 59.99, imageUrl: nil, category: "Watches"),
    Item(id: "item34", name: "Minimalist Watch", price: 79.99, imageUrl: nil, category: "Watches"),
    Item(id: "item35", name: "Luxury Gold Watch", price: 249.99, imageUrl: nil, category: "Watches"),

    // Hats
    Item(id: "item36", name: "Baseball Cap", price: 19.99, imageUrl: nil, category: "Hats"),
    Item(id: "item37", name: "Bucket Hat", price: 22.99, imageUrl: nil, category: "Hats"),
    Item(id: "item38", name: "Beanie", price: 15.99, imageUrl: nil, category: "Hats"),
    Item(id: "item39", name: "Wide Brim Hat", price: 34.99, imageUrl: nil, category: "Hats"),
    Item(id: "item40", name: "Corduroy Cap", price: 24.99, imageUrl: nil, category: "Hats"),

    // Filling items 41–100
    Item(id: "item41", name: "Graphic Tee 1", price: 21.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item42", name: "Graphic Tee 2", price: 21.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item43", name: "Graphic Tee 3", price: 21.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item44", name: "Sport Shorts", price: 25.99, imageUrl: nil, category: "Pants"),
    Item(id: "item45", name: "Sport Shorts 2", price: 25.99, imageUrl: nil, category: "Pants"),
    Item(id: "item46", name: "Track Pants", price: 35.99, imageUrl: nil, category: "Pants"),
    Item(id: "item47", name: "Wind Pants", price: 33.99, imageUrl: nil, category: "Pants"),
    Item(id: "item48", name: "Joggers", price: 29.99, imageUrl: nil, category: "Pants"),
    Item(id: "item49", name: "Joggers Slim", price: 31.99, imageUrl: nil, category: "Pants"),
    Item(id: "item50", name: "Fleece Joggers", price: 34.99, imageUrl: nil, category: "Pants"),

    Item(id: "item51", name: "Athletic Hoodie", price: 44.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item52", name: "Cotton Hoodie", price: 32.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item53", name: "Thermal Hoodie", price: 48.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item54", name: "Urban Hoodie", price: 52.99, imageUrl: nil, category: "Hoodies"),
    Item(id: "item55", name: "Street Hoodie", price: 46.99, imageUrl: nil, category: "Hoodies"),

    Item(id: "item56", name: "High Top Sneakers", price: 79.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item57", name: "Slip-On Sneakers", price: 45.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item58", name: "Trail Runners", price: 99.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item59", name: "Formal Oxfords", price: 129.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item60", name: "Loafers", price: 89.99, imageUrl: nil, category: "Shoes"),

    Item(id: "item61", name: "Leather Shoulder Bag", price: 70.99, imageUrl: nil, category: "Bags"),
    Item(id: "item62", name: "Tech Backpack", price: 110.99, imageUrl: nil, category: "Bags"),
    Item(id: "item63", name: "Gym Bag", price: 49.99, imageUrl: nil, category: "Bags"),
    Item(id: "item64", name: "Mini Tote", price: 29.99, imageUrl: nil, category: "Bags"),
    Item(id: "item65", name: "Passport Pouch", price: 19.99, imageUrl: nil, category: "Bags"),

    Item(id: "item66", name: "Steel Watch", price: 139.99, imageUrl: nil, category: "Watches"),
    Item(id: "item67", name: "Sport Watch 2", price: 64.99, imageUrl: nil, category: "Watches"),
    Item(id: "item68", name: "Classic Watch", price: 109.99, imageUrl: nil, category: "Watches"),
    Item(id: "item69", name: "Silver Mesh Watch", price: 89.99, imageUrl: nil, category: "Watches"),
    Item(id: "item70", name: "Dual Time Watch", price: 159.99, imageUrl: nil, category: "Watches"),

    Item(id: "item71", name: "Summer Cap", price: 17.99, imageUrl: nil, category: "Hats"),
    Item(id: "item72", name: "Winter Beanie", price: 19.99, imageUrl: nil, category: "Hats"),
    Item(id: "item73", name: "Fisherman Hat", price: 23.99, imageUrl: nil, category: "Hats"),
    Item(id: "item74", name: "Sport Cap", price: 16.99, imageUrl: nil, category: "Hats"),
    Item(id: "item75", name: "Retro Hat", price: 27.99, imageUrl: nil, category: "Hats"),

    // Additional clothes
    Item(id: "item76", name: "V-Neck Shirt", price: 18.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item77", name: "Polo Shirt", price: 28.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item78", name: "Henley Shirt", price: 26.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item79", name: "Sleeveless Tee", price: 14.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item80", name: "Thermal Shirt", price: 32.99, imageUrl: nil, category: "Shirts"),

    // More Shoes
    Item(id: "item81", name: "Chelsea Boots", price: 139.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item82", name: "High Performance Runner", price: 129.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item83", name: "Flip Flops", price: 12.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item84", name: "Formal Derby Shoes", price: 119.99, imageUrl: nil, category: "Shoes"),
    Item(id: "item85", name: "Trail Boots", price: 149.99, imageUrl: nil, category: "Shoes"),

    // More Accessories
    Item(id: "item86", name: "Large Tote Bag", price: 49.99, imageUrl: nil, category: "Bags"),
    Item(id: "item87", name: "Slim Wallet", price: 19.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item88", name: "Leather Belt", price: 29.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item89", name: "Sunglasses", price: 59.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item90", name: "Keychain Holder", price: 12.99, imageUrl: nil, category: "Accessories"),

    // Final batch
    Item(id: "item91", name: "Classic Scarf", price: 22.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item92", name: "Wool Scarf", price: 29.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item93", name: "Gloves", price: 24.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item94", name: "Leather Gloves", price: 39.99, imageUrl: nil, category: "Accessories"),
    Item(id: "item95", name: "Neck Warmer", price: 18.99, imageUrl: nil, category: "Accessories"),

    Item(id: "item96", name: "Beanie 2", price: 17.99, imageUrl: nil, category: "Hats"),
    Item(id: "item97", name: "Cap 2", price: 21.99, imageUrl: nil, category: "Hats"),
    Item(id: "item98", name: "Oversized Shirt", price: 33.99, imageUrl: nil, category: "Shirts"),
    Item(id: "item99", name: "Relaxed Pants", price: 41.99, imageUrl: nil, category: "Pants"),
    Item(id: "item100", name: "Running Tank", price: 19.99, imageUrl: nil, category: "Shirts")
]

/// Lookup by id, e.g. `fakeItemsByID["item12"]`.
nonisolated let fakeItemsByID: [String: Item] = Dictionary(uniqueKeysWithValues: fakeItems.map { ($0.id, $0) })
