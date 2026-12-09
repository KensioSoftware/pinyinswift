import Foundation

/// The conformance file of the pinned pinyinjs version.
///
/// pinyinjs's `docs/conformance/README.md` describes the layout.
/// `scripts/fetch-data.sh` writes the file to `.pinyinjs/conformance.json`.
/// The `PINYINSWIFT_CONFORMANCE` environment variable points the tests at
/// another copy.
struct ConformanceFile: Decodable, Sendable {
    /// The layout version this harness reads.
    static let supportedFormat = 1

    let format: Int
    let pinyinjs: String
    let dataFormat: Int
    let offsets: String
    let suites: [ConformanceSuite]

    /// The file at the default location, read once.
    static let shared: Result<ConformanceFile, ConformanceFileError> = load()

    static var location: URL {
        if let path = ProcessInfo.processInfo.environment["PINYINSWIFT_CONFORMANCE"] {
            return URL(fileURLWithPath: path)
        }
        return repositoryRoot.appendingPathComponent(".pinyinjs/conformance.json")
    }

    /// The repository this file is checked out in, found from the path the
    /// compiler recorded for it.
    static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // Conformance
            .deletingLastPathComponent()  // PinyinSwiftTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()
    }

    private static func load() -> Result<ConformanceFile, ConformanceFileError> {
        let url = location
        guard let data = try? Data(contentsOf: url) else {
            return .failure(.missing(url))
        }
        do {
            return .success(try JSONDecoder().decode(ConformanceFile.self, from: data))
        } catch {
            return .failure(.unreadable(url, String(describing: error)))
        }
    }
}

struct ConformanceSuite: Decodable, Sendable {
    /// The suite's name, unique within the file, such as `convert-core`.
    let name: String
    /// The JavaScript expression each case evaluated, such as
    /// `writeSyllable(args[0], "marks")`.
    let call: String
    /// The dictionary tier the call used, or `nil` for a call that takes no
    /// dictionary.
    let tier: String?
    let cases: [ConformanceCase]
}

struct ConformanceCase: Decodable, Sendable {
    /// The call's arguments after any dictionary, script tables or reverse
    /// index.
    let args: [JSONValue]
    let output: JSONValue
}

enum ConformanceFileError: Error, CustomStringConvertible {
    case missing(URL)
    case unreadable(URL, String)

    var description: String {
        switch self {
        case .missing(let url):
            "No conformance file at \(url.path). Run scripts/fetch-data.sh to fetch it."
        case .unreadable(let url, let reason):
            "Cannot read the conformance file at \(url.path): \(reason)"
        }
    }
}
