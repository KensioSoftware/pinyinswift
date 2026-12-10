// The port of pinyinjs's src/dictionary/entry-lines.ts.

/// The entry blob read as lines and columns, and nothing above that.
///
/// The blob stays as the UTF-8 bytes it was read as. Loading scans it for line
/// starts, and a line is decoded only when it is asked for.
struct EntryLines: Sendable {
    private let bytes: [UInt8]
    private let lineStarts: [UInt32]

    private static let line = UInt8(ascii: "\n")
    private static let column = UInt8(ascii: "\t")

    init(bytes: [UInt8]) {
        self.bytes = bytes
        var starts: [UInt32] = [0]
        for (at, byte) in bytes.enumerated() where byte == Self.line {
            starts.append(UInt32(at + 1))
        }
        starts.append(UInt32(bytes.count + 1))
        lineStarts = starts
    }

    /// The bounds of the line at a position, without its separator.
    private func bounds(_ at: Int) -> Range<Int>? {
        guard at >= 0, at + 1 < lineStarts.count else {
            return nil
        }
        return Int(lineStarts[at])..<(Int(lineStarts[at + 1]) - 1)
    }

    /// The columns of the line at a position.
    func columnsAt(_ at: Int) -> [String] {
        guard let range = bounds(at) else {
            return []
        }
        return bytes[range]
            .split(separator: Self.column, omittingEmptySubsequences: false)
            .map { String(decoding: $0, as: UTF8.self) }
    }

    /// The reading column of a line, without splitting the rest of it.
    func readingColumnAt(_ at: Int) -> String {
        guard let range = bounds(at) else {
            return ""
        }
        let end = bytes[range].firstIndex(of: Self.column) ?? range.upperBound
        return String(decoding: bytes[range.lowerBound..<end], as: UTF8.self)
    }

    /// The reading column of a line as UTF-8 bytes, without decoding it.
    func readingColumnBytes(_ at: Int) -> ArraySlice<UInt8> {
        guard let range = bounds(at) else {
            return []
        }
        let end = bytes[range].firstIndex(of: Self.column) ?? range.upperBound
        return bytes[range.lowerBound..<end]
    }
}
