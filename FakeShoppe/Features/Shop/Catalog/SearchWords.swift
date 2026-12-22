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
    /// Whether a word was replaced by the catalog's own ("trousers" by "Pants"), or left
    /// out because the shop doesn't sort by it ("for men").
    var isTranslated = false

    /// Whether reading the words gives another search than the letters alone.
    var saysMoreThanText: Bool {
        isTranslated || onSale || inStock || maxPriceCents != nil || !colors.isEmpty || !sizes.isEmpty
    }

    init(_ search: String) {
        var words = Self.words(in: search)
        var rest: [String] = []
        var hasLeftOut = false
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
            } else if Self.fillers.contains(word) {
                hasLeftOut = true
            } else {
                rest.append(word)
            }
        }
        if rest.last == "on" { rest.removeLast() }
        text = rest.joined(separator: " ")
        // "men" alone stays what it is, rather than becoming the whole shop.
        if hasLeftOut, !text.isEmpty { isTranslated = true }
    }

    // MARK: Words

    /// Lowercase, without accents, Arabic digits as 0 to 9, and "ال" (the) taken off.
    private static func words(in text: String) -> [String] {
        let digits = text.map { character in character.wholeNumberValue.map(String.init) ?? String(character) }.joined()
        return tidy(digits).folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en"))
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

    /// Numbers and spellings that would fall apart when the text is split into words.
    private static func tidy(_ text: String) -> String {
        // Arabic vowel marks and the line that stretches a word. They are part of the letter
        // before them, so only the scalars show them.
        String(String.UnicodeScalarView(text.unicodeScalars.filter { !(0x064B...0x0652).contains($0.value) && $0.value != 0x0640 }))
            .replacing("\u{2019}", with: "'")
            .replacing("\u{066B}", with: ".")
            // 1,000 is a thousand; after a price word 45,50 is what 45.50 is elsewhere.
            .replacing(/([0-9])[,\u{066C}]([0-9]{3})(?![0-9])/) { "\($0.1)\($0.2)" }
            .replacing(/((?:under|below|max|than|to|<|تحت|دون|حتى|من) *\$?[0-9]+),([0-9]{1,2})(?![0-9])/.ignoresCase()) { "\($0.1).\($0.2)" }
            .replacing(/\b(?:t|tee) shirt/.ignoresCase(), with: "t-shirt")
            .replacing("تي شيرت", with: "تيشيرت")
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
        let currency = next.count > skipped + 1 && ["dollars", "dollar", "usd", "دولار", "دولارا", "دولارات"].contains(next[skipped + 1])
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
                                       "men", "mens", "men's", "women", "womens", "women's", "من", "في", "مع", "لون", "بلون",
                                       "رجالي", "رجاليه", "رجالية", "نسائي", "نسائيه", "نسائية", "للرجال", "للنساء", "يد"]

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

    /// Other words for what the catalog sells, and what it calls them. More than one of
    /// something is its category, so "hats" doesn't find "that" in a description.
    private static let catalogWords: [String: String] = {
        let words = [
            "Shirts": ["shirts", "قميص", "قمصان"],
            // The shop says "tee", in the name or the description.
            "Tee": ["tees", "tshirt", "tshirts", "t-shirt", "t-shirts", "تيشيرت", "تيشرت", "تيشيرتات", "تيشرتات"],
            "Pants": ["trousers", "pant", "slacks", "بنطال", "بنطلون", "بناطيل", "بنطلونات", "سروال", "سراويل"],
            "Jeans": ["jean", "denims", "جينز"],
            "Shorts": ["شورت"],
            "Hoodies": ["hoodies", "hoody", "sweatshirt", "sweatshirts", "jumper", "jumpers", "هودي", "هوديز"],
            "Shoes": ["shoes", "footwear", "حذاء", "احذيه", "احذية"],
            "Sneakers": ["sneaker", "trainers", "trainer"],
            "Boots": ["boot", "بوت", "جزمه", "جزمة"],
            "Bags": ["bags", "handbag", "handbags", "حقيبه", "حقيبة", "حقائب", "شنطه", "شنطة", "شنط"],
            "Watches": ["watches", "wristwatch", "ساعه", "ساعة", "ساعات"],
            "Hats": ["hats", "قبعه", "قبعة", "قبعات"],
            "Cap": ["caps", "كاب"],
            "Accessories": ["accessory", "اكسسوارات", "اكسسوار"],
        ]
        return Dictionary(uniqueKeysWithValues: words.flatMap { term, others in others.map { ($0, term) } })
    }()
}

nonisolated extension ProductQuery {
    /// The search as it is run: words that are filters become filters. Several words of a
    /// product's own name stay a name ("Black Oversized Tee"), one word alone is what it
    /// means ("navy"), and nothing is read with `takesWordsLiterally`.
    var understood: SearchWords? {
        guard !takesWordsLiterally, !trimmedText.isEmpty else { return nil }
        if trimmedText.contains(" "), Catalog.all.contains(where: { $0.name.hasWord(startingWith: trimmedText) }) { return nil }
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
        // Hats and gloves come in two sizes at once: an L is also in "L/XL".
        query.sizes.formUnion(Catalog.sizes.filter { size in
            size.contains("/") && size.split(separator: "/").contains { words.sizes.contains(String($0)) }
        })
        query.maxPriceCents = [maxPriceCents, words.maxPriceCents].compactMap(\.self).min()
        query.onSale = onSale || words.onSale
        query.inStock = inStock || words.inStock
        return query
    }
}
