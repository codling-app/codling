// SPDX-License-Identifier: Apache-2.0

import XCTest
@testable import CodlingCore

final class AppleAccountPictureTests: XCTestCase {
    func testTheScreensScaleComesFirst() {
        XCTAssertEqual(AppleAccountPicture.fileNames(scale: 3),
                       ["AppleAccountIcon@3x.png", "AppleAccountIcon@2x.png", "AppleAccountIcon.png"])
        // An iPad at 2x prefers the sharper 3x file to the 1x one.
        XCTAssertEqual(AppleAccountPicture.fileNames(scale: 2),
                       ["AppleAccountIcon@2x.png", "AppleAccountIcon@3x.png", "AppleAccountIcon.png"])
        XCTAssertEqual(AppleAccountPicture.fileNames(scale: 1),
                       ["AppleAccountIcon.png", "AppleAccountIcon@2x.png", "AppleAccountIcon@3x.png"])
    }

    // Where the iPhone 14 Pro Max (iOS 16.3.1) keeps it.
    func testThePathsAreInSettingsCaches() {
        XCTAssertEqual(AppleAccountPicture.paths(home: "/var/mobile", scale: 3).first,
                       "/var/mobile/Library/Caches/com.apple.Preferences/AppleAccountIcon@3x.png")
    }

    func testSettingsContainerIsRecognizedByItsMetadata() throws {
        func metadata(_ identifier: String) throws -> Data {
            try PropertyListSerialization.data(fromPropertyList: ["MCMMetadataIdentifier": identifier,
                                                                  "MCMMetadataContentClass": 2],
                                               format: .binary, options: 0)
        }
        XCTAssertTrue(AppleAccountPicture.isSettings(metadata: try metadata("com.apple.Preferences")))
        XCTAssertFalse(AppleAccountPicture.isSettings(metadata: try metadata("com.apple.mobilesafari")))
        XCTAssertFalse(AppleAccountPicture.isSettings(metadata: Data("not a plist".utf8)))
        XCTAssertFalse(AppleAccountPicture.isSettings(metadata: try PropertyListSerialization.data(
            fromPropertyList: ["Other": "com.apple.Preferences"], format: .xml, options: 0)))
    }
}
