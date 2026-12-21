// SPDX-License-Identifier: Apache-2.0

import PhotosUI
import SwiftUI
import UIKit

/// The picture of the account circle. Payment providers send only a name
/// and an email address, so it comes from the device: the photo the user
/// chose, or else the Apple Account picture that Settings keeps a copy of.
/// The chosen photo is kept in Codling's Application Support folder; neither
/// ever leaves the device.
@MainActor
final class ProfilePicture: ObservableObject {
    static let shared = ProfilePicture()

    /// What the circle shows.
    @Published private(set) var image: UIImage?
    @Published private(set) var chosen: UIImage?
    @Published private(set) var accountPicture: UIImage?
    /// Whether Codling has looked for the Apple Account picture yet.
    @Published private(set) var searched = false
    @Published var usesAccountPicture: Bool {
        didSet {
            UserDefaults.standard.set(usesAccountPicture, forKey: Self.accountPictureKey)
            update()
        }
    }

    private static let accountPictureKey = "UseAppleAccountPicture"
    private var accountPictureBytes: Data?
    private var activation: NSObjectProtocol?

    private static var url: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("com.nexusjb.codling/profile-picture.jpg")
    }

    private init() {
        usesAccountPicture = UserDefaults.standard.object(forKey: Self.accountPictureKey) as? Bool ?? true
        chosen = Self.url.flatMap { try? Data(contentsOf: $0) }.flatMap { UIImage(data: $0) }
        update()
        refreshAccountPicture()
        // The user may change the picture in Settings while Codling waits.
        activation = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                                            object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refreshAccountPicture() }
        }
    }

    /// Keeps the middle square of a photo. False if it could not be saved.
    func set(_ photo: UIImage) -> Bool {
        guard let url = Self.url, let square = Self.squared(photo),
              let data = square.jpegData(compressionQuality: 0.85) else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            return false
        }
        chosen = square
        update()
        return true
    }

    /// Removes the chosen photo, so the Apple Account picture shows again.
    func remove() {
        if let url = Self.url {
            try? FileManager.default.removeItem(at: url)
        }
        chosen = nil
        update()
    }

    func refreshAccountPicture() {
        let scale = Int(UIScreen.main.scale.rounded())
        Task.detached(priority: .utility) {
            let data = Self.accountPictureData(scale: scale)
            await MainActor.run {
                if data != self.accountPictureBytes {
                    self.accountPictureBytes = data
                    self.accountPicture = data.flatMap { UIImage(data: $0) }
                }
                self.searched = true
                self.update()
            }
        }
    }

    private func update() {
        let shown = chosen ?? (usesAccountPicture ? accountPicture : nil)
        if shown !== image {
            image = shown
        }
    }

    /// Settings' copy of the Apple Account picture: in `/var/mobile`'s
    /// caches, or else in Settings' data container. Codling runs outside
    /// the sandbox, so it reads both directly.
    nonisolated private static func accountPictureData(scale: Int) -> Data? {
        func picture(home: String) -> Data? {
            for path in AppleAccountPicture.paths(home: home, scale: scale) {
                if let data = FileManager.default.contents(atPath: path), UIImage(data: data) != nil {
                    return data
                }
            }
            return nil
        }
        return picture(home: "/var/mobile") ?? settingsContainer().flatMap(picture(home:))
    }

    nonisolated private static func settingsContainer() -> String? {
        let root = AppleAccountPicture.dataContainers
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: root) else { return nil }
        for name in names {
            let folder = "\(root)/\(name)"
            if let metadata = FileManager.default.contents(atPath: "\(folder)/\(AppleAccountPicture.containerMetadata)"),
               AppleAccountPicture.isSettings(metadata: metadata) {
                return folder
            }
        }
        return nil
    }

    /// Drawing the photo turns it upright, whatever orientation the camera
    /// recorded.
    private static func squared(_ photo: UIImage) -> UIImage? {
        let width = photo.size.width * photo.scale
        let height = photo.size.height * photo.scale
        guard let crop = ProfilePictureCrop.square(width: Double(width), height: Double(height)) else { return nil }
        let side = CGFloat(crop.outputSide)
        let ratio = side / CGFloat(crop.side)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            photo.draw(in: CGRect(x: -CGFloat(crop.x) * ratio, y: -CGFloat(crop.y) * ratio,
                                  width: width * ratio, height: height * ratio))
        }
    }
}

/// The system photo picker. It needs no access to the photo library: the
/// user hands over only the photo they pick.
struct PhotoPicker: UIViewControllerRepresentable {
    enum Outcome {
        case cancelled
        case picked(UIImage)
        case failed
    }

    let finish: @MainActor (Outcome) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(finish: finish)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let finish: @MainActor (Outcome) -> Void

        init(finish: @escaping @MainActor (Outcome) -> Void) {
            self.finish = finish
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            let finish = finish
            guard let provider = results.first?.itemProvider else {
                Task { @MainActor in finish(.cancelled) }
                return
            }
            guard provider.canLoadObject(ofClass: UIImage.self) else {
                Task { @MainActor in finish(.failed) }
                return
            }
            // The photo arrives on a background queue; iCloud photos are
            // downloaded first.
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                let photo = object as? UIImage
                Task { @MainActor in finish(photo.map { .picked($0) } ?? .failed) }
            }
        }
    }
}

/// The card at the top of Accounts for choosing the picture.
struct ProfilePictureCard: View {
    let user: PaymentProvider.User?
    let report: (String) -> Void
    @ObservedObject private var picture = ProfilePicture.shared
    @State private var picking = false

    init(user: PaymentProvider.User?, report: @escaping (String) -> Void) {
        self.user = user
        self.report = report
    }

    private var note: String {
        if picture.chosen != nil {
            return "A photo you chose, shown at the top of Featured. It stays on this device."
        }
        guard picture.usesAccountPicture else {
            return "Choose a photo to show at the top of Featured. It stays on this device."
        }
        if picture.accountPicture != nil {
            return "Your Apple Account picture, from the copy Settings keeps on this device."
        }
        return picture.searched
            ? "No copy of your Apple Account picture was found. Open your name in Settings once, or choose a photo."
            : "Looking for your Apple Account picture."
    }

    var body: some View {
        Card(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    AccountCircle(user: user, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Your Picture")
                            .font(.headline)
                        ToolNote(text: note)
                    }
                    Spacer(minLength: 0)
                }
                Toggle("Apple Account Picture", isOn: $picture.usesAccountPicture)
                    .font(.subheadline.weight(.semibold))
                    .tint(Palette.green)
                HStack(spacing: 8) {
                    Button(picture.chosen == nil ? "Choose Photo" : "Change Photo") {
                        picking = true
                    }
                    .buttonStyle(TintedButtonStyle())
                    if picture.chosen != nil {
                        Button("Remove Photo") {
                            picture.remove()
                        }
                        .buttonStyle(TintedButtonStyle(color: .red))
                    }
                }
            }
        }
        .onAppear { picture.refreshAccountPicture() }
        .sheet(isPresented: $picking) {
            PhotoPicker { outcome in
                picking = false
                switch outcome {
                case .cancelled:
                    break
                case .picked(let photo):
                    if !picture.set(photo) {
                        report("Codling could not save the picture. Try another photo.")
                    }
                case .failed:
                    report("Codling could not open that photo. If it is in iCloud, check your connection and try again.")
                }
            }
            .ignoresSafeArea()
        }
    }
}
