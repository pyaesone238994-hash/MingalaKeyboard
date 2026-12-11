import Foundation

/// One suggestion: text to insert and how many kana of the input it replaces.
struct Candidate: Equatable {
    let text: String
    let length: Int
}

/// Hiragana -> Kanji. Sentences are converted with the Viterbi algorithm over the
/// Mozc dictionary (word costs + connection costs); words and predictions are looked up directly.
final class KanaKanjiConverter {
    private static let maxWord = 16
    private static let maxEntriesPerReading = 40
    private static let unknownCost = 12000
    private static let nounId = 1851 // 名詞,一般

    private let dict: KanjiDictionary

    init(dictionary: KanjiDictionary) { dict = dictionary }

    private final class Node {
        let start: Int, end: Int, lid: Int, rid: Int, entry: Int
        let reading: [UInt16]
        var total = 0
        var prev: Node?
        init(start: Int, end: Int, lid: Int, rid: Int, entry: Int, reading: [UInt16]) {
            self.start = start; self.end = end; self.lid = lid; self.rid = rid
            self.entry = entry; self.reading = reading
        }
    }

    private func surfaceOf(_ n: Node) -> String {
        n.entry < 0 ? String(decoding: n.reading, as: UTF16.self) : dict.surface(n.entry, reading: n.reading)
    }

    /// Best segmentation of the whole input, first word first.
    private func bestPath(_ kana: [UInt16], _ key: [Int8]) -> [Node] {
        let n = key.count
        var endAt = [[Node]](repeating: [], count: n + 1)
        let bos = Node(start: 0, end: 0, lid: 0, rid: 0, entry: -1, reading: [])
        endAt[0].append(bos)

        for i in 0..<n {
            let prevs = endAt[i]
            if prevs.isEmpty { continue }
            var len = 1
            while len <= Self.maxWord && i + len <= n {
                let lb = dict.lowerBound(key, i, i + len)
                if !dict.startsWith(lb, key, i, i + len) { break }
                if dict.readingLength(lb) == len {
                    let reading = Array(kana[i..<(i + len)])
                    let s = dict.entryStart(lb)
                    let e = min(dict.entryEnd(lb), s + Self.maxEntriesPerReading)
                    for en in s..<e {
                        let node = Node(start: i, end: i + len, lid: dict.lid(en), rid: dict.rid(en),
                                        entry: en, reading: reading)
                        link(node, prevs, dict.cost(en))
                        endAt[i + len].append(node)
                    }
                }
                len += 1
            }
            let unk = Node(start: i, end: i + 1, lid: Self.nounId, rid: Self.nounId, entry: -1,
                           reading: [kana[i]])
            link(unk, prevs, Self.unknownCost)
            endAt[i + 1].append(unk)
        }

        var best: Node?
        var bestCost = Int.max
        for p in endAt[n] {
            let c = p.total + dict.connection(p.rid, 0)
            if c < bestCost { bestCost = c; best = p }
        }
        var path = [Node]()
        var x = best
        while let node = x, node !== bos { path.append(node); x = node.prev }
        return path.reversed()
    }

    private func link(_ node: Node, _ prevs: [Node], _ wordCost: Int) {
        var best = Int.max
        var bestPrev: Node?
        for p in prevs {
            let c = p.total + dict.connection(p.rid, node.lid)
            if c < best { best = c; bestPrev = p }
        }
        node.total = best + wordCost
        node.prev = bestPrev
    }

    /// Suggestions for the hiragana input, best first.
    func candidates(_ kanaString: String, limit: Int) -> [Candidate] {
        let kana = Array(kanaString.utf16)
        let n = kana.count
        var out = [Candidate]()
        var seen = Set<String>()
        func add(_ text: String, _ len: Int) {
            if text.isEmpty || seen.contains(text) { return }
            seen.insert(text)
            out.append(Candidate(text: text, length: len))
        }

        if n > 0 {
            let key = KanjiDictionary.encode(kana)

            // 1. Whole sentence
            let path = bestPath(kana, key)
            add(path.map { surfaceOf($0) }.joined(), n)

            // 2. Exact words for the whole input
            let r = dict.find(key, 0, n)
            if r >= 0 {
                var en = dict.entryStart(r)
                while en < dict.entryEnd(r) && out.count < 20 {
                    add(dict.surface(en, reading: kana), n)
                    en += 1
                }
            }

            // 3. Predictions (longer words starting with the input)
            if n >= 2 {
                for p in predict(key, limit: 12) { add(p, n) }
            }

            // 4. First word only; the rest stays to convert next
            if path.count > 1 {
                let len = path[0].end
                let fr = dict.find(key, 0, len)
                let reading = Array(kana[0..<len])
                if fr >= 0 {
                    let s = dict.entryStart(fr)
                    for en in s..<min(dict.entryEnd(fr), s + 12) {
                        add(dict.surface(en, reading: reading), len)
                    }
                }
                add(String(decoding: reading, as: UTF16.self), len)
            }
        }

        // 5. As typed
        add(kanaString, n)
        add(Romaji.toKatakana(kanaString), n)
        return Array(out.prefix(limit))
    }

    private func predict(_ key: [Int8], limit: Int) -> [String] {
        var found = [(score: Int, entry: Int, reading: Int)]()
        var i = dict.lowerBound(key, 0, key.count)
        var scanned = 0
        while dict.startsWith(i, key, 0, key.count) && scanned < 20000 {
            let extra = dict.readingLength(i) - key.count
            if extra > 0 {
                let s = dict.entryStart(i)
                for en in s..<min(dict.entryEnd(i), s + 3) {
                    found.append((dict.cost(en) + 250 * extra, en, i))
                }
            }
            i += 1
            scanned += 1
        }
        found.sort { $0.score < $1.score }
        var res = [String]()
        for f in found {
            let text = dict.surface(f.entry, reading: dict.reading(f.reading))
            if !res.contains(text) { res.append(text) }
            if res.count >= limit { break }
        }
        return res
    }
}
