import CryptoKit
import Foundation

// Reject releases signed by a different key than the one shipped in the app.
enum VerificationError: Error {
    case invalidSignature
}

let paths = CommandLine.arguments.dropFirst().map { URL(fileURLWithPath: $0) }
let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: paths[0]), format: nil)
let feed = try Data(contentsOf: paths[1])
let archive = try Data(contentsOf: paths[2], options: .mappedIfSafe)
let xml = try XMLDocument(data: feed)
guard let encoded = (info as? [String: Any])?["SUPublicEDKey"] as? String,
    let bytes = Data(base64Encoded: encoded),
    let start = feed.range(of: Data("<!-- sparkle-signatures:".utf8))?.lowerBound,
    let signature = String(decoding: feed[start...], as: UTF8.self).split(separator: "\n")
        .first(where: { $0.hasPrefix("edSignature: ") }),
    let feedSignature = Data(base64Encoded: String(signature.dropFirst("edSignature: ".count))),
    let enclosure = try xml.nodes(forXPath: "/rss/channel/item/enclosure").first as? XMLElement,
    let value = enclosure.attribute(forName: "sparkle:edSignature")?.stringValue,
    let archiveSignature = Data(base64Encoded: value),
    enclosure.attribute(forName: "length")?.stringValue == String(archive.count)
else { throw VerificationError.invalidSignature }
let key = try Curve25519.Signing.PublicKey(rawRepresentation: bytes)
guard key.isValidSignature(feedSignature, for: feed.prefix(start)),
    key.isValidSignature(archiveSignature, for: archive)
else { throw VerificationError.invalidSignature }
print("Verified feed and disk image against the embedded public key.")
