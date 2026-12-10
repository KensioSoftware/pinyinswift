# Changelog

Each release is tagged with its bare version number (`0.1.0`, without a `v`).
The release workflow takes the notes for a tag's GitHub Release from the
section here whose heading is that version.

## 0.1.0

The first release. It ports pinyinjs 1.12.0 and bundles that release's `core`
and `standard` data tiers and script tables. Every ported function passes its
pinyinjs conformance suite.

Ported:

- syllables and tones (`readSyllable`, `writeSyllable`, `splitSyllables`,
  `stripToneMarks` and `toneFromMarks`)
- the dictionary, `segment`, `convert` and `convertGreedily`
- script conversion (`toScript` and `toScriptPieces`)
- the decoder (the lattice, the Viterbi search and the edge rules), whose types
  stay `internal` behind `convert`
- the transcriptions (Bopomofo, Wade-Giles, Yale, Gwoyeu Romatzyh and IPA),
  `toTranscription` and `convertToWadeGiles`
- the numerals (`numeralHanzi`, `readNumeral`, `readNumeralHanzi`,
  `percentHanzi`, `fractionHanzi` and `cardinalHanzi`)
- search (`match`, `candidates`, `homophonesOf`, `ReverseIndex`, `readingKey`
  and `foldReading`) and grading (`check`)

Left out on purpose (the README's Scope section gives the reasons):

- `slug`
- `convertToHtml`
- the data build and the source parsers
- the command line and the accuracy tooling

It needs iOS 17, macOS 14, tvOS 17, watchOS 10 or visionOS 1, and Swift 6.

The code is Apache-2.0. The bundled data is CC BY-SA 4.0, and NOTICE lists the
terms of each source it derives from.
