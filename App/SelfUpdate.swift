// SPDX-License-Identifier: Apache-2.0

import SwiftUI

/// Whether Codling's own package was installed again while Codling was
/// open, as when a new build is opened from Files and installed with
/// Codling. The running copy keeps going, but it may no longer start its
/// helper ("Operation not permitted") until it is closed and opened again.
/// dpkg writes each file of the new package under a new name and renames it
/// over the old one, so the executable's file changes even when the
/// version stays the same.
enum SelfUpdate {
    private struct Identity: Equatable {
        let device: dev_t
        let inode: ino_t
    }

    private static var atLaunch: Identity?

    private static func current() -> Identity? {
        guard let path = Bundle.main.executablePath else { return nil }
        var info = stat()
        guard stat(path, &info) == 0 else { return nil }
        return Identity(device: info.st_dev, inode: info.st_ino)
    }

    /// Notes which file Codling started from. Call it once, at launch.
    static func noteLaunch() {
        if atLaunch == nil {
            atLaunch = current()
        }
    }

    static var installedWhileOpen: Bool {
        guard let atLaunch, let now = current() else { return false }
        return now != atLaunch
    }

    static let advice = "Close Codling and open it again from the Home Screen to use the copy just installed."

    /// Goes to the Home Screen and quits, so that the next launch runs the
    /// copy just installed. An app cannot open itself again, so the user
    /// opens it from the Home Screen.
    @MainActor static func close() {
        UIApplication.shared.perform(NSSelectorFromString("suspend"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            exit(0)
        }
    }
}

/// Says that Codling was installed again while it was open, with a button
/// that closes this copy. The queue shows it instead of Confirm, since this
/// copy may work out a change with the old code, and System and the end of
/// a change show it too.
struct InstalledAgainCard: View {
    var body: some View {
        Card(padding: 14) {
            ToolHeader(symbol: "arrow.clockwise.circle", color: .blue, title: "Codling Was Installed Again") {
                ToolNote(text: "This copy of Codling is still the one that was open, so it may not make the next change as the new one would. \(SelfUpdate.advice)")
            }
            Button("Close Codling") {
                SelfUpdate.close()
            }
            .buttonStyle(TintedButtonStyle())
            .padding(.top, 12)
        }
    }
}
