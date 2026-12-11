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

    /// 50音 (gojūon) kana keyboard: every kana has its own key — just tap, no flicking.
    /// Columns あかさたなはまやらわ, rows あいうえお.
    static let gojuon: [[String]] = [
        ["あ", "か", "さ", "た", "な", "は", "ま", "や", "ら", "わ"],
        ["い", "き", "し", "ち", "に", "ひ", "み", "「", "り", "を"],
        ["う", "く", "す", "つ", "ぬ", "ふ", "む", "ゆ", "る", "ん"],
        ["え", "け", "せ", "て", "ね", "へ", "め", "」", "れ", "ー"],
        ["お", "こ", "そ", "と", "の", "ほ", "も", "よ", "ろ", "？"],
        ["SYM", "JAMODE", "LANG", "MOD", "SPACE", "、", "。", "DEL", "ENTER"],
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
        case "SHIFT", "DEL", "SYM", "ABC", "ENTER", "PAGE", "JAMODE", "MOD": return 1.5
        default: return 1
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
