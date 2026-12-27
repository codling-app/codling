// SPDX-License-Identifier: Apache-2.0

import XCTest
@testable import CodlingCore

final class LetterIndexTests: XCTestCase {
    func testLetters() {
        XCTAssertEqual(LetterIndex.letters.count, 27)
        XCTAssertEqual(LetterIndex.letters.first, "#")
        XCTAssertEqual(LetterIndex.letters[1], "A")
        XCTAssertEqual(LetterIndex.letters.last, "Z")
    }

    func testLetterOfAName() {
        let cases: [(String, String)] = [
            ("Ultra Live Widgets", "U"), ("iCleaner Pro", "I"), ("  nano", "N"), ("\u{C9}cran", "E"), ("\u{E9}lan", "E"),
            ("\u{FF26}\u{FF55}\u{FF4C}\u{FF4C} \u{FF57}\u{FF49}\u{FF44}\u{FF54}\u{FF48}", "F"), ("16Player", "#"), ("2048", "#"), ("360\u{865A}\u{62DF}\u{5B9A}\u{4F4D}", "#"), ("\u{865A}\u{62DF}", "#"),
            ("\u{3A9}mega", "#"), ("\u{DF}eta", "#"), ("[beta] Tweak", "#"), ("", "#"), ("   ", "#"), ("\u{1F600} Emoji", "#"),
        ]
        for (name, letter) in cases {
            XCTAssertEqual(LetterIndex.letter(of: name), letter, name)
        }
    }

    // The screen Kamal marked: digits first, then letters, and names of
    // another script after Z, sorted as Codling sorts names.
    func testSections() {
        let names = ["16Player", "2048", "360\u{865A}\u{62DF}\u{5B9A}\u{4F4D}", "3DGlassierTouch", "5Row Pro", "Aerial", "aqua", "Bridge",
                     "DockX", "Zebra Theme", "\u{865A}\u{62DF}"]
        let sections = LetterIndex.sections(of: names)
        XCTAssertEqual(sections.map(\.letter), ["#", "A", "B", "D", "Z", "#"])
        XCTAssertEqual(sections[0].range, 0..<5)
        XCTAssertEqual(sections[1].range, 5..<7)
        XCTAssertEqual(sections.last?.range, 10..<11)
        XCTAssertEqual(LetterIndex.sections(of: []), [])
    }

    func testWhereALetterGoes() {
        let sections = LetterIndex.sections(of: ["2048", "Aerial", "Bridge", "DockX", "Velvet", "\u{865A}\u{62DF}"])
        // A letter the list has: its first section, also for "#".
        XCTAssertEqual(LetterIndex.section(for: "#", in: sections), 0)
        XCTAssertEqual(LetterIndex.section(for: "D", in: sections), 3)
        // One it does not have: the next it has.
        XCTAssertEqual(LetterIndex.section(for: "C", in: sections), 3)
        XCTAssertEqual(LetterIndex.section(for: "E", in: sections), 4)
        // Past the last letter: the last letter before it.
        XCTAssertEqual(LetterIndex.section(for: "Z", in: sections), 4)
        XCTAssertNil(LetterIndex.section(for: "A", in: []))
        XCTAssertNil(LetterIndex.section(for: "?", in: sections))
    }

    func testWorthIndexing() {
        let many = (0..<40).map { $0 < 20 ? "Alpha \($0)" : "Beta \($0)" }
        XCTAssertTrue(LetterIndex.worthIndexing(count: many.count, sections: LetterIndex.sections(of: many)))
        // Short lists, and lists under one letter, get it too, as every
        // source's packages are laid out alike.
        let few = ["Burrow", "Codling", "Ultra Live Widgets"]
        XCTAssertTrue(LetterIndex.worthIndexing(count: few.count, sections: LetterIndex.sections(of: few)))
        let oneLetter = (0..<3).map { "Alpha \($0)" }
        XCTAssertTrue(LetterIndex.worthIndexing(count: oneLetter.count, sections: LetterIndex.sections(of: oneLetter)))
        XCTAssertFalse(LetterIndex.worthIndexing(count: 0, sections: LetterIndex.sections(of: [])))
    }

    func testLetterAtAHeight() {
        let height = 27.0 * 14
        XCTAssertEqual(LetterIndex.letter(at: 0, height: height), "#")
        XCTAssertEqual(LetterIndex.letter(at: 14, height: height), "A")
        XCTAssertEqual(LetterIndex.letter(at: 14 * 4 + 7, height: height), "D")
        XCTAssertEqual(LetterIndex.letter(at: height - 1, height: height), "Z")
        XCTAssertEqual(LetterIndex.letter(at: -30, height: height), "#")
        XCTAssertEqual(LetterIndex.letter(at: height + 30, height: height), "Z")
        XCTAssertEqual(LetterIndex.letter(at: 10, height: 0), "#")
    }
}
