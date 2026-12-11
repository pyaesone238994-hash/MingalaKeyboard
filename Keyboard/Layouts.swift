import UIKit

/// Key layouts. Single characters are typed as-is; these words are special keys:
/// SHIFT, DEL, SYM, ABC, LANG, GLOBE, SPACE, ENTER, PAGE, JAMODE, MOD.
enum Layouts {
    static let english: [[String]] = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["SHIFT", "z", "x", "c", "v", "b", "n", "m", "DEL"],
        ["SYM", "LANG", "SPACE", "ENTER"],
    ]

    static let myanmar1: [[String]] = [
        ["က", "ခ", "ဂ", "ဃ", "င", "စ", "ဆ", "ဇ", "ည", "ယ"],
        ["တ", "ထ", "ဒ", "ဓ", "န", "ပ", "ဖ", "ဗ", "ဘ", "မ"],
        ["SHIFT", "ရ", "လ", "ဝ", "သ", "ဟ", "အ", "ဠ", "DEL"],
        ["SYM", "LANG", "၊", "SPACE", "။", "ENTER"],
    ]

    static let myanmar2: [[String]] = [
        ["ာ", "ါ", "ိ", "ီ", "ု", "ူ", "ေ", "ဲ", "ံ", "့"],
        ["း", "်", "ျ", "ြ", "ွ", "ှ", "္", "ဋ", "ဌ", "ဍ"],
        ["SHIFT", "ဎ", "ဏ", "ဉ", "ဿ", "ဣ", "ဥ", "ဧ", "DEL"],
        ["SYM", "LANG", "ဤ", "SPACE", "ဩ", "ENTER"],
    ]

    static let japaneseRomaji: [[String]] = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["ー", "z", "x", "c", "v", "b", "n", "m", "DEL"],
        ["SYM", "LANG", "JAMODE", "、", "SPACE", "。", "ENTER"],
    ]

    /// 12-key kana keyboard: tap = あ, flick ← い, ↑ う, → え, ↓ お.
    static let flick: [[String]] = [
        ["SYM", "あ", "か", "さ", "DEL"],
        ["JAMODE", "た", "な", "は", "SPACE"],
        ["ー", "ま", "や", "ら", "、"],
        ["LANG", "MOD", "わ", "PUNCT", "ENTER"],
    ]

    static let digits = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    static let myDigits = ["၁", "၂", "၃", "၄", "၅", "၆", "၇", "၈", "၉", "၀"]

    static let symbols1: [[String]] = [
        digits,
        ["@", "#", "$", "%", "&", "-", "+", "(", ")", "/"],
        ["PAGE", "*", "\"", "'", ":", ";", "!", "?", "DEL"],
        ["ABC", "LANG", ",", "SPACE", ".", "ENTER"],
    ]

    static let symbols2: [[String]] = [
        ["~", "`", "|", "•", "√", "π", "÷", "×", "¶", "∆"],
        ["£", "¥", "€", "¢", "^", "°", "=", "{", "}", "\\"],
        ["PAGE", "_", "<", ">", "[", "]", "©", "…", "DEL"],
        ["ABC", "LANG", ",", "SPACE", ".", "ENTER"],
    ]

    static func isSpecial(_ k: String) -> Bool {
        ["SHIFT", "DEL", "SYM", "ABC", "LANG", "GLOBE", "SPACE", "ENTER", "PAGE", "JAMODE", "MOD"].contains(k)
    }

    static func weight(_ k: String) -> CGFloat {
        switch k {
        case "SPACE": return 4
        case "SHIFT", "DEL", "SYM", "ABC", "ENTER", "PAGE": return 1.5
        default: return 1
        }
    }

    /// Flick groups: [tap, left, up, right, down]; "" = nothing in that direction.
    static func flickGroup(_ key: String) -> [String]? {
        switch key {
        case "あ": return ["あ", "い", "う", "え", "お"]
        case "か": return ["か", "き", "く", "け", "こ"]
        case "さ": return ["さ", "し", "す", "せ", "そ"]
        case "た": return ["た", "ち", "つ", "て", "と"]
        case "な": return ["な", "に", "ぬ", "ね", "の"]
        case "は": return ["は", "ひ", "ふ", "へ", "ほ"]
        case "ま": return ["ま", "み", "む", "め", "も"]
        case "や": return ["や", "「", "ゆ", "」", "よ"]
        case "ら": return ["ら", "り", "る", "れ", "ろ"]
        case "わ": return ["わ", "を", "ん", "ー", ""]
        case "PUNCT": return ["。", "？", "！", "…", ""]
        default: return nil
        }
    }

    /// ゛゜小 key cycles: か→が→か, は→ば→ぱ, つ→っ→づ, や→ゃ ...
    private static let modifierCycles: [[Character]] = [
        "かが", "きぎ", "くぐ", "けげ", "こご", "さざ", "しじ", "すず", "せぜ", "そぞ",
        "ただ", "ちぢ", "つっづ", "てで", "とど", "はばぱ", "ひびぴ", "ふぶぷ", "へべぺ", "ほぼぽ",
        "あぁ", "いぃ", "うぅゔ", "えぇ", "おぉ", "やゃ", "ゆゅ", "よょ", "わゎ",
    ].map { Array($0) }

    static func modify(_ c: Character) -> Character? {
        for cyc in modifierCycles {
            if let i = cyc.firstIndex(of: c) { return cyc[(i + 1) % cyc.count] }
        }
        return nil
    }
}
