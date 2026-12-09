import Foundation
import Testing

@testable import PinyinSwift

@Suite("Bundled data")
struct DataTests {
    @Test("The bundled manifest states the supported data format")
    func bundledFormat() throws {
        let manifest = try DataManifest.read(in: BundledData.directory)
        #expect(manifest.format == supportedDataFormat)
    }

    @Test("The core and standard tiers are bundled", arguments: [Tier.core, .standard])
    func bundledTiers(_ tier: Tier) {
        #expect(tier.isBundled)
        for suffix in ["keys", "entries", "freq"] {
            let url = BundledData.directory.appendingPathComponent("\(tier.rawValue).\(suffix)")
            #expect(FileManager.default.fileExists(atPath: url.path), "\(url.lastPathComponent)")
        }
    }

    @Test("A manifest with another format is refused")
    func refusesOtherFormats() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let format = supportedDataFormat + Int.random(in: 1...100)
        try Data(#"{"format":\#(format)}"#.utf8)
            .write(to: directory.appendingPathComponent("manifest.json"))

        #expect(throws: DataError.unsupportedFormat(format)) {
            try DataManifest.read(in: directory)
        }
    }
}
