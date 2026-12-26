// SPDX-License-Identifier: Apache-2.0

import Foundation

/// Whether apt's lists are recent enough for a review to use them as they
/// are, so that installing does not wait for apt-get update; which sources
/// apt must read again; and which answers from apt say that its lists are
/// out of date after all.
///
/// Every refresh checks each source's Release file, so after one Codling
/// knows which sources changed. apt reads only those again (`pending`), with
/// the sources it has not read yet and those Codling could not reach, in the
/// background, and keeps every other source's lists: a refresh that finds
/// nothing changed leaves apt nothing to read. A review uses apt's lists as
/// they are when none is pending, and reads them first only when one is, when
/// no refresh checked them within `window`, or when the sources are not the
/// same. Otherwise it reads them again only when apt's answer shows that they
/// are out of date: apt does not know a package, would change nothing,
/// installs an older version than Codling's index offers, or cannot download
/// a file.
public struct AptListsFreshness: Equatable {
    public static let window: TimeInterval = 24 * 60 * 60

    /// When apt's lists last matched every source that is not pending, and
    /// the sources they were checked against.
    public private(set) var updatedAt: Date?
    public private(set) var sources: [String] = []
    /// The sources apt must read again: their Release file changed since apt
    /// read them, apt has not read them yet, or Codling could not reach them.
    public private(set) var pending: Set<String> = []

    public init() {}

    public init(updatedAt: Date?, sources: [String], pending: Set<String>) {
        self.updatedAt = updatedAt
        self.sources = sources.sorted()
        self.pending = pending
    }

    /// apt read every source (sources, in any order), so none is pending.
    public mutating func recordUpdate(at date: Date, sources: [String]) {
        updatedAt = date
        self.sources = sources.sorted()
        pending = []
    }

    /// Codling refreshed all its sources (in any order) at date; reread are
    /// the ones whose Release file changed and the ones it could not reach.
    /// They become pending, with the sources apt has not read; a source no
    /// longer there is dropped. Every other source's lists match its server
    /// as of date. Returns the sources apt must read.
    @discardableResult
    public mutating func refreshed(all: [String], reread: Set<String>, at date: Date) -> Set<String> {
        let current = Set(all)
        let unread = updatedAt == nil ? current : current.subtracting(sources)
        pending = pending.union(reread).union(unread).intersection(current)
        updatedAt = date
        sources = all.sorted()
        return pending
    }

    /// Codling refreshed only some sources (as when one was added or
    /// refreshed on its own), out of all: reread, the ones whose package
    /// indexes changed or that it could not reach, become pending. The
    /// others' lists are no more recent than before.
    public mutating func changed(_ reread: Set<String>, all: [String]) {
        pending = pending.union(reread).intersection(Set(all))
    }

    /// What apt must read before a review can use its lists, for these
    /// sources (in any order): nil for every source, as when no refresh
    /// checked them within the window; otherwise the pending ones and the
    /// ones apt has not read, which may be none.
    public func toRead(now: Date, sources all: [String]) -> Set<String>? {
        guard let updatedAt else { return nil }
        let age = now.timeIntervalSince(updatedAt)
        guard age >= 0 && age < Self.window else { return nil }
        let current = Set(all)
        return pending.union(current.subtracting(sources)).intersection(current)
    }

    /// apt read these sources again (read), out of all the sources: they are
    /// no longer pending. Once none is, and apt has read every source, the
    /// lists match the sources.
    public mutating func readAgain(_ read: Set<String>, all: [String]) {
        let current = Set(all)
        pending = pending.subtracting(read).intersection(current)
        sources = Set(sources).union(read).intersection(current).sorted()
    }

    /// Whether the helper can name this source to apt-get update on its own
    /// (`codling-helper update-lists URI...`): an http or https address of
    /// printable characters without spaces, quotes or backslashes. apt reads
    /// every source when one cannot be named.
    public static func canReadAlone(_ uri: String) -> Bool {
        guard !uri.isEmpty, uri.utf8.count <= 512, uri.hasPrefix("https://") || uri.hasPrefix("http://") else {
            return false
        }
        return uri.utf8.allSatisfy { $0 > 0x20 && $0 <= 0x7E && $0 != 0x22 && $0 != 0x27 && $0 != 0x5C }
    }

    public mutating func invalidate() {
        updatedAt = nil
    }

    /// Whether apt's lists match the sources (in any order): read recently,
    /// from the same sources, with none pending.
    public func isFresh(now: Date, sources: [String]) -> Bool {
        guard let updatedAt, pending.isEmpty else { return false }
        let age = now.timeIntervalSince(updatedAt)
        return age >= 0 && age < Self.window && self.sources == sources.sorted()
    }

    /// apt does not know a package or version the queue names, as when a
    /// source published it after apt's lists were read.
    public static func mentionsMissingPackage(_ output: String) -> Bool {
        let signs = ["Unable to locate package", "has no installation candidate", "' was not found",
                     "Couldn't find any package"]
        return signs.contains { output.contains($0) }
    }

    /// apt cannot satisfy a dependency with what its lists offer: it does
    /// not know the package, or knows only a version too old. Not when
    /// installed packages are already broken (AptDiagnostics'
    /// "broken-installed"): newer lists would not fix them.
    public static func mentionsUnknownDependency(_ output: String) -> Bool {
        guard !AptDiagnostics.diagnose(output).contains(where: { $0.id == "broken-installed" }) else { return false }
        let signs = ["but it is not installable", " is to be installed"]
        return output.contains("unmet dependencies") && signs.contains { output.contains($0) }
    }

    /// Whether apt would install, for one of these packages, a version older
    /// than the newest one Codling's index offers (offered: package to
    /// version), as when a source published it after apt read its lists.
    public static func installsOlder(_ plan: AptPlan, than offered: [String: String]) -> Bool {
        plan.changes.contains { change in
            guard change.kind != .remove, let newest = offered[change.package] else { return false }
            return DebianVersion(change.version) < DebianVersion(newest)
        }
    }

    /// apt could not download a package, as when a source replaced the file
    /// that apt's lists name. apt downloads before it changes anything.
    public static func mentionsFailedDownload(_ output: String) -> Bool {
        let signs = ["Failed to fetch", "Unable to fetch some archives"]
        return signs.contains { output.contains($0) }
    }

    /// apt could not reach a source's server, or would not trust it. Reading
    /// the lists again would not help: they come from the same server.
    public static func mentionsConnectionFailure(_ output: String) -> Bool {
        let signs = ["could not connect", "unable to connect", "failed to connect", "connection timed out",
                     "connection failed", "connection refused", "operation timed out", "could not resolve",
                     "temporary failure resolving", "network is unreachable", "no route to host",
                     "certificate verification failed", "could not handshake"]
        let text = output.lowercased()
        return signs.contains { text.contains($0) }
    }
}
