// The port of pinyinjs's src/search/reverse-index-passes.ts.

/// Which pass a build is on.
enum ReverseIndexPass: Sendable {
    case counting
    case ordering
    case filling
    case ranking
    case done
}

/// What share of the build each pass is worth, for
/// ``ReverseIndexBuild/progress``.
private let countingShare = 0.45
private let fillingShare = 0.45
private let rankingShare = 0.1

/// How much of the build is done, from 0 to 1.
///
/// The counting and filling passes walk dictionary positions and the ranking
/// pass walks reading groups, so each reports against its own count.
func progressOf(_ pass: ReverseIndexPass, _ at: Int, _ positions: Int, _ groups: Int) -> Double {
    let size = Double(max(1, positions))
    switch pass {
    case .counting:
        return (countingShare * Double(at)) / size
    case .ordering:
        return countingShare
    case .filling:
        return countingShare + (fillingShare * Double(at)) / size
    case .ranking:
        return countingShare + fillingShare + (rankingShare * Double(at)) / Double(max(1, groups))
    case .done:
        return 1
    }
}
