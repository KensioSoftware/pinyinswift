# pinyinswift

Hanzi → pinyin conversion in Swift, ported from
[pinyinjs](https://github.com/KensioSoftware/pinyinjs). It runs on device with
no JavaScript engine, and reads the same dictionary data as pinyinjs.

Documentation will live at [pinyinswift.dev](https://pinyinswift.dev).

## Status

The port has started. The syllable and tone layer is done, and it passes its
conformance suites (`writeSyllable-*`, `readSyllable*`, `stripToneMarks`,
`toneFromMarks` and `splitSyllables`). Conversion, script conversion,
transcriptions, numerals, matching, checking and candidates are still to come.

```swift
import PinyinSwift

readSyllable("jiù")                        // j + iou, tone 4
writeSyllable(readSyllable("lv3")!)        // "lǚ"
splitSyllables("Xī'ānshì")                 // ["Xī", "ān", "shì"]
stripToneMarks("nǚ")                       // "nü"
```

## Installing

Add the package with Swift Package Manager.

```swift
.package(url: "https://github.com/KensioSoftware/pinyinswift", branch: "main")
```

```swift
.product(name: "PinyinSwift", package: "pinyinswift")
```

It needs iOS 17, macOS 14, tvOS 17, watchOS 10 or visionOS 1, and Swift 6.

## How it follows pinyinjs

pinyinswift pins one pinyinjs version in [`pinyinjs.json`](pinyinjs.json).
It is currently **pinyinjs 1.11.8**. The data files and the conformance file
both come from that version.

Each pinyinjs release publishes `conformance.json` (see pinyinjs's
[`docs/conformance`](https://github.com/KensioSoftware/pinyinjs/tree/main/docs/conformance)).
It records what pinyinjs's public API returns for about 140,000 inputs, in 42
suites. **Parity means passing every suite of the pinned version's file.** The
file records behaviour. Where pinyinjs reads a word wrong, so does the file, and
so should pinyinswift. A fix lands in pinyinjs first, and reaches this package
when the pin moves and the newly failing cases are ported.

Release 1.11.8 predates the conformance file, so `pinyinjs.json` also
names the pinyinjs commit that writes it
([KensioSoftware/pinyinjs#316](https://github.com/KensioSoftware/pinyinjs/pull/316)).
That commit's data is 1.11.8's with a `format` field added to `manifest.json`.
Once a release carries the assets, the pin drops the commit and takes them from
the release.

The code mirrors pinyinjs's runtime modules, one directory each under
`Sources/PinyinSwift` (`decode`, `dictionary`, `format`, `grade`, `numerals`,
`orthography`, `script`, `search`, `syllable`, `tone` and `transcription`).
pinyinjs's command line, its data build and its accuracy scoring are not
ported. Public names follow pinyinjs's, so `readSyllable` in a conformance
suite is `readSyllable` here.

## Text and offsets

Positions in pinyinjs's outputs (the `at` and `length` of segments, checked
syllables and `match` ranges) count Unicode code points. 𠮷 counts as one. In
Swift a position is an index into `unicodeScalars`, so the two libraries report
the same numbers.

Inside, pinyinjs works on JavaScript strings, which index UTF-16 code units and
compare unit by unit. Swift's `String` counts grapheme clusters, and its `==`
treats canonically equivalent strings as equal. The port cuts strings at UTF-16
offsets where pinyinjs does (when it splits a run of pinyin into syllables, for
example). The dictionary reader (still to come) has to compare keys by UTF-16
unit, matching the order of the `.keys` files. The conformance tests compare
strings by Unicode scalar, which tells `ǎ` apart from `a` followed by a
combining caron.

## Data

The package bundles the `core` and `standard` tiers (about 1.6 MB) and the
script tables. The `full` tier (9.4 MB) stays out of the bundle, and an app
that wants it ships the files itself.

[`scripts/fetch-data.sh`](scripts/fetch-data.sh) copies the pinned version's
files into `Sources/PinyinSwift/Resources/data`, and the full tier and the
conformance file into `.pinyinjs/` for the tests. It refuses data whose
`manifest.json` states a format other than the one this package reads.

```bash
scripts/fetch-data.sh                          # the pinned version
scripts/fetch-data.sh --checkout ../pinyinjs   # a local pinyinjs checkout
scripts/fetch-data.sh --bundle-full            # also bundle the full tier
```

Building pinyinjs at the pinned commit needs Node 22+ and pnpm.

## Tests

```bash
scripts/fetch-data.sh
swift test
```

The conformance test runs every ported suite and fails on any case that
differs. The suites not ported yet show as one skipped test, with their names.

## Licence

The code is Apache-2.0 (see [LICENSE](LICENSE)). The data files are CC BY-SA
4.0, because they are derived in part from CC-CEDICT, and the Taiwan Ministry of
Education dictionaries they draw on require attribution. [NOTICE](NOTICE) lists
every source and its terms. An app that ships the data has to carry them too.
