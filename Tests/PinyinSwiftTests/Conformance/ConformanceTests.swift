import Foundation
import Testing

@testable import PinyinSwift

/// Runs every suite of the pinned pinyinjs version's conformance file against
/// the Swift port.
///
/// A suite with a runner in ``ConformanceRunners`` must reproduce every case's
/// output. The suites without one are not ported yet, and one test reports
/// them together as skipped. (Swift Testing cancels a test with all of its
/// arguments, so a skip inside the parameterized test would skip every suite.)
@Suite("Conformance")
struct ConformanceTests {
    /// How many differing cases a failing suite reports one by one.
    static let reportedDifferences = 10

    static var suiteNames: [String] {
        (try? ConformanceFile.shared.get().suites.map(\.name)) ?? []
    }

    static var portedSuiteNames: [String] {
        suiteNames.filter { ConformanceRunners.bySuite[$0] != nil }
    }

    @Test("The conformance file is the pinned version's")
    func fileMatchesPin() throws {
        let file = try ConformanceFile.shared.get()
        let pin = try JSONDecoder().decode(
            Pin.self,
            from: Data(contentsOf: ConformanceFile.repositoryRoot.appendingPathComponent("pinyinjs.json"))
        )
        #expect(file.format == ConformanceFile.supportedFormat)
        #expect(file.pinyinjs == pin.version)
        #expect(file.dataFormat == supportedDataFormat)
        #expect(file.offsets == "code-points")
        let unknown = Set(ConformanceRunners.bySuite.keys).subtracting(file.suites.map(\.name))
        #expect(unknown.isEmpty, "runners for suites the file lacks: \(unknown.sorted())")
    }

    @Test("Unported suites")
    func unportedSuites() throws {
        let unported = Self.suiteNames.filter { ConformanceRunners.bySuite[$0] == nil }
        if !unported.isEmpty {
            try skip("\(unported.count) suites not ported yet: \(unported.joined(separator: ", "))")
        }
    }

    @Test("Suite", arguments: portedSuiteNames)
    func suite(_ name: String) throws {
        let file = try ConformanceFile.shared.get()
        let suite = try #require(file.suites.first { $0.name == name })
        let run = try #require(ConformanceRunners.bySuite[name])

        var differences = 0
        for (index, testCase) in suite.cases.enumerated() {
            let actual: JSONValue
            do {
                actual = try run(testCase.args)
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
