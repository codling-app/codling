// SPDX-License-Identifier: Apache-2.0

import Foundation

/// Which installed packages the sources offer newer versions of.
public enum AvailableUpdates {
    /// For each installed package, the newest version any source offers,
    /// when that is newer than what is installed; sorted by name.
    ///
    /// As in Sileo, the priority apt gives a source does not count: Codling
    /// asks apt for the version by name (PackageOperation.install), which
    /// apt installs although a source it ranks higher offers another. So
    /// BigBoss's PreferenceLoader 2.2.8 is an update over Procursus's
    /// 2.2.6-1, which apt pins at 1001. A version apt is told never to
    /// install, at a negative priority (AptPins), is left out. When sources
    /// offer the newest version, the first by source address is taken, so
    /// that no source is preferred for any other reason.
    public static func find(installed: [String: String], offers: [PackageSummary],
                            pins: AptPins = AptPins()) -> [PackageSummary] {
        var byPackage: [String: [PackageSummary]] = [:]
        for offer in offers where installed[offer.package] != nil {
            byPackage[offer.package, default: []].append(offer)
        }
        var updates: [PackageSummary] = []
        for (package, packageOffers) in byPackage {
            guard let current = installed[package] else { continue }
            let currentVersion = DebianVersion(current)
            var best: PackageSummary?
            for offer in packageOffers {
                let version = DebianVersion(offer.version)
                guard version > currentVersion,
                      pins.priority(package: package, version: offer.version, source: offer.source) >= 0 else {
                    continue
                }
                if let chosen = best {
                    let order = DebianVersion.compare(version, DebianVersion(chosen.version))
                    guard order > 0 || (order == 0 && offer.source < chosen.source) else {
                        continue
                    }
                }
                best = offer
            }
            if let best {
                updates.append(best)
            }
        }
        return updates.sorted(by: PackageCatalog.byName)
    }
}
