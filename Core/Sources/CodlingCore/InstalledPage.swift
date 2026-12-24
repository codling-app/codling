// SPDX-License-Identifier: Apache-2.0

import Foundation

/// Which source's page an installed package opens to from the Installed
/// tab: the full page, with its depiction, as from Sources.
public enum InstalledPage {
    /// The source that offers the newest version, as Sileo shows an
    /// installed package; nil when no source offers the package, as for one
    /// installed from a file, which keeps the page from dpkg's record.
    ///
    /// When sources offer the same version, one that installs it as it is
    /// comes before one that must convert it first, and then the first by
    /// source address, so that no source is preferred for any other reason.
    /// offers: each source's newest version, as IndexStore.offers(of:) gives
    /// them.
    public static func source(offers: [PackageSummary], architecture: String) -> PackageSummary? {
        offers.sorted { $0.source < $1.source }.max { a, b in
            let order = DebianVersion.compare(DebianVersion(a.version), DebianVersion(b.version))
            if order != 0 {
                return order < 0
            }
            return RootlessConversion.needsConversion(a.architecture, on: architecture)
                && !RootlessConversion.needsConversion(b.architecture, on: architecture)
        }
    }
}
