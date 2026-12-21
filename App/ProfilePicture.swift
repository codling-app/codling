// SPDX-License-Identifier: Apache-2.0

import PhotosUI
import SwiftUI
import UIKit

/// The picture the user chose for the account circle. Payment providers
/// send only a name and an email address, so the picture comes from the
/// user's own photos. It is kept in Codling's Application Support folder
/// and never leaves the device.
@MainActor
final class ProfilePicture: ObservableObject {
    static let shared = ProfilePicture()

    @Published private(set) var image: UIImage?

    private static var url: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("com.nexusjb.codling/profile-picture.jpg")
    }

    private init() {
        image = Self.url.flatMap { try? Data(contentsOf: $0) }.flatMap { UIImage(data: $0) }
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
        image = square
        return true
    }

    func remove() {
        if let url = Self.url {
            try? FileManager.default.removeItem(at: url)
        }
        image = nil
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

    var body: some View {
        Card(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    AccountCircle(user: user, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Your Picture")
                            .font(.headline)
                        ToolNote(text: "Shown in the circle at the top of Featured. It stays on this device.")
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 8) {
                    Button(picture.image == nil ? "Choose Photo" : "Change Photo") {
                        picking = true
                    }
                    .buttonStyle(TintedButtonStyle())
                    if picture.image != nil {
                        Button("Remove") {
                            picture.remove()
                        }
                        .buttonStyle(TintedButtonStyle(color: .red))
                    }
                }
            }
        }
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
