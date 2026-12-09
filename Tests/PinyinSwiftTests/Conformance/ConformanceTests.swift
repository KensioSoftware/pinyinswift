import Foundation
import Testing

@testable import PinyinSwift

/// Runs every suite of the pinned pinyinjs version's conformance file against
/// the Swift port.
///
/// A suite with a runner in ``ConformanceRunners`` must reproduce every case's
/// output. The suites in ``ConformanceRunners/excluded`` cover features left
/// out on purpose, and one test reports them by name as skipped. The other
/// suites without a runner are not ported yet, and another test reports them
/// together as skipped. (Swift Testing cancels a test with all of its
/// arguments, so a skip inside the parameterized test would skip every suite.)
@Suite("Conformance")
struct ConformanceTests {
    /// How many differing cases a failing suite reports one by one.
    static let reportedDifferences = 10

    static var suiteNames: [String] {
        (try? ConformanceFile.shared.get().suites.map(\.name)) ?? []
    }

    /// The ported suites whose dictionary tier can be loaded.
    static var portedSuiteNames: [String] {
        suites.filter {
            ConformanceRunners.bySuite[$0.name] != nil && TestDictionaries.hasTier($0.tier)
        }
        .map(\.name)
    }

    static var suites: [ConformanceSuite] {
        (try? ConformanceFile.shared.get().suites) ?? []
    }

    @Test("The conformance file is the pinned version's")
    func fileMatchesPin() throws {
        let file = try ConformanceFile.shared.get()
        let pin = try JSONDecoder().decode(
            Pin.self,
            from: Data(
                contentsOf: ConformanceFile.repositoryRoot.appendingPathComponent("pinyinjs.json"))
        )
        #expect(file.format == ConformanceFile.supportedFormat)
        #expect(file.pinyinjs == pin.version)
        #expect(file.dataFormat == supportedDataFormat)
        #expect(file.offsets == "code-points")
        let unknown = Set(ConformanceRunners.bySuite.keys).subtracting(file.suites.map(\.name))
        #expect(unknown.isEmpty, "runners for suites the file lacks: \(unknown.sorted())")
        let stale = ConformanceRunners.excluded.subtracting(file.suites.map(\.name))
        #expect(stale.isEmpty, "excluded suites the file lacks: \(stale.sorted())")
        let both = ConformanceRunners.excluded.intersection(ConformanceRunners.bySuite.keys)
        #expect(both.isEmpty, "suites both excluded and ported: \(both.sorted())")
    }

    @Test("Unported suites")
    func unportedSuites() throws {
        let unported = Self.suiteNames.filter {
            ConformanceRunners.bySuite[$0] == nil && !ConformanceRunners.excluded.contains($0)
        }
        if !unported.isEmpty {
            try skip("\(unported.count) suites not ported yet: \(unported.joined(separator: ", "))")
        }
    }

    /// The suites of features pinyinswift leaves out on purpose. They are
    /// never ported, so they are reported apart from the unported ones.
    @Test("Excluded suites")
    func excludedSuites() throws {
        let excluded = Self.suiteNames.filter { ConformanceRunners.excluded.contains($0) }
        if !excluded.isEmpty {
            try skip(
                "\(excluded.count) suites left out of pinyinswift: "
                    + excluded.joined(separator: ", "))
        }
    }

    /// The ported suites need the dictionary tier they name. `full` is not
    /// bundled, and `scripts/fetch-data.sh` writes it to `.pinyinjs/data`.
    @Test("Ported suites whose tier is missing")
    func suitesWithoutData() throws {
        let missing = Self.suites.filter {
            ConformanceRunners.bySuite[$0.name] != nil && !TestDictionaries.hasTier($0.tier)
        }
        if !missing.isEmpty {
            let tiers = Set(missing.compactMap(\.tier)).sorted().joined(separator: ", ")
            try skip(
                "\(missing.count) suites need the \(tiers) tier, which is not in "
                    + "\(TestDictionaries.dataDirectory.path). Run scripts/fetch-data.sh to fetch it: "
                    + missing.map(\.name).joined(separator: ", ")
            )
        }
    }

    @Test("Suite", arguments: portedSuiteNames)
    func suite(_ name: String) throws {
        let file = try ConformanceFile.shared.get()
        let suite = try #require(file.suites.first { $0.name == name })
        let run = try #require(ConformanceRunners.bySuite[name])
        let dictionary = try suite.tier.map { try TestDictionaries.dictionary($0) }

        var differences = 0
        for (index, testCase) in suite.cases.enumerated() {
            let actual: JSONValue
            do {
                actual = try run(testCase.args, dictionary)
            } catch {
                differences += 1
                if differences <= Self.reportedDifferences {
                    Issue.record("case \(index) \(JSONValue.array(testCase.args)) threw \(error)")
                }
                continue
            }
            if actual != testCase.output {
                differences += 1
                if differences <= Self.reportedDifferences {
                    Issue.record(
                        """
                        case \(index) \(JSONValue.array(testCase.args))
                          expected \(testCase.output)
                          actual   \(actual)
                        """
                    )
                }
            }
        }
        #expect(differences == 0, "\(differences) of \(suite.cases.count) cases of \(name) differ")
    }

    /// Report the running test as skipped.
    ///
    /// Swift Testing before 6.3 cannot skip a test once it has started, so
    /// there the reason is printed and the test passes.
    private func skip(_ reason: String) throws {
        #if compiler(>=6.3)
            try Test.cancel(Comment(rawValue: reason))
        #else
            print("skipped: \(reason)")
        #endif
    }

    private struct Pin: Decodable {
        let version: String
    }
}
