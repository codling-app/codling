// SPDX-License-Identifier: Apache-2.0

import XCTest
@testable import CodlingCore

final class ProfilePictureCropTests: XCTestCase {
    func testAPortraitPhotoKeepsItsMiddle() {
        // A 12-megapixel portrait photo from an iPhone camera.
        let square = ProfilePictureCrop.square(width: 3024, height: 4032)
        XCTAssertEqual(square, .init(x: 0, y: 504, side: 3024, outputSide: 360))
    }

    func testALandscapePhotoKeepsItsMiddle() {
        let square = ProfilePictureCrop.square(width: 1920, height: 1080)
        XCTAssertEqual(square, .init(x: 420, y: 0, side: 1080, outputSide: 360))
    }

    func testASmallPhotoIsNotScaledUp() {
        XCTAssertEqual(ProfilePictureCrop.square(width: 200, height: 300),
                       .init(x: 0, y: 50, side: 200, outputSide: 200))
        // An odd difference leaves half a pixel on each side.
        XCTAssertEqual(ProfilePictureCrop.square(width: 101, height: 100),
                       .init(x: 0.5, y: 0, side: 100, outputSide: 100))
    }

    func testAnEmptyPhotoGivesNoSquare() {
        XCTAssertNil(ProfilePictureCrop.square(width: 0, height: 500))
        XCTAssertNil(ProfilePictureCrop.square(width: 500, height: 0.5))
    }
}
