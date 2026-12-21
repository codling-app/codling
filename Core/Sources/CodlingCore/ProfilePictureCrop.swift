// SPDX-License-Identifier: Apache-2.0

/// How the picture for the account circle is cut from a photo: the largest
/// square in its middle, scaled down so the saved file stays small. The
/// circle is at most 64 points wide, so 360 pixels are sharp at 3x with room
/// to spare.
public enum ProfilePictureCrop {
    public static let maxSide = 360

    public struct Square: Equatable {
        /// The square's corner and side in the photo, in pixels.
        public let x: Double
        public let y: Double
        public let side: Double
        /// The side of the saved picture, in pixels.
        public let outputSide: Int
    }

    /// The square to keep from a photo of this size in pixels, or nil for a
    /// photo less than a pixel wide or high.
    public static func square(width: Double, height: Double) -> Square? {
        guard width >= 1, height >= 1 else { return nil }
        let side = min(width, height)
        return Square(x: (width - side) / 2, y: (height - side) / 2, side: side,
                      outputSide: min(maxSide, Int(side.rounded(.down))))
    }
}
