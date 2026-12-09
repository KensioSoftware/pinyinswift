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

    @Test("The full tier is not bundled, and loading it from the bundle says so")
    func fullIsNotBundled() {
        #expect(throws: DataError.tierNotBundled(.full)) {
            try PinyinDictionary(tier: .full)
        }
    }

    @Test("A dictionary loaded once can be shared between tasks")
    func sharedAcrossTasks() async throws {
        let dictionary = try PinyinDictionary(tier: .core)
        let texts = ["你好", "中国", "银行", "长大"]
        let converted = await withTaskGroup(of: String.self) { group in
            for text in texts {
                group.addTask { dictionary.convert(text) }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        #expect(converted.sorted() == texts.map { dictionary.convert($0) }.sorted())
    }
}

@Suite("Reading hints")
struct ReadingHintTests {
    @Test("A malformed hint throws when it is made")
    func malformed() {
        #expect(throws: ReadingHintError.noWord) { try ReadingHint(word: "", reading: "a") }
        #expect(throws: ReadingHintError.empty(subject: "长")) {
            try ReadingHint(word: "长", reading: " ")
        }
        #expect(throws: ReadingHintError.notPinyin(subject: "长", token: "xyz")) {
            try ReadingHint(word: "长", reading: "xyz")
        }
        #expect(throws: ReadingHintError.notAPosition(-1)) {
            try ReadingHint(at: -1, reading: "chang2")
        }
        #expect(
            throws: ReadingHintError.notOneSyllable(subject: "position 0", reading: "chang2 da4")
        ) {
            try ReadingHint(at: 0, reading: "chang2 da4")
        }
    }

    @Test("A syllable without a tone is read as neutral")
    func toneless() throws {
        let hint = try ReadingHint(word: "了", reading: "le")
        #expect(hint.reading.map(\.tone) == [.neutral])
    }
}
