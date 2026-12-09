// The port of pinyinjs's src/orthography/idioms.ts.

/// The 成语 hyphen, from the list, since no rule reaches it.
///
/// GB/T 16159 6.3.2 hyphenates a four-syllable 成语 that can be read as two
/// disyllables and writes the rest solid. The list is the rule's whole
/// evidence; an idiom not on it stays solid.
let idiomHyphens = GroupingRule(
    name: "idiom-hyphens",
    apply: { words, _, _ in
        words.flatMap { word in
            hyphenatedIdiomForms.contains(word.text) ? hyphenate(word, 2) : [word]
        }
    }
)
