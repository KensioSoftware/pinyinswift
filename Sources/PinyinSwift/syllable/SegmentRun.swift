// The port of pinyinjs's src/syllable/run-tables.ts and segment-run.ts.
//
// Positions in a run are UTF-16 offsets, as they are in pinyinjs.

/// How far ahead a reading looks for the end of a syllable, in UTF-16 units.
///
/// The longest spelling, `zhuang`, plus room for an r suffix, a tone digit,
/// the `u:` spelling of ü or a combining mark.
let longestSyllable = attestedSyllables.map(\.utf16.count).max()! + 4

/// What both passes over a run read once and then remember.
///
/// `marksBefore` counts the tone marks in front of every position, and
/// `isSeparableAt` says of every position whether a syllable starting there
/// would need an apostrophe before it.
private final class RunTables {
    let marksBefore: [Int]
    let isSeparableAt: [Bool]
    var syllables: [[UInt16]: Syllable?] = [:]
    var wellMarked: [[UInt16]: Bool] = [:]
    var attested: [[UInt16]: Bool] = [:]

    init(_ run: [UInt16]) {
        var marksBefore = [0]
        var isSeparableAt: [Bool] = []
        var marks = 0
        for unit in run {
            let character = String(decoding: [unit], as: UTF16.self)
            marks += countToneMarks(character)
            marksBefore.append(marks)
            isSeparableAt.append(isSeparableStart(character))
        }
        self.marksBefore = marksBefore
        self.isSeparableAt = isSeparableAt
    }

    /// Read a piece of the run as a syllable.
    func syllable(_ piece: [UInt16]) -> Syllable? {
        if let known = syllables[piece] {
            return known
        }
        let syllable = readSyllable(String(decoding: piece, as: UTF16.self))
        syllables[piece] = .some(syllable)
        return syllable
    }

    /// Whether a piece is a syllable of the language, setting the 儿化 suffix
    /// aside. `tia` reads as t + ia and is no syllable of Mandarin.
    func isAttested(_ piece: [UInt16], _ syllable: Syllable) -> Bool {
        if let known = attested[piece] {
            return known
        }
        var base = syllable
        base.erhua = false
        let isAttested = dictionarySyllables.contains(writeSyllableSpelling(base))
        attested[piece] = isAttested
        return isAttested
    }

    /// Whether a piece writes its tone mark where the orthography puts it.
    ///
    /// `xīa` reads as x + ia in the first tone, which pinyin writes `xiā`.
    func isWellMarked(_ piece: [UInt16], _ syllable: Syllable) -> Bool {
        if let known = wellMarked[piece] {
            return known
        }
        let spelling = String(decoding: piece, as: UTF16.self)
        let isWellMarked =
            countToneMarks(spelling) == 0
            || writeSyllable(syllable).isIdentical(to: normaliseUmlaut(spelling).nfc.lowercased())
        wellMarked[piece] = isWellMarked
        return isWellMarked
    }
}

/// A reading of a run and what it costs.
///
/// A syllable costs a point, and a syllable whose tone mark is out of place
/// costs another.
private struct Segmentation {
    let syllables: [[UInt16]]
    let cost: Int
}

/// Read a run as syllables as cheaply as it can be read, longest piece first.
///
/// With `isSeparated`, a/o/e may start only the first syllable, and every
/// syllable must be one Mandarin has. The second value says whether either
/// rule ever ruled a piece out. pinyinjs's `readRun` documents the search.
private func readRun(
    _ run: [UInt16],
    _ tables: RunTables,
    isSeparated: Bool
) -> (Segmentation?, Bool) {
    var readings = [Segmentation?](repeating: nil, count: run.count + 1)
    readings[run.count] = Segmentation(syllables: [], cost: 0)
    var wasConstrained = false

    for at in stride(from: run.count - 1, through: 0, by: -1) {
        var best: Segmentation?
        let furthest = min(run.count, at + longestSyllable)
        for end in stride(from: furthest, to: at, by: -1) {
            guard let rest = readings[end] else {
                continue
            }
            // A piece costs a point at least. Ties are pruned too, which
            // leaves them to the longer piece.
            if let best, rest.cost + 1 >= best.cost {
                continue
            }
            let marks = tables.marksBefore[end] - tables.marksBefore[at]
            if marks > 1 {
                continue
            }
            if isSeparated && end < run.count && tables.isSeparableAt[end] {
                wasConstrained = true
                continue
            }
            let piece = Array(run[at..<end])
            guard let syllable = tables.syllable(piece) else {
                continue
            }
            if isSeparated && !tables.isAttested(piece, syllable) {
                wasConstrained = true
                continue
            }
            let cost = rest.cost + (marks == 0 || tables.isWellMarked(piece, syllable) ? 1 : 2)
            if best == nil || cost < best!.cost {
                best = Segmentation(syllables: [piece] + rest.syllables, cost: cost)
            }
        }
        readings[at] = best
    }

    return (readings[0], wasConstrained)
}

/// Read a run of pinyin with no boundaries written in it as syllables.
///
/// The reading that keeps the apostrophe rule wins every tie. It gives way to
/// a reading that leaves fewer tone marks out of place. `xīan1` is `xī` +
/// `an1`, and the mark on `xī` says so.
func segmentRun(_ run: String) -> [String]? {
    let units = Array(run.utf16)
    let tables = RunTables(units)
    let (separated, wasConstrained) = readRun(units, tables, isSeparated: true)
    let chosen: Segmentation?
    if let separated, !wasConstrained {
        // Neither rule ruled a piece out, so both passes choose among the same
        // readings.
        chosen = separated
    } else {
        let (loose, _) = readRun(units, tables, isSeparated: false)
        if let separated {
            chosen = loose.map { $0.cost < separated.cost } == true ? loose : separated
        } else {
            chosen = loose
        }
    }
    return chosen?.syllables.map { String(decoding: $0, as: UTF16.self) }
}
