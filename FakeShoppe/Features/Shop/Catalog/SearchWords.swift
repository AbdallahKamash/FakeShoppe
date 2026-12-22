//
//  SearchWords.swift
//  FakeShoppe
//

import Foundation

/// Reads a search the way people write one: "navy hoodie under $60" is a colour, a
/// category and a price, not one long name. English and Arabic, on the phone, without a
/// language model, so it is instant and always gives the same answer.
nonisolated struct SearchWords: Hashable, Sendable {
    /// What is left to look for by name, in the catalog's own words.
    var text = ""
    var colors: Set<ColorFamily> = []
    var sizes: Set<String> = []
    var maxPriceCents: Int?
    var onSale = false
    var inStock = false
    /// Whether a word was replaced by the catalog's own ("trousers" by "Pants").
    var isTranslated = false

    /// Whether reading the words gives another search than the letters alone.
    var saysMoreThanText: Bool {
        isTranslated || onSale || inStock || maxPriceCents != nil || !colors.isEmpty || !sizes.isEmpty
    }

    init(_ search: String) {
        var words = Self.words(in: search)
        var rest: [String] = []
        while let word = words.first {
            words.removeFirst()
            if let (count, cents) = Self.price(word, words) {
                maxPriceCents = min(cents, maxPriceCents ?? .max)
                words.removeFirst(count)
            } else if Self.sizeWords.contains(word), let next = words.first, let size = Self.size(next) {
                sizes.insert(size)
                words.removeFirst()
            } else if let size = Self.clearSizes[word] {
                sizes.insert(size)
            } else if Self.saleWords.contains(word) {
                onSale = true
                if rest.last == "on" { rest.removeLast() }
            } else if word == "in", words.first == "stock" {
                inStock = true
                words.removeFirst()
            } else if Self.stockWords.contains(word) {
                inStock = true
            } else if let color = Self.colors[word] {
                colors.insert(color)
            } else if let term = Self.catalogWords[word] {
                if term.lowercased() != word { isTranslated = true }
                rest.append(term)
            } else if !Self.fillers.contains(word) {
                rest.append(word)
            }
        }
        if rest.last == "on" { rest.removeLast() }
        text = rest.joined(separator: " ")
    }

    // MARK: Words

    /// Lowercase, without accents, Arabic digits as 0 to 9, and "ال" (the) taken off.
    private static func words(in text: String) -> [String] {
        let digits = text.map { character in character.wholeNumberValue.map(String.init) ?? String(character) }.joined()
        return digits.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en"))
            // Folding leaves the hamza on: "أسود" and "اسود" are one word.
            .replacing(/[أإآ]/, with: "ا")
            .replacing("$", with: " ").replacing("<", with: " under ")
            .split { !($0.isLetter || $0.isNumber || $0 == "-" || $0 == "." || $0 == "/" || $0 == "'") }
            .map { word in
                let word = word.trimmingCharacters(in: CharacterSet(charactersIn: ".-'"))
                return word.hasPrefix("ال") && word.count > 4 ? String(word.dropFirst(2)) : word
            }
            .filter { !$0.isEmpty }
    }

    /// "under 60", "less than 60", "up to 60": how many words follow, and the price.
    private static func price(_ word: String, _ next: [String]) -> (Int, Int)? {
        let skipped: Int
        switch word {
        case "under", "below", "max", "maximum", "تحت", "دون", "حتى": skipped = 0
        case "less" where next.first == "than", "up" where next.first == "to", "اقل" where next.first == "من": skipped = 1
        default: return nil
        }
        guard next.count > skipped, let amount = Double(next[skipped]), amount > 0, amount < 100_000 else { return nil }
        let currency = next.count > skipped + 1 && ["dollars", "dollar", "usd", "دولار"].contains(next[skipped + 1])
        return (skipped + (currency ? 2 : 1), Int((amount * 100).rounded()))
    }

    private static func size(_ word: String) -> String? {
        sizeNames[word] ?? Catalog.sizes.first { $0.lowercased() == word }
    }

    private static let sizeWords: Set = ["size", "sized", "مقاس", "قياس"]
    /// Sizes nobody means as anything else. "m" and "small" need the word "size": a small bag has no size S.
    private static let clearSizes = ["xs": "XS", "xl": "XL", "xxl": "XXL"]
    private static let sizeNames = ["small": "S", "medium": "M", "large": "L"]
    private static let saleWords: Set = ["sale", "discount", "discounted", "reduced", "تخفيض", "تخفيضات", "خصم", "خصومات", "مخفض", "مخفضه", "مخفضة"]
    private static let stockWords: Set = ["available", "متوفر", "متوفره", "متوفرة"]
    private static let fillers: Set = ["a", "an", "the", "for", "with", "and", "in", "of", "me", "my", "some", "any",
                                       "men", "mens", "men's", "women", "womens", "women's", "من", "في", "مع", "لون", "بلون"]

    private static let colors: [String: ColorFamily] = {
        let words: [ColorFamily: [String]] = [
            .black: ["black", "charcoal", "اسود", "سوداء", "سودا"],
            .white: ["white", "cream", "ecru", "bone", "oatmeal", "ابيض", "بيضاء", "بيضا"],
            .grey: ["grey", "gray", "slate", "رمادي", "رماديه", "رمادية"],
            .blue: ["blue", "navy", "indigo", "ازرق", "زرقاء", "زرقا", "كحلي", "كحليه", "كحلية"],
            .green: ["green", "olive", "sage", "اخضر", "خضراء", "خضرا", "زيتي"],
            .brown: ["brown", "beige", "camel", "tan", "khaki", "taupe", "cognac", "بني", "بنيه", "بنية", "بيج"],
            .red: ["red", "burgundy", "rust", "احمر", "حمراء", "حمرا", "عنابي"],
            .yellow: ["yellow", "mustard", "اصفر", "صفراء", "صفرا"],
            .metal: ["silver", "gold", "golden", "metal", "ذهبي", "ذهبيه", "ذهبية", "فضي", "فضيه", "فضية"],
        ]
        return Dictionary(uniqueKeysWithValues: words.flatMap { family, names in names.map { ($0, family) } })
    }()

    /// Other words for what the catalog sells, and what it calls them.
    private static let catalogWords: [String: String] = {
        let words = [
            "Shirt": ["shirts", "قميص", "قمصان"],
            "T-Shirt": ["tshirt", "tshirts", "t-shirts", "تيشيرت", "تيشرت"],
            "Tee": ["tees"],
            "Pants": ["trousers", "pant", "slacks", "بنطال", "بنطلون", "بناطيل", "بنطلونات", "سروال", "سراويل"],
            "Jeans": ["jean", "denims", "جينز"],
            "Shorts": ["شورت"],
            "Hoodie": ["hoodies", "hoody", "sweatshirt", "sweatshirts", "jumper", "jumpers", "هودي", "هوديز"],
            "Shoe": ["shoes", "footwear", "حذاء", "احذيه", "احذية"],
            "Sneakers": ["sneaker", "trainers", "trainer"],
            "Boots": ["boot", "بوت", "جزمه", "جزمة"],
            "Bag": ["bags", "handbag", "handbags", "حقيبه", "حقيبة", "حقائب", "شنطه", "شنطة", "شنط"],
            "Watch": ["watches", "wristwatch", "ساعه", "ساعة", "ساعات"],
            "Hat": ["hats", "قبعه", "قبعة", "قبعات"],
            "Cap": ["caps", "كاب"],
            "Accessories": ["accessory", "اكسسوارات", "اكسسوار"],
        ]
        return Dictionary(uniqueKeysWithValues: words.flatMap { term, others in others.map { ($0, term) } })
    }()
}

nonisolated extension ProductQuery {
    /// The search as it is run: words that are filters become filters. A product's own
    /// name stays a name ("Black Oversized Tee"), and so does everything with `takesWordsLiterally`.
    var understood: SearchWords? {
        guard !takesWordsLiterally, !trimmedText.isEmpty,
              !Catalog.all.contains(where: { $0.name.localizedStandardContains(trimmedText) }) else { return nil }
        let words = SearchWords(trimmedText)
        return words.saysMoreThanText ? words : nil
    }

    /// The query with what `understood` found added to the shopper's own filters.
    var resolved: ProductQuery {
        guard let words = understood else { return self }
        var query = self
        query.text = words.text
        query.takesWordsLiterally = true
        query.colors.formUnion(words.colors)
        query.sizes.formUnion(words.sizes)
        query.maxPriceCents = [maxPriceCents, words.maxPriceCents].compactMap(\.self).min()
        query.onSale = onSale || words.onSale
        query.inStock = inStock || words.inStock
        return query
    }
}
