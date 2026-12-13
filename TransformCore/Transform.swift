import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum Format: String, CaseIterable, Sendable {
    case png, jpg, heic, tiff, avif
    public var uti: String {
        switch self {
        case .png: return UTType.png.identifier
        case .jpg: return UTType.jpeg.identifier
        case .heic: return UTType.heic.identifier
        case .tiff: return UTType.tiff.identifier
        case .avif: return "public.avif"
        }
    }
    public var lossy: Bool { self != .png && self != .tiff }
    public static let available = allCases.filter {
        (CGImageDestinationCopyTypeIdentifiers() as! [String]).contains($0.uti)
    }
}

public struct Options: Sendable {
    public var format: Format?
    public var percent: Int
    public var quality: Int?
    public init(format: Format? = nil, percent: Int = 100, quality: Int? = nil) {
        self.format = format
        self.percent = percent
        self.quality = quality
    }
}

public enum Failure: String, LocalizedError {
    case invalid = "Invalid or incomplete image."
    case unsupported = "Unsupported format, animation, or multipage image."
    case encode = "Couldn’t save the image."
    case unchanged = "Compression didn’t reduce the file size."
    case range = "Enter a value from 1 to 100."
    public var errorDescription: String? { rawValue }
}

public struct Photo {
    let source: CGImageSource
    let index: Int
    let orientation: Int32
    public let format: Format
    public let width: Int
    public let height: Int
    public let bytes: Int
    public let url: URL

    public init(_ url: URL) throws {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
            let type = CGImageSourceGetType(src) as String?, CGImageSourceGetCount(src) > 0
        else { throw Failure.invalid }
        guard let kind = Format.available.first(where: { $0.uti == type || (type == "public.heif" && $0 == .heic) }),
            CGImageSourceGetCount(src) == 1 || kind == .heic
        else { throw Failure.unsupported }
        let i = CGImageSourceGetPrimaryImageIndex(src)
        guard let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any],
            let w = props[kCGImagePropertyPixelWidth] as? Int,
            let h = props[kCGImagePropertyPixelHeight] as? Int, w > 0, h > 0
        else { throw Failure.invalid }
        let o = props[kCGImagePropertyOrientation] as? Int32 ?? 1
        orientation = o
        width = o >= 5 ? h : w
        height = o >= 5 ? w : h
        bytes = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        self.url = url
        format = kind
        source = src
        index = i
    }

    public func dimensions(_ percent: Int) -> (Int, Int) {
        func scale(_ n: Int) -> Int { max(1, Int((Double(n) * Double(percent) / 100).rounded())) }
        return (scale(width), scale(height))
    }

    public func preview() -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(
            source, index,
            [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 160,
                kCGImageSourceCreateThumbnailWithTransform: true,
            ] as CFDictionary)
    }

    private static let context = CIContext(options: [.cacheIntermediates: false])

    private func render(_ target: Format, _ percent: Int) throws -> CGImage {
        guard let cg = CGImageSourceCreateImageAtIndex(source, index, nil),
            CGImageSourceGetStatusAtIndex(source, index) == .statusComplete
        else { throw Failure.invalid }
        let flatten = target == .jpg && ![.none, .noneSkipFirst, .noneSkipLast].contains(cg.alphaInfo)
        if orientation == 1 && percent == 100 && !flatten { return cg }
        let (w, h) = dimensions(percent)
        var ci = CIImage(cgImage: cg).oriented(forExifOrientation: orientation)
        if percent != 100 {
            let sy = Double(h) / Double(height)
            ci = ci.clampedToExtent().applyingFilter(
                "CILanczosScaleTransform",
                parameters: [
                    kCIInputScaleKey: sy, kCIInputAspectRatioKey: Double(w) / Double(width) / sy,
                ])
        }
        if flatten { ci = ci.composited(over: CIImage(color: .white)) }
        let space = cg.colorSpace?.model == .rgb ? cg.colorSpace! : CGColorSpace(name: CGColorSpace.sRGB)!
        guard
            let output = Self.context.createCGImage(
                ci, from: CGRect(x: 0, y: 0, width: w, height: h),
                format: cg.bitsPerComponent > 8 ? .RGBA16 : .RGBA8, colorSpace: space)
        else { throw Failure.encode }
        return output
    }

    public func export(_ options: Options, to folder: URL) throws -> URL {
        guard (1...100).contains(options.percent), (1...100).contains(options.quality ?? 90) else {
            throw Failure.range
        }
        let target = options.format ?? format
        let compress = options.quality != nil && options.percent == 100 && target == format
        let image = try render(target, options.percent)
        var settings: [CFString: Any] = [:]
        if target.lossy {
            settings[kCGImageDestinationLossyCompressionQuality] = Double(options.quality ?? 90) / 100
        } else if target == .tiff {
            settings[kCGImagePropertyTIFFDictionary] = [kCGImagePropertyTIFFCompression: 5]
        } else {
            settings[kCGImagePropertyPNGDictionary] = [kCGImagePropertyPNGCompressionFilter: 0xF8]
        }
        // Encode fresh pixels without copying EXIF, GPS, IPTC or XMP from the source.
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, target.uti as CFString, 1, nil) else {
            throw Failure.encode
        }
        CGImageDestinationAddImage(destination, image, settings as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw Failure.encode }
        if compress && data.length >= bytes { throw Failure.unchanged }

        var stem = url.deletingPathExtension().lastPathComponent
        if options.percent != 100 {
            stem += "-\(options.percent)%"
        } else if compress {
            stem += "-compressed"
        } else if target == format {
            stem += "-copy"
        }
        var n = 1
        while true {
            let name = stem + (n == 1 ? "" : " \(n)") + "." + target.rawValue
            let result = folder.appendingPathComponent(name)
            do {
                try data.write(to: result, options: .withoutOverwriting)
                return result
            } catch CocoaError.fileWriteFileExists { n += 1 }
        }
    }
}
