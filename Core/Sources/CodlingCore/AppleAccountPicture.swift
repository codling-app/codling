// SPDX-License-Identifier: Apache-2.0

import Foundation

/// Where to find the copy of the Apple Account picture that Settings keeps
/// on the device, so the account circle can show it without asking anyone.
/// Settings writes it to its caches folder as `AppleAccountIcon@3x.png` (and
/// the other screen scales) once it has shown the picture. On iOS 16 that
/// folder is under `/var/mobile/Library`; where Settings has a data
/// container, the same folder is inside it.
public enum AppleAccountPicture {
    public static let settingsIdentifier = "com.apple.Preferences"
    public static let cacheFolder = "Library/Caches/com.apple.Preferences"
    /// The data containers of apps, each with a metadata plist naming its app.
    public static let dataContainers = "/var/mobile/Containers/Data/Application"
    public static let containerMetadata = ".com.apple.mobile_container_manager.metadata.plist"

    /// The file names to try: this screen's scale first, then the sharper
    /// ones, which scale down well.
    public static func fileNames(scale: Int) -> [String] {
        let scales = scale >= 3 ? [3, 2, 1] : scale == 2 ? [2, 3, 1] : [1, 2, 3]
        return scales.map { $0 == 1 ? "AppleAccountIcon.png" : "AppleAccountIcon@\($0)x.png" }
    }

    /// The files to try in a home folder (`/var/mobile`), in order.
    public static func paths(home: String, scale: Int) -> [String] {
        fileNames(scale: scale).map { "\(home)/\(cacheFolder)/\($0)" }
    }

    /// Whether a container's metadata plist is Settings'.
    public static func isSettings(metadata: Data) -> Bool {
        guard let plist = try? PropertyListSerialization.propertyList(from: metadata, format: nil) as? [String: Any],
              let identifier = plist["MCMMetadataIdentifier"] as? String else { return false }
        return identifier.caseInsensitiveCompare(settingsIdentifier) == .orderedSame
    }
}
