// The port of pinyinjs's src/accuracy/align.ts.

/// A pair of indices matched between two sequences.
struct AlignedPair: Hashable, Sendable {
    let expected: Int
    let actual: Int
}

/// Match two sequences up by longest common subsequence.
///
/// Elements are compared by UTF-16 code unit, as JavaScript's `===` compares
/// strings.
///
/// A common prefix is paired off before the table is built, which leaves the
/// result unchanged: the walk below pairs equal heads at once. A correct
/// answer is all prefix and needs no table.
func alignSequences(_ expected: [String], _ actual: [String]) -> [AlignedPair] {
    var shared = 0
    while shared < expected.count, shared < actual.count,
        expected[shared].isIdentical(to: actual[shared])
    {
        shared += 1
    }
    let prefix = (0..<shared).map { AlignedPair(expected: $0, actual: $0) }
    if shared == 0 {
        return alignRemainders(expected, actual)
    }
    return prefix
        + alignRemainders(Array(expected[shared...]), Array(actual[shared...])).map {
            AlignedPair(expected: $0.expected + shared, actual: $0.actual + shared)
        }
}

/// The longest common subsequence alignment, by a suffix table.
private func alignRemainders(_ expected: [String], _ actual: [String]) -> [AlignedPair] {
    let rows = expected.count
    let columns = actual.count
    let width = columns + 1

    // Suffix table held flat: lengths[row * width + column] is the length of
    // the longest common subsequence of expected[row...] and actual[column...].
    var lengths = [UInt32](repeating: 0, count: (rows + 1) * width)
    func lengthAt(_ row: Int, _ column: Int) -> UInt32 {
        lengths[row * width + column]
    }

    for row in stride(from: rows - 1, through: 0, by: -1) {
        for column in stride(from: columns - 1, through: 0, by: -1) {
            lengths[row * width + column] =
                expected[row].isIdentical(to: actual[column])
                ? lengthAt(row + 1, column + 1) + 1
                : max(lengthAt(row + 1, column), lengthAt(row, column + 1))
        }
    }

    var pairs: [AlignedPair] = []
    var row = 0
    var column = 0
    while row < rows, column < columns {
        if expected[row].isIdentical(to: actual[column]) {
            pairs.append(AlignedPair(expected: row, actual: column))
            row += 1
            column += 1
        } else if lengthAt(row + 1, column) >= lengthAt(row, column + 1) {
            row += 1
        } else {
            column += 1
        }
    }
    return pairs
}
