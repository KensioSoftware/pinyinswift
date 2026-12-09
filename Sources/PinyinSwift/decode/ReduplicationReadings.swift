// The port of pinyinjs's src/decode/reduplication-readings.ts: the verbs the
// reduplication rule reads, and the reading each takes.

/// The polyphones whose verbal reading is not their default.
///
/// A reduplicated character is a verb, and the verbal reading is the one it
/// wants. 卷 is in for its tail: its default is already `juǎn`, and 卷一卷 read
/// the second half `juàn` off 一卷.
///
/// Written out by hand because the dictionary has no tag per reading, and the
/// reduplicated words it holds are mostly literary (查查 `zhāzhā`), which would
/// be the wrong evidence.
let verbalReadings: [String: Syllable] = Dictionary(
    uniqueKeysWithValues: [
        ("数", "shǔ"),
        ("數", "shǔ"),
        ("凉", "liàng"),
        ("涼", "liàng"),
        ("种", "zhòng"),
        ("種", "zhòng"),
        ("教", "jiāo"),
        ("弹", "tán"),
        ("彈", "tán"),
        ("卷", "juǎn"),
        ("削", "xiāo"),
        ("量", "liáng"),
        ("转", "zhuàn"),
        ("轉", "zhuàn"),
    ].map { (character: String, text: String) -> (String, Syllable) in
        guard let syllable = readSyllable(text) else {
            preconditionFailure("\(text) is not a syllable")
        }
        return (character, syllable)
    }
)
