import Foundation

/// Read-only view over dict.bin (layout: tools/build_dict.py). The file is memory-mapped,
/// so it costs almost no RAM — important because keyboard extensions have a small memory limit.
final class KanjiDictionary {
    private let data: NSData
    private let p: UnsafeRawPointer

    let matrixSize: Int
    let readingCount: Int
    private let readingOffPos, readingBytesPos, entryStartPos, entriesPos, surfPos, matrixPos: Int

    init(url: URL) throws {
        let d = try NSData(contentsOf: url, options: .alwaysMapped)
        let base = d.bytes
        func i32(_ o: Int) -> Int { Int(Int32(bigEndian: base.loadUnaligned(fromByteOffset: o, as: Int32.self))) }
        data = d
        p = base
        guard d.length > 24, i32(0) == 0x4D4B4431 else {
            throw NSError(domain: "KanjiDictionary", code: 1)
        }
        matrixSize = i32(4)
        readingCount = i32(8)
        let entryCount = i32(12)
        let readingBytesLen = i32(16)
        let surfChars = i32(20)
        readingOffPos = 24
        readingBytesPos = readingOffPos + 4 * (readingCount + 1)
        entryStartPos = readingBytesPos + readingBytesLen
        entriesPos = entryStartPos + 4 * (readingCount + 1)
        surfPos = entriesPos + 12 * entryCount
        var surfBytes = surfChars * 2
        if surfBytes % 4 != 0 { surfBytes += 2 }
        matrixPos = surfPos + surfBytes
    }

    @inline(__always) private func i32(_ o: Int) -> Int {
        Int(Int32(bigEndian: p.loadUnaligned(fromByteOffset: o, as: Int32.self)))
    }
    @inline(__always) private func i16(_ o: Int) -> Int {
        Int(Int16(bigEndian: p.loadUnaligned(fromByteOffset: o, as: Int16.self)))
    }
    @inline(__always) private func u16(_ o: Int) -> UInt16 {
        UInt16(bigEndian: p.loadUnaligned(fromByteOffset: o, as: UInt16.self))
    }
    @inline(__always) private func i8(_ o: Int) -> Int8 {
        p.load(fromByteOffset: o, as: Int8.self)
    }

    // MARK: encoding

    /// Hiragana (and ー) -> 1 byte per char. Anything else (、。etc.) -> 0x7F, never in the dictionary.
    static func encode(_ kana: [UInt16]) -> [Int8] {
        kana.map { c in
            if c >= 0x3041 && c <= 0x309F { return Int8(c - 0x3040) }
            if c == 0x30FC { return 0x60 }
            return 0x7F
        }
    }

    // MARK: readings

    @inline(__always) private func rOff(_ i: Int) -> Int { i32(readingOffPos + 4 * i) }

    private func compare(_ i: Int, _ key: [Int8], _ from: Int, _ to: Int) -> Int {
        let s = rOff(i), e = rOff(i + 1)
        let la = e - s, lb = to - from
        let n = min(la, lb)
        for k in 0..<n {
            let d = Int(i8(readingBytesPos + s + k)) - Int(key[from + k])
            if d != 0 { return d }
        }
        return la - lb
    }

    /// First reading >= key[from..<to].
    func lowerBound(_ key: [Int8], _ from: Int, _ to: Int) -> Int {
        var lo = 0, hi = readingCount
        while lo < hi {
            let mid = (lo + hi) >> 1
            if compare(mid, key, from, to) < 0 { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }

    /// Index of the reading equal to key[from..<to], or -1.
    func find(_ key: [Int8], _ from: Int, _ to: Int) -> Int {
        let i = lowerBound(key, from, to)
        return i < readingCount && compare(i, key, from, to) == 0 ? i : -1
    }

    func startsWith(_ i: Int, _ key: [Int8], _ from: Int, _ to: Int) -> Bool {
        if i >= readingCount { return false }
        let s = rOff(i)
        if rOff(i + 1) - s < to - from { return false }
        for k in 0..<(to - from) where i8(readingBytesPos + s + k) != key[from + k] {
            return false
        }
        return true
    }

    func readingLength(_ i: Int) -> Int { rOff(i + 1) - rOff(i) }

    func reading(_ i: Int) -> [UInt16] {
        var out = [UInt16]()
        for k in rOff(i)..<rOff(i + 1) {
            let v = i8(readingBytesPos + k)
            out.append(v == 0x60 ? 0x30FC : UInt16(v) + 0x3040)
        }
        return out
    }

    // MARK: entries

    func entryStart(_ r: Int) -> Int { i32(entryStartPos + 4 * r) }
    func entryEnd(_ r: Int) -> Int { i32(entryStartPos + 4 * (r + 1)) }
    func lid(_ e: Int) -> Int { i16(entriesPos + 12 * e + 6) }
    func rid(_ e: Int) -> Int { i16(entriesPos + 12 * e + 8) }
    func cost(_ e: Int) -> Int { i16(entriesPos + 12 * e + 10) }

    /// Surface text of entry e, whose reading is `reading`.
    func surface(_ e: Int, reading: [UInt16]) -> String {
        let off = i32(entriesPos + 12 * e)
        if off == -1 { return String(decoding: reading, as: UTF16.self) }
        if off == -2 { return Romaji.toKatakana(String(decoding: reading, as: UTF16.self)) }
        let len = i16(entriesPos + 12 * e + 4)
        var units = [UInt16](repeating: 0, count: len)
        for k in 0..<len { units[k] = u16(surfPos + 2 * (off + k)) }
        return String(decoding: units, as: UTF16.self)
    }

    /// Cost of a word ending with `rightId` followed by a word starting with `leftId`.
    func connection(_ rightId: Int, _ leftId: Int) -> Int {
        i16(matrixPos + 2 * (rightId * matrixSize + leftId))
    }
}
