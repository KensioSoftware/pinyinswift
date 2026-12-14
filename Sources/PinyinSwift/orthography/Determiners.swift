// The port of pinyinjs's src/orthography/determiners.ts: 各, 每, 某, 本 and 该
// before the noun or measure word they point at, and 这, 那 and 哪 joined to
// 点儿 and 会儿.
//
// GB/T 16159-2012 6.1.4.3 writes 各国 `gè guó`, 每年 `měi nián`, 某人 `mǒu
// rén` and 本市 `běn shì`. The dictionary holds each as a word, tagged a
// pronoun or a noun like the words that are written solid (各自, 本来).

/// What follows 各, 每 and 某 in a word that is written solid.
///
/// 各自 and 各个 are pronouns, 各别 and 各色 adjectives, and 各式 is half of
/// 各式各样. 每每 and 每当 are an adverb and a conjunction. 某些 and 某某 are
/// pronouns. Any other two-character word that opens with one of the three is
/// the determiner and a noun or measure word.
private let solidAfter: [String: Set<String>] = [
    "各": Set(toCharacters("自个個别別色式")),
    "每": Set(toCharacters("每当當逢况況")),
    "某": Set(toCharacters("些某")),
]

/// The nouns 该 points at.
private let pointedAtByGai = Set(toCharacters("市省县縣区區镇鎮村校厂廠院所店站局部处處社刊报報书書"))

/// What follows 本 and 该 where they point at something.
///
/// 本 opens far more words than it points with (本来, 本身, 本质, 本领), and
/// 该 is a verb as often as a determiner, so the nouns are listed. They are
/// the places, bodies, publications and periods an official text calls *this*
/// or *the said*.
private let pointedAt: [String: Set<String>] = [
    "本": Set(
        toCharacters("市省县縣区區镇鎮乡鄉村校厂廠院所店站局部处處社台臺刊报報书書文章节節届屆次周週")
    ),
    "该": pointedAtByGai,
    "該": pointedAtByGai,
]

/// Whether a two-character word is a determiner and what it points at.
private func isDetermined(_ word: DecodedWord) -> Bool {
    let characters = toCharacters(word.text)
    let determiner = characters[js: 0] ?? ""
    let pointed = characters[js: 1] ?? ""
    if characters.count > 2 || word.isProperNoun || word.reading.count != 2 {
        return false
    }
    guard let solid = solidAfter[determiner] else {
        return pointedAt[determiner]?.contains(pointed) ?? false
    }
    return !pointed.isEmpty && !solid.contains(pointed)
}

/// 各国 is `gè guó` and 每年 `měi nián`: a determiner is written apart from the
/// noun or measure word after it.
let determiners = GroupingRule(
    name: "determiners",
    apply: { words, _, _ in
        words.flatMap { word -> [DecodedWord] in
            guard isDetermined(word), let split = splitAt(word, 1) else {
                return [word]
            }
            return [split.0, split.1]
        }
    }
)

/// The demonstratives, in both scripts.
private let demonstratives: Set<String> = Set(toCharacters("这那哪這"))

/// The words a demonstrative is joined to where the decode left them apart.
///
/// 6.1.4.2 lists 点儿, 般, 边, 时 and 会儿. 这般, 这边 and 那时 are dictionary
/// words already.
private let joinedTails: Set<String> = ["点儿", "點兒", "会儿", "會兒"]

/// 这点儿 is `zhèdiǎnr` and 那会儿 `nàhuìr`.
let demonstrativeTails = GroupingRule(
    name: "demonstrative-tails",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        for word in words {
            if let head = grouped.last,
                demonstratives.contains(head.text),
                joinedTails.contains(word.text),
                word.separator == nil
            {
                grouped[grouped.count - 1] = join(head, word)
                continue
            }
            grouped.append(word)
        }
        return grouped
    }
)
