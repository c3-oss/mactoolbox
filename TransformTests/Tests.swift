import ImageIO
import TransformCore
import XCTest

final class Tests: XCTestCase {
    private var dir: URL!
    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: dir) }

    func sample(_ kind: Format, orientation: Int = 1, width: Int = 400, height: Int = 300, pages: Int = 1) throws -> URL
    {
        let file = dir.appendingPathComponent("photo." + kind.rawValue)
        let context = try XCTUnwrap(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.displayP3)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        for x in stride(from: 0, to: width, by: 3) {
            context.setFillColor(red: CGFloat(x % 10) / 10, green: 0.5, blue: 0.8, alpha: kind == .png ? 0.5 : 1)
            context.fill(CGRect(x: x, y: 0, width: 3, height: height))
        }
        let writer = try XCTUnwrap(CGImageDestinationCreateWithURL(file as CFURL, kind.uti as CFString, pages, nil))
        let settings: [CFString: Any] = [
            kCGImagePropertyOrientation: orientation, kCGImageDestinationLossyCompressionQuality: 1.0,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 25, kCGImagePropertyGPSLatitudeRef: "N"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFArtist: "Private"],
        ]
        for _ in 0..<pages {
            CGImageDestinationAddImage(writer, try XCTUnwrap(context.makeImage()), settings as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(writer))
        return file
    }

    func testHEICConversionAndCollisions() throws {
        let file = try sample(.heic)
        let original = try Data(contentsOf: file)
        let input = try Photo(file)
        for kind in Format.available {
            let output = try input.export(Options(format: kind), to: dir)
            XCTAssertEqual(try Photo(output).format, kind)
            XCTAssertEqual(try Photo(output).width, 400)
        }
        XCTAssertEqual(try input.export(Options(format: .png), to: dir).lastPathComponent, "photo 2.png")
        XCTAssertEqual(try Data(contentsOf: file), original)
    }

    func testCombinedResize() throws {
        let image = try Photo(sample(.png, width: 4000, height: 3000))
        let out = try Photo(image.export(Options(format: .jpg, percent: 20, quality: 80), to: dir))
        XCTAssertEqual(out.width, 800)
        XCTAssertEqual(out.height, 600)
        XCTAssertEqual(out.format, .jpg)
        XCTAssertEqual(out.url.lastPathComponent, "photo-20%.jpg")
    }

    func testMetadataAndOrientation() throws {
        let photo = try Photo(sample(.jpg, orientation: 6))
        XCTAssertEqual(photo.width, 300)
        let file = try photo.export(Options(format: .png), to: dir)
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(file as CFURL, nil))
        let props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        XCTAssertNil(props[kCGImagePropertyGPSDictionary])
        XCTAssertNil((props[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFArtist])
        XCTAssertEqual(props[kCGImagePropertyPixelWidth] as? Int, 300)
        XCTAssertEqual(props[kCGImagePropertyPixelHeight] as? Int, 400)
        XCTAssertEqual(props[kCGImagePropertyProfileName] as? String, "Display P3")
    }

    func testAlpha() throws {
        let file = try Photo(sample(.png)).export(Options(percent: 50), to: dir)
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(file as CFURL, nil))
        let props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        XCTAssertEqual(props[kCGImagePropertyHasAlpha] as? Bool, true)
    }

    func testCompression() throws {
        let image = try Photo(sample(.jpg))
        let out = try Photo(image.export(Options(quality: 50), to: dir))
        XCTAssertLessThan(out.bytes, image.bytes)
        XCTAssertEqual(out.width, image.width)
        XCTAssertEqual(out.height, image.height)
        XCTAssertThrowsError(try out.export(Options(quality: 100), to: dir)) {
            XCTAssertEqual($0 as? Failure, .unchanged)
        }
    }

    func testInvalidInputs() throws {
        let bad = dir.appendingPathComponent("invalid.png")
        try Data("bad".utf8).write(to: bad)
        XCTAssertThrowsError(try Photo(bad))
        XCTAssertThrowsError(try Photo(sample(.tiff, pages: 2)))
        let image = try Photo(sample(.png))
        XCTAssertThrowsError(try image.export(Options(percent: 0), to: dir))
        XCTAssertThrowsError(try image.export(Options(quality: 101), to: dir))
    }
}
