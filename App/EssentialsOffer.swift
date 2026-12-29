// SPDX-License-Identifier: Apache-2.0

import Foundation

/// On Codling's first launch on a device, the essentials it lacks
/// (Essentials in CodlingCore) go into the queue, which opens to review
/// them. Nothing is installed until the user confirms, and they can take
/// any of them off first. Codling offers them once.
@MainActor
enum EssentialsOffer {
    private static let offeredKey = "OfferedEssentials"

    /// Queues the essentials that are not installed and that a source
    /// offers for this device, once per device. Returns whether any were
    /// queued. Without an index or the installed packages yet, it does
    /// nothing, and the next launch tries again. A build that would have
    /// to be converted first (RootlessConversion) does not count.
    static func queueOnce(store: IndexStore?, installed: InstalledPackagesModel, queue: QueueModel,
                          architecture: String) async -> Bool {
        #if targetEnvironment(simulator) || CODLING_PREVIEW
        // Nothing installs in the simulator, which only takes screenshots,
        // or in the preview build, which only shows the layout.
        return false
        #else
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: offeredKey), let store, !queue.isBusy, queue.undoing == nil,
              case .loaded = installed.state else {
            return false
        }
        guard let count = try? await store.packageCount(), count > 0,
              let everyOffer = try? await store.offers(ofAny: Essentials.all.map(\.identifier)) else {
            return false
        }
        let offers = everyOffer.filter { !RootlessConversion.needsConversion($0.architecture, on: architecture) }
        let offered = Set(offers.map(\.package))
        let missing = Essentials.missing(installed: { installed.version(of: $0) != nil }, offered: offered.contains)
        defaults.set(true, forKey: offeredKey)
        guard !missing.isEmpty else { return false }
        for essential in missing {
            // The newest version any source offers, as Sileo installs it,
            // although a source apt ranks higher offers an older one.
            let newest = offers.filter { $0.package == essential.identifier }
                .max { DebianVersion($0.version) < DebianVersion($1.version) }
            queue.addForReview(.install(essential.identifier, version: newest?.version),
                               name: newest?.name ?? essential.name)
        }
        queue.notice = Essentials.notice(for: missing)
        return true
        #endif
    }
}
