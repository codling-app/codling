// SPDX-License-Identifier: Apache-2.0

import XCTest
@testable import CodlingCore

final class AptListsFreshnessTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let sources = ["https://repo.chariz.com/", "https://havoc.app/"]

    func testNeverUpdated() {
        XCTAssertFalse(AptListsFreshness().isFresh(now: start, sources: sources))
    }

    func testFreshWithinTheWindow() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources.reversed())
        XCTAssertTrue(lists.isFresh(now: start, sources: sources))
        XCTAssertTrue(lists.isFresh(now: start.addingTimeInterval(AptListsFreshness.window - 1), sources: sources))
        XCTAssertFalse(lists.isFresh(now: start.addingTimeInterval(AptListsFreshness.window), sources: sources))
        // A clock set back is not trusted.
        XCTAssertFalse(lists.isFresh(now: start.addingTimeInterval(-60), sources: sources))
    }

    func testSourcesChanged() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        XCTAssertFalse(lists.isFresh(now: start, sources: sources + ["https://repo.nexusjb.com/"]))
        XCTAssertFalse(lists.isFresh(now: start, sources: [sources[0]]))
    }

    /// A refresh that finds nothing changed leaves apt nothing to read, and
    /// the lists count as current from then, even a day later.
    func testRefreshWithNothingChanged() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        let later = start.addingTimeInterval(AptListsFreshness.window * 2)
        XCTAssertFalse(lists.isFresh(now: later, sources: sources))
        XCTAssertNil(lists.toRead(now: later, sources: sources))
        XCTAssertEqual(lists.refreshed(all: sources.reversed(), reread: [], at: later), [])
        XCTAssertTrue(lists.isFresh(now: later, sources: sources))
        XCTAssertEqual(lists.toRead(now: later, sources: sources), [])
    }

    /// Only the sources whose Release file changed are read again, even when
    /// apt last read its lists days ago; the lists are current once apt has
    /// read them.
    func testOnlyChangedSourcesAreRead() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        let later = start.addingTimeInterval(AptListsFreshness.window * 3)
        XCTAssertEqual(lists.refreshed(all: sources, reread: ["https://havoc.app/"], at: later), ["https://havoc.app/"])
        XCTAssertFalse(lists.isFresh(now: later, sources: sources))
        XCTAssertEqual(lists.toRead(now: later, sources: sources), ["https://havoc.app/"])
        // Another refresh finds nothing new: Havoc is still to be read.
        XCTAssertEqual(lists.refreshed(all: sources, reread: [], at: later), ["https://havoc.app/"])
        lists.readAgain(["https://havoc.app/"], all: sources)
        XCTAssertEqual(lists.pending, [])
        XCTAssertTrue(lists.isFresh(now: later, sources: sources))
    }

    /// A source apt has not read is read; one removed is dropped; one that
    /// Codling could not reach is read too.
    func testAddedRemovedAndUnreachableSources() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        let added = sources + ["https://repo.nexusjb.com/"]
        XCTAssertFalse(lists.isFresh(now: start, sources: added))
        XCTAssertEqual(lists.toRead(now: start, sources: added), ["https://repo.nexusjb.com/"])
        XCTAssertEqual(lists.refreshed(all: added, reread: [], at: start), ["https://repo.nexusjb.com/"])
        // Removed again before apt read it.
        XCTAssertEqual(lists.refreshed(all: sources, reread: [], at: start), [])
        XCTAssertTrue(lists.isFresh(now: start, sources: sources))
        XCTAssertEqual(lists.refreshed(all: sources, reread: ["https://havoc.app/"], at: start), ["https://havoc.app/"])
        // A full update reads everything.
        lists.recordUpdate(at: start, sources: sources)
        XCTAssertTrue(lists.isFresh(now: start, sources: sources))
    }

    /// A review that finds a source apt has not read reads it alone.
    func testReviewReadsANewSource() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        let added = sources + ["https://repo.nexusjb.com/"]
        lists.readAgain(["https://repo.nexusjb.com/"], all: added)
        XCTAssertTrue(lists.isFresh(now: start, sources: added))
    }

    /// One source refreshed on its own: it is read, and the lists are no
    /// more recent than before.
    func testOneSourceRefreshed() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        let later = start.addingTimeInterval(AptListsFreshness.window - 60)
        lists.changed(["https://havoc.app/", "https://gone.example/"], all: sources)
        XCTAssertEqual(lists.pending, ["https://havoc.app/"])
        XCTAssertEqual(lists.toRead(now: later, sources: sources), ["https://havoc.app/"])
        lists.readAgain(["https://havoc.app/"], all: sources)
        XCTAssertTrue(lists.isFresh(now: later, sources: sources))
        XCTAssertFalse(lists.isFresh(now: later.addingTimeInterval(120), sources: sources))
    }

    /// Never read: every source is pending, and nothing counts as current.
    func testFirstRefresh() {
        var lists = AptListsFreshness()
        XCTAssertNil(lists.toRead(now: start, sources: sources))
        XCTAssertEqual(lists.refreshed(all: sources, reread: [], at: start), Set(sources))
        XCTAssertFalse(lists.isFresh(now: start, sources: sources))
        lists.readAgain(Set(sources), all: sources)
        XCTAssertTrue(lists.isFresh(now: start, sources: sources))
    }

    /// The state outlives Codling.
    func testRestored() {
        let restored = AptListsFreshness(updatedAt: start, sources: sources, pending: ["https://havoc.app/"])
        XCTAssertFalse(restored.isFresh(now: start, sources: sources))
        XCTAssertEqual(restored.toRead(now: start, sources: sources), ["https://havoc.app/"])
    }

    func testCanReadAlone() {
        XCTAssertTrue(AptListsFreshness.canReadAlone("https://repo.chariz.com/"))
        XCTAssertTrue(AptListsFreshness.canReadAlone("http://apt.thebigboss.org/repofiles/cydia/"))
        for uri in ["", "file:/var/jb/local/", "ftp://example.com/", "https://a b/", "https://a\"b/", "https://a'b/",
                    "https://a\\b/", "https://é.com/", "https://" + String(repeating: "a", count: 510)] {
            XCTAssertFalse(AptListsFreshness.canReadAlone(uri), uri)
        }
    }

    func testInvalidate() {
        var lists = AptListsFreshness()
        lists.recordUpdate(at: start, sources: sources)
        lists.invalidate()
        XCTAssertFalse(lists.isFresh(now: start, sources: sources))
    }

    func testAptAnswers() {
        XCTAssertTrue(AptListsFreshness.mentionsMissingPackage("E: Unable to locate package com.example.new"))
        XCTAssertTrue(AptListsFreshness.mentionsMissingPackage("E: Version '1.2' for 'com.example.tweak' was not found"))
        XCTAssertTrue(AptListsFreshness.mentionsMissingPackage("E: Package 'x' has no installation candidate"))
        XCTAssertFalse(AptListsFreshness.mentionsMissingPackage("E: Unmet dependencies."))
        XCTAssertTrue(AptListsFreshness.mentionsFailedDownload(
            "E: Failed to fetch https://havoc.app/debs/x.deb  404  Not Found\nE: Unable to fetch some archives"))
        XCTAssertFalse(AptListsFreshness.mentionsFailedDownload("dpkg: error processing archive"))
    }

    func testUnknownDependency() {
        let older = """
            The following packages have unmet dependencies:
             com.example.tweak : Depends: com.example.lib (>= 2.0) but 1.0 is to be installed
            E: Unable to correct problems, you have held broken packages.
            """
        XCTAssertTrue(AptListsFreshness.mentionsUnknownDependency(older))
        XCTAssertTrue(AptListsFreshness.mentionsUnknownDependency("""
            The following packages have unmet dependencies:
             com.example.tweak : Depends: com.example.new but it is not installable
            """))
        // A conflict is no sign of lists out of date.
        XCTAssertFalse(AptListsFreshness.mentionsUnknownDependency("""
            The following packages have unmet dependencies:
             com.example.tweak : Conflicts: com.example.other but 1.0 is installed
            """))
        XCTAssertFalse(AptListsFreshness.mentionsUnknownDependency("E: dpkg was interrupted"))
        // Installed packages already broken: reading the lists again would
        // not help.
        XCTAssertFalse(AptListsFreshness.mentionsUnknownDependency("""
            You might want to run 'apt --fix-broken install' to correct these.
            The following packages have unmet dependencies:
             hello-tweak : Depends: libhello (>= 2.0) but 1.0 is to be installed
            E: Unmet dependencies. Try 'apt --fix-broken install' with no packages (or specify a solution).
            """))
    }

    // apt's lists know an older version than Codling's index.
    func testInstallsOlder() {
        let plan = AptPlan.parse("""
            Inst com.example.tweak [1.0] (1.2 Example Repo:./ [iphoneos-arm64]) []
            Inst com.example.lib (2.0 Example Repo:./ [iphoneos-arm64])
            Conf com.example.lib (2.0 Example Repo:./ [iphoneos-arm64])
            Conf com.example.tweak (1.2 Example Repo:./ [iphoneos-arm64])
            """)
        XCTAssertTrue(AptListsFreshness.installsOlder(plan, than: ["com.example.tweak": "1.3"]))
        XCTAssertTrue(AptListsFreshness.installsOlder(plan, than: ["com.example.tweak": "1:1.0"]))
        XCTAssertFalse(AptListsFreshness.installsOlder(plan, than: ["com.example.tweak": "1.2"]))
        XCTAssertFalse(AptListsFreshness.installsOlder(plan, than: ["com.example.tweak": "1.1"]))
        // Only the packages Codling's index was asked about count.
        XCTAssertFalse(AptListsFreshness.installsOlder(plan, than: [:]))
        XCTAssertFalse(AptListsFreshness.installsOlder(plan, than: ["com.example.other": "9.0"]))
    }

    // A server that cannot be reached or trusted is no sign of lists out of
    // date.
    func testConnectionFailure() {
        XCTAssertTrue(AptListsFreshness.mentionsConnectionFailure(
            "E: Failed to fetch https://repo.example/debs/a.deb  Could not connect to repo.example:443 (192.0.2.1), connection timed out"))
        XCTAssertTrue(AptListsFreshness.mentionsConnectionFailure(
            "E: Failed to fetch https://repo.example/debs/a.deb  Temporary failure resolving 'repo.example'"))
        XCTAssertTrue(AptListsFreshness.mentionsConnectionFailure(
            "E: Failed to fetch https://repo.example/./a.deb  Certificate verification failed: The certificate is NOT trusted. "
                + "The certificate issuer is unknown.  Could not handshake: Error in the certificate verification. [IP: 192.0.2.1 443]"))
        XCTAssertFalse(AptListsFreshness.mentionsConnectionFailure(
            "E: Failed to fetch https://havoc.app/debs/x.deb  404  Not Found\nE: Unable to fetch some archives"))
        XCTAssertFalse(AptListsFreshness.mentionsConnectionFailure(
            "E: Failed to fetch https://repo.example/debs/a.deb  Hash Sum mismatch"))
    }
}
