// The port of pinyinjs's src/orthography/grouping.ts.
//
// pinyinjs re-exports the rules from here; in Swift they are module-wide
// already.

/// The rules applied by default, in order.
///
/// The hyphens come last, because every rule before them moves word boundaries
/// and a hyphen is a statement about where a boundary ended up.
let groupingRules: [GroupingRule] = [
    sayingParts,
    particlePhrases,
    durativePhrases,
    verbComplements,
    aspectParticles,
    suffixes,
    determiners,
    demonstrativeTails,
    countedMeasures,
    countedNouns,
    numberWords,
    fractionsAndDecimals,
    phraseTailsRule,
    ordinalHyphen,
    compassPair,
    placeGenerics,
    namePartsRule,
    compoundParts,
    prefixesJoined,
    abbreviationChains,
    spacedWordList,
    titledName,
    loneName,
    listedName,
    addressPrefix,
    countedUnit,
    aabbReduplication,
    doubledSyllable,
    idiomHyphens,
    interjections,
]

/// Run the 分词连写 rules over a decoded run.
func applyGrouping(
    _ words: [DecodedWord],
    _ dictionary: PinyinDictionary,
    _ rules: [GroupingRule] = groupingRules,
    _ context: GroupingContext? = nil
) -> [DecodedWord] {
    var grouped = words
    for rule in rules {
        grouped = rule.apply(grouped, dictionary, context)
    }
    return grouped
}
