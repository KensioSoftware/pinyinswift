# pinyinswift

Hanzi → pinyin conversion in Swift, ported from
[pinyinjs](https://github.com/KensioSoftware/pinyinjs). It runs on device with
no JavaScript engine, and reads the same dictionary data as pinyinjs.

Documentation will live at [pinyinswift.dev](https://pinyinswift.dev).

## Status

The syllable and tone layer, the dictionary, segmentation, conversion, script
conversion, the transcriptions, the numerals, search and grading are ported,
and pass their conformance suites (`writeSyllable-*`, `readSyllable*`,
`stripToneMarks`, `toneFromMarks`, `splitSyllables`, `convert*`,
`convertGreedily`, `segment`, `toScript`, `toScript-words`, `toScriptPieces`,
the `write` and `read` suites of the five transcriptions, `toTranscription`,
`convertToWadeGiles`, `numeralHanzi`, `readNumeral`, `percentHanzi`,
`fractionHanzi`, `match`, `check`, `candidates` and `homophonesOf`).
[Scope](#scope) lists what is left out.

```swift
import PinyinSwift

let dictionary = try PinyinDictionary(tier: .standard)
dictionary.convert("我们去银行。")                 // "Wǒmen qù yínháng."
dictionary.convert("你好", options: ConvertOptions(notation: .numbers))
                                                  // "ni3 hao3"
dictionary.segment("你好")                         // 你 at 0, 好 at 1

let hint = try ReadingHint(word: "太长", reading: "tài cháng")
dictionary.convert("这篇文章不太长。", options: ConvertOptions(readings: [hint]))
                                                  // "Zhè piān wénzhāng bù tài cháng."

let tables = try ScriptTables()
dictionary.toScript("我的头发", tables: tables, options: ScriptOptions(to: .zhHant))
                                                  // "我的頭髮"
dictionary.toScript("出发", tables: tables, options: ScriptOptions(to: .zhHant))
                                                  // "出發"
dictionary.toScript("面包里", tables: tables, options: ScriptOptions(to: .zhHantHK))
                                                  // "麪包裏"
dictionary.toScript("乾隆皇帝", tables: tables)    // "乾隆皇帝" (乾 read qián)

dictionary.toTranscription("你好", system: .bopomofo)
                                                  // "ㄋㄧˇ ㄏㄠˇ"
dictionary.convertToWadeGiles("我们去银行。")       // "Wo³-mên⁵ ch'ü⁴ yin²-hang²."
dictionary.convertToWadeGiles("我们去银行。", options: ConvertOptions(notation: .plain))
                                                  // "Wo-mên ch'ü yin-hang."
dictionary.convertInline("- 零 zero\n- 一 one")    // "- 零 (líng) zero\n- 一 (yī) one"

readSyllable("jiù")                        // j + iou, tone 4
writeSyllable(readSyllable("lv3")!)        // "lǚ"
splitSyllables("Xī'ānshì")                 // ["Xī", "ān", "shì"]
stripToneMarks("nǚ")                       // "nü"

let jiu = readSyllable("jiù")!
writeBopomofo(jiu)                         // "ㄐㄧㄡˋ"
writeWadeGiles(jiu)                        // "chiu⁴"
writeYale(jiu)                             // "jyòu"
writeGwoyeu(jiu)                           // "jiow"
writeIpa(jiu)                              // "tɕiou˥˩"
readWadeGiles("hsüeh²")                    // [x + üe, tone 2]

numeralHanzi(2026)                         // "两千零二十六"
numeralHanzi("2026", options: NumeralOptions(style: .digits))
                                           // "二〇二六"
numeralHanzi(2, options: NumeralOptions(counts: true))
                                           // "两"
percentHanzi(95)                           // "百分之九十五"
fractionHanzi(3, 4)                        // "四分之三"
readNumeral("110", options: NumeralOptions(style: .digits, yao: true))
                                           // yāo yāo líng

dictionary.match("bjdx", in: "北京大学")?.ranges  // [MatchRange(at: 0, length: 4)]
dictionary.check("bei3jing3", against: "北京").syllables.map(\.verdict)
                                                  // [.correct, .tone]

let index = ReverseIndex(dictionary)
index.candidates(for: "yinhang")                  // ["銀行", "银行", …]
index.homophones(of: "长城")                       // ["長城", …]
foldReading("Rèn'shí")                           // "renshi"
```

## Scope

pinyinswift ports the parts of pinyinjs that an app on an Apple platform calls.

These are ported:

- syllables and tones (`readSyllable`, `writeSyllable`, `splitSyllables`,
  `stripToneMarks` and `toneFromMarks`)
- the dictionary, `segment`, `convert` and `convertGreedily`
- script conversion (`toScript` and `toScriptPieces`)
- the decoder (the lattice, the Viterbi search and the edge rules), whose types
  stay `internal` behind `convert`
- the transcriptions (Bopomofo, Wade-Giles, Yale, Gwoyeu Romatzyh and IPA),
  `toTranscription` and `convertToWadeGiles`
- readings written in brackets after the Chinese in a mixed text
  (`convertInline`)
- the numerals (`numeralHanzi`, `readNumeral`, `readNumeralHanzi`,
  `percentHanzi`, `fractionHanzi` and `cardinalHanzi`)
- search (`match`, `candidates`, `homophonesOf`, `ReverseIndex`, `readingKey`
  and `foldReading`) and grading (`check`)

These are left out on purpose:

- `slug` makes URL path segments for a website. An app has no pages to name.
- `convertToHtml` writes `<ruby>` markup. A Swift app renders ruby text with
  Core Text or SwiftUI. A native helper for annotated text could come later.
- The data build (`mergeSources`, `buildWordCounts`, `buildScriptTables`,
  `BuildAssertion` and the source parsers). pinyinswift reads the files that a
  pinyinjs release publishes.
- The command line and the accuracy tooling. They serve pinyinjs's own
  development, and run under Node.

The conformance tests report the `slug` and `convertToHtml` suites as excluded.

## Installing

Add the package with Swift Package Manager.

```swift
.package(url: "https://github.com/KensioSoftware/pinyinswift", from: "0.1.0")
```

```swift
.product(name: "PinyinSwift", package: "pinyinswift")
```

It needs iOS 17, macOS 14, tvOS 17, watchOS 10 or visionOS 1, and Swift 6.

Releases are tagged with the bare version (`0.1.0`), and each one's
[GitHub Release](https://github.com/KensioSoftware/pinyinswift/releases) lists
what it changes. `from: "0.1.0"` accepts any version below 1.0.0. An app that
wants to stay on 0.1.x depends on `.upToNextMinor(from: "0.1.0")`.

## How it follows pinyinjs

pinyinswift pins one pinyinjs version in [`pinyinjs.json`](pinyinjs.json).
It is currently **pinyinjs 1.15.1**. The data files and the conformance file
both come from that version's GitHub Release.

Each pinyinjs release publishes `conformance.json` (see pinyinjs's
[`docs/conformance`](https://github.com/KensioSoftware/pinyinjs/tree/main/docs/conformance)).
It records what pinyinjs's public API returns for about 140,000 inputs, in 42
suites. **Parity means passing every suite of the pinned version's file.** The
file records behaviour. Where pinyinjs reads a word wrong, so does the file, and
so should pinyinswift. A fix lands in pinyinjs first, and reaches this package
when the pin moves and the newly failing cases are ported.

The code mirrors pinyinjs's runtime modules, one directory each under
`Sources/PinyinSwift` (`decode`, `dictionary`, `format`, `grade`, `numerals`,
`orthography`, `script`, `search`, `syllable`, `tone` and `transcription`).
[Scope](#scope) lists the modules left out. Public names follow pinyinjs's, so `readSyllable` in a conformance
suite is `readSyllable` here. The exceptions are names that would clash with
Swift or Foundation, and calls that take a dictionary, which are methods on it:

| pinyinjs | pinyinswift |
| --- | --- |
| `Dictionary`, `loadDictionary(source, tier)` | `PinyinDictionary(tier:)`, `PinyinDictionary(tier:directory:)` |
| `WordEntry` | `WordEntry` |
| `Locale` (`"zh-CN"`, `"zh-TW"`) | `ChineseLocale` (`.zhCN`, `.zhTW`) |
| `convert(dictionary, text, options)` | `dictionary.convert(text, options:)` |
| `convertGreedily(dictionary, text, options)` | `dictionary.convertGreedily(text, options:)` |
| `segment(dictionary, text)` | `dictionary.segment(text)` |
| `ConvertOptions` (an object of optional fields) | `ConvertOptions` (a struct whose fields start at pinyinjs's defaults) |
| `ReadingHints` (`{ word: reading }`, `{ word, reading }`, `{ at, reading }`) | `[ReadingHint]` (`ReadingHint(word:reading:)`, `ReadingHint(at:reading:)`) |
| `ToneNotation` `"none"` | `ToneNotation.plain` |
| `TonelessBu` (`"words"`, `"phrases"`, `"all"`, `"never"`) | `TonelessBu.words`, `.phrases`, `.all`, `.never` |
| `readScriptTables(text)`, `ScriptTables` | `ScriptTables()`, `ScriptTables(directory:)`, `ScriptTables(text:)` |
| `toScript(dictionary, tables, text, options)` | `dictionary.toScript(text, tables:, options:)` |
| `toScriptPieces(dictionary, tables, text, options)` | `dictionary.toScriptPieces(text, tables:, options:)` |
| `ScriptTarget` (`"zh-Hant-HK"`), `Script` (`"Hans"`), `Region` (`"HK"`) | `ScriptTarget.zhHantHK`, `Script.hans`, `Region.hk` |
| `convertCharacter(table, character, syllable)` | `table.convertCharacter(character, syllable)` |
| `toTranscription(convertPieces(dictionary, text, options), system.word, { capitals: system.capitals })` | `dictionary.toTranscription(text, system:, options:)` |
| `convertToWadeGiles(dictionary, text, options)` | `dictionary.convertToWadeGiles(text, options:)` |
| `convertInline(dictionary, text, options)` | `dictionary.convertInline(text, options:)` |
| `InlineOptions` (`ConvertOptions` fields beside `transcription`) | `InlineOptions` (`transcription`, and the `ConvertOptions` as `conversion`) |
| `TRANSCRIPTION_SYSTEMS`, `BOPOMOFO`, `WADE_GILES`, … | `transcriptionSystems`, `TranscriptionSystem.bopomofo`, `.wadeGiles`, … |
| `TranscriptionSystemName` (`"wade-giles"`) | `TranscriptionSystemName.wadeGiles` |
| `{ tones: "none" }`, `{ firstTone: "none" }` | `.plain`, as `ToneNotation.plain` |
| `match(dictionary, haystack, query)` | `dictionary.match(query, in: haystack)` |
| `check(dictionary, text, typed, options)` | `dictionary.check(typed, against: text, options:)` |
| `CheckOptions` (`ConvertOptions` fields beside `tones` and `spacing`) | `CheckOptions` (`tones`, `spacing`, and the `ConvertOptions` as `conversion`) |
| `ReverseIndex.of(dictionary)` | `ReverseIndex(dictionary)` |
| `ReverseIndex.building(dictionary)` | `ReverseIndexBuild(dictionary)` |
| `index.positionsFor(key)` | `index.positions(for: key)` |
| `candidates(index, query, options)` | `index.candidates(for: query, options:)` |
| `homophonesOf(index, word, options)` | `index.homophones(of: word, options:)` |
| `numeralHanzi(value, options)` (`value: string \| number`) | `numeralHanzi(value, options:)` (`value` a `String`, `Double` or `Int`) |
| `NumeralOptions` `zero` (`"〇"`, `"零"`) | `NumeralZero.circle`, `.ling` |
| `LARGEST_CARDINAL` | `largestCardinal` |
| `cardinalHanzi` throws a `RangeError` | `cardinalHanzi` throws `CardinalRangeError` |

## Text and offsets

Positions in pinyinjs's outputs (the `at` and `length` of segments, checked
syllables and `match` ranges) count Unicode code points. 𠮷 counts as one. In
Swift a position is an index into `unicodeScalars`, so the two libraries report
the same numbers.

Inside, pinyinjs works on JavaScript strings, which index UTF-16 code units and
compare unit by unit. Swift's `String` counts grapheme clusters, and its `==`
treats canonically equivalent strings as equal. The port cuts strings at UTF-16
offsets where pinyinjs does (when it splits a run of pinyin into syllables, for
example). The dictionary compares keys by UTF-16 code unit, which is the order
of the `.keys` files. The conformance tests compare
strings by Unicode scalar, which tells `ǎ` apart from `a` followed by a
combining caron.

## Data

The package bundles the `core` and `standard` tiers (about 1.6 MB) and the
script tables. The `full` tier (9.4 MB) stays out of the bundle, and an app
that wants it ships the files itself and loads them with
`PinyinDictionary(tier: .full, directory:)`.

Loading a tier reads its three files and scans them for separators, and
nothing more: each word's entry is decoded when a conversion first asks for it.
A `PinyinDictionary` is immutable and `Sendable`, so load each tier once and
share it. Loading checks `format` in `manifest.json`, and throws
`DataError.unsupportedFormat` for data this package does not read.

| Tier | Cold load | Memory |
| --- | --- | --- |
| `core` | 3 ms | 1.5 MB |
| `standard` | 6 ms | 3.5 MB |
| `full` | 26 ms | 19.5 MB |

Measured on an Apple M5 Max with a release build: the time to construct the
dictionary, and the growth in the process's physical footprint.

The script tables (`script.map`, 295 KB) load separately with
`ScriptTables()`. They are immutable and `Sendable` too. Loading them takes
about 11 ms cold and 7 ms warm, and grows the footprint by 4 to 6 MB, of which
about 1 MB stays with the instance. `toScript` converts a 117-character
paragraph in about 4.3 ms with the `standard` tier, most of it the same lattice
decode `convert` runs.

`candidates` and `homophones` read a `ReverseIndex`, which runs from reading
to word. It is derived from a loaded dictionary, and no data file holds it.
Like the dictionary, it is immutable and `Sendable`. Build one per tier, off
the main thread, and share it. `ReverseIndexBuild` builds it in steps, for a
caller that wants to report progress or check for cancellation between them.
`match` and `check` need no index.

| Tier | Build | Peak footprint growth | Index size |
| --- | --- | --- | --- |
| `core` | 2 ms | 0.9 MB | 0.1 MB |
| `standard` | 26 ms | 5.5 MB | 1.4 MB |
| `full` | 180 ms | 23 MB | 8.7 MB |

Measured on the same machine with a release build. The index size counts the
arrays the index keeps (the reading keys, the postings and the group starts).

[`scripts/fetch-data.sh`](scripts/fetch-data.sh) copies the pinned version's
files into `Sources/PinyinSwift/Resources/data`, and the full tier and the
conformance file into `.pinyinjs/` for the tests. It refuses data whose
`manifest.json` states a format other than the one this package reads.

```bash
scripts/fetch-data.sh                          # the pinned version
scripts/fetch-data.sh --checkout ../pinyinjs   # a local pinyinjs checkout
scripts/fetch-data.sh --bundle-full            # also bundle the full tier
```

Building pinyinjs from source (`--ref` or `--checkout`) needs Node 22+ and pnpm.

## Tests

```bash
scripts/fetch-data.sh
swift test
```

The conformance test runs every ported suite and fails on any case that
differs. The suites not ported yet show as one skipped test, with their names. The
excluded suites (see [Scope](#scope)) show as another.
The suites that run on the `full` tier read it from `.pinyinjs/data` (or the
directory `PINYINSWIFT_DATA` names), and show as one skipped test if it is
missing.

## Formatting and linting

```bash
swift format format --in-place --recursive Package.swift Sources Tests
swift format lint --strict --recursive Package.swift Sources Tests
swiftlint lint --strict
```

`swift format` comes with the Swift toolchain and reads `.swift-format`.
SwiftLint reads `.swiftlint.yml`. CI runs SwiftLint 0.65.1, and other versions
can report different findings.

## Releasing

The Release workflow tags a version and writes its GitHub Release. Start it
from the Actions tab, on main. It runs every CI check on main, then
[semantic-release](https://semantic-release.gitbook.io) works out the version
from the commit subjects since the last tag ([`.releaserc.yaml`](.releaserc.yaml)
holds the rules).

- `feat`, `fix`, `perf`, `refactor` and `build` release a patch. Commit a bump
  of the pinyinjs pin as `build:`, because it changes the bundled data.
- `docs`, `test`, `chore`, `ci` and `style` release nothing.
- A `revert:` commit whose body says `This reverts commit <hash>.` releases a
  patch.
- Ticking "Release a minor version" makes the release a minor, even when the
  commits alone would release nothing.
- A breaking change (`feat!:` or a `BREAKING CHANGE:` footer) stops the run.
  Majors are tagged by hand.

Pull requests merge as squashes, so each title becomes a commit subject. The
release notes list the subjects of the commits that release (`feat`, `fix`,
`perf`, `refactor`, `build` and those reverts). The PR title workflow checks
that every title is a conventional commit subject, and reruns when a title is
edited.

To release a major by hand, tag a commit on main and create its release:

```bash
git tag -a 1.0.0 -m 1.0.0
git push origin 1.0.0
gh release create 1.0.0 --verify-tag --generate-notes
```

The workflow counts from the latest tag, so it carries on from a hand-made one.
The release tooling lives in [`package.json`](package.json) and needs Node 24.
SwiftPM ignores it.

## Licence

The code is Apache-2.0 (see [LICENSE](LICENSE)). The data files are CC BY-SA
4.0, because they are derived in part from CC-CEDICT, and the Taiwan Ministry of
Education dictionaries they draw on require attribution. [NOTICE](NOTICE) lists
every source and its terms, and [LICENSES](LICENSES) holds the MIT and Unicode
notices it refers to. An app that ships the data has to carry them too.
