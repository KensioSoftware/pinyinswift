// The port of pinyinjs's src/search/match-chunks.ts.

/// Every position the query can be read up to by one whole reading.
///
/// A reading is usually one syllable but not always: 瓩 is `qiānwǎ`. The
/// query accounts for the syllables in order, and may run out partway, which
/// is a query still being typed.
func chunksFor(_ query: [UInt16], _ from: Int, _ reading: [Syllable]) -> [QueryChunk] {
    var reached = [QueryChunk(next: from, isFull: true)]
    for syllable in reading {
        var found: [QueryChunk] = []
        for chunk in reached {
            let start = skipSeparators(query, chunk.next)
            if start == query.count {
                found.append(QueryChunk(next: start, isFull: chunk.isFull))
                continue
            }
            for one in readQueryChunks(query, start, syllable) {
                found.append(QueryChunk(next: one.next, isFull: chunk.isFull && one.isFull))
            }
        }
        reached = found
    }
    return reached
}
