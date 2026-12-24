// SPDX-License-Identifier: Apache-2.0

import Foundation
import XCTest
@testable import CodlingCore

final class InstalledPageTests: XCTestCase {
    private func offer(_ source: String, _ version: String,
                       architecture: String = "iphoneos-arm64") -> PackageSummary {
        PackageSummary(source: source, package: "preferenceloader", version: version, architecture: architecture)
    }

    // The source with the newest version, whichever order the index gives.
    func testTheNewestVersion() {
        let offers = [offer("https://apt.procurs.us/", "2.2.6-1"), offer("http://apt.thebigboss.org/", "2.2.8"),
                      offer("https://havoc.app/", "2.2.7")]
        XCTAssertEqual(InstalledPage.source(offers: offers, architecture: "iphoneos-arm64")?.source,
                       "http://apt.thebigboss.org/")
        XCTAssertEqual(InstalledPage.source(offers: offers.reversed(), architecture: "iphoneos-arm64")?.source,
                       "http://apt.thebigboss.org/")
    }

    // Epochs and revisions count as dpkg counts them.
    func testDebianOrder() {
        let offers = [offer("a", "1:1.0"), offer("b", "2.0")]
        XCTAssertEqual(InstalledPage.source(offers: offers, architecture: "iphoneos-arm64")?.source, "a")
    }

    // The same version from several sources: the first by address.
    func testATie() {
        let offers = [offer("https://repo.chariz.com/", "1.0"), offer("https://havoc.app/", "1.0")]
        XCTAssertEqual(InstalledPage.source(offers: offers, architecture: "iphoneos-arm64")?.source,
                       "https://havoc.app/")
    }

    // On RootHide, a build that installs as it is comes before a rootless
    // one to convert, at the same version; a newer rootless one still wins.
    func testConversion() {
        let same = [offer("a", "1.0", architecture: "iphoneos-arm64"),
                    offer("b", "1.0", architecture: "iphoneos-arm64e")]
        XCTAssertEqual(InstalledPage.source(offers: same, architecture: "iphoneos-arm64e")?.source, "b")
        XCTAssertEqual(InstalledPage.source(offers: same, architecture: "iphoneos-arm64")?.source, "a")
        let newer = [offer("a", "1.1", architecture: "iphoneos-arm64"),
                     offer("b", "1.0", architecture: "iphoneos-arm64e")]
        XCTAssertEqual(InstalledPage.source(offers: newer, architecture: "iphoneos-arm64e")?.source, "a")
    }

    // Installed from a file: no source, so the page from dpkg stays.
    func testNoSource() {
        XCTAssertNil(InstalledPage.source(offers: [], architecture: "iphoneos-arm64"))
    }
}
