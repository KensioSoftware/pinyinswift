// The port of pinyinjs's src/orthography/name-parts.ts.

/// The parts of a proper name are written apart: 齐白石 is `Qí Báishí`.
///
/// GB/T 16159 5.1 writes 姓 apart from 名 and a proper noun apart from its
/// generic, each part capitalised. The boundaries are CC-CEDICT's own
/// capitalisation, and every stated boundary is cut. A tag is still required,
/// or an untagged name that `isDividedName` recognises. `nameParts` writes the
/// one-character parts of a longer name.
let namePartsRule = GroupingRule(
    name: "name-parts",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            let boundaries = dictionary.lookup(word.text)?.nameBoundaries ?? []
            if boundaries.isEmpty || !word.isProperNoun {
                return [word]
            }
            if !isDividedName(word, boundaries) {
                return [word]
            }
            // Every part is a proper noun in its own right, so each takes a
            // capital: `Qí Báishí`, `Běijīng Dàxué`.
            return nameParts(word, boundaries, dictionary).map { part in
                var proper = part
                proper.isProperNoun = true
                return proper
            }
        }
    }
)
