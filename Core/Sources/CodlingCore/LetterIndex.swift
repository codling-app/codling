// SPDX-License-Identifier: Apache-2.0

import Foundation

/// The letters a long list of names is grouped under, as Contacts groups
/// names: "#" for a name that does not start with a letter from A to Z, then
/// A to Z. The index on the side of the list jumps to them.
public enum LetterIndex {
    /// The letters of the index, top to bottom.
    public static let letters: [String] = ["#"] + (UInt8(ascii: "A")...UInt8(ascii: "Z")).map {
        String(UnicodeScalar($0))
    }

    /// A list shorter than this has no index: every list with a name has
    /// one, so that every source's packages are laid out alike.
    public static let minimumCount = 1

    /// The letter a name is grouped under: its first letter, upper case and
    /// without accents ("éclair" is under E), or "#" for a digit, a symbol or
    /// a letter of another script.
    public static func letter(of name: String) -> String {
        guard let first = name.unicodeScalars.first(where: { !CharacterSet.whitespaces.contains($0) }) else {
            return "#"
        }
        // Most names start with a plain letter or digit.
        if first.isASCII {
            let value = first.value
            if value >= 97 && value <= 122 {
                return String(UnicodeScalar(value - 32)!)
            }
            return value >= 65 && value <= 90 ? String(first) : "#"
        }
        let folded = String(first)
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: nil)
            .uppercased()
        guard folded.unicodeScalars.count == 1, let scalar = folded.unicodeScalars.first,
              scalar.value >= 65 && scalar.value <= 90 else {
            return "#"
        }
        return folded
    }

    /// A run of names under one letter: their positions in the list.
    public struct Section: Equatable {
        public let letter: String
        public let range: Range<Int>

        public init(letter: String, range: Range<Int>) {
            self.letter = letter
            self.range = range
        }
    }

    /// The runs of names under one letter, in the list's own order. A letter
    /// that comes back later, as names of another script do after Z, gets a
    /// section of its own each time.
    public static func sections(of names: [String]) -> [Section] {
        var sections: [Section] = []
        var current: String?
        var start = 0
        for (index, name) in names.enumerated() {
            let letter = letter(of: name)
            guard letter != current else { continue }
            if let current {
                sections.append(Section(letter: current, range: start..<index))
            }
            current = letter
            start = index
        }
        if let current {
            sections.append(Section(letter: current, range: start..<names.count))
        }
        return sections
    }

    /// Whether a list gets the index: any list with a name in it, short or
    /// long, so that every source shows its packages the same way.
    public static func worthIndexing(count: Int, sections: [Section]) -> Bool {
        count >= minimumCount && !sections.isEmpty
    }

    /// The section a letter of the index goes to: the first under that
    /// letter; for a letter the list does not have, the first under the next
    /// letter it has, or past the last one, the last letter before it. nil
    /// for an empty list or a letter not in the index.
    public static func section(for letter: String, in sections: [Section]) -> Int? {
        guard !sections.isEmpty, let position = letters.firstIndex(of: letter) else { return nil }
        let first = { (wanted: String) in sections.firstIndex { $0.letter == wanted } }
        for candidate in letters[position...] {
            if let found = first(candidate) {
                return found
            }
        }
        for candidate in letters[..<position].reversed() {
            if let found = first(candidate) {
                return found
            }
        }
        return nil
    }

    /// The letter of the index at a height y, on an index of that height
    /// whose letters stand evenly from top to bottom. Past either end, the
    /// letter at that end.
    public static func letter(at y: Double, height: Double) -> String {
        guard height > 0 else { return letters[0] }
        let index = Int((y / height * Double(letters.count)).rounded(.down))
        return letters[min(max(index, 0), letters.count - 1)]
    }
}
