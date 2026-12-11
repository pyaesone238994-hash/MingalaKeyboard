import Foundation

/// Romaji -> Hiragana / Katakana ("konnichiha" -> "こんにちは").
enum Romaji {
    private static let table: [String: String] = {
        var t: [String: String] = [:]
        func p(_ keys: String, _ kana: String) {
            let k = keys.split(separator: " "), v = kana.split(separator: " ")
            for i in 0..<k.count { t[String(k[i])] = String(v[i]) }
        }
        p("a i u e o", "あ い う え お")
        p("ka ki ku ke ko", "か き く け こ")
        p("ga gi gu ge go", "が ぎ ぐ げ ご")
        p("sa si su se so", "さ し す せ そ")
        p("za zi zu ze zo", "ざ じ ず ぜ ぞ")
        p("ta ti tu te to", "た ち つ て と")
        p("da di du de do", "だ ぢ づ で ど")
        p("na ni nu ne no", "な に ぬ ね の")
        p("ha hi hu he ho", "は ひ ふ へ ほ")
        p("ba bi bu be bo", "ば び ぶ べ ぼ")
        p("pa pi pu pe po", "ぱ ぴ ぷ ぺ ぽ")
        p("ma mi mu me mo", "ま み む め も")
        p("ya yu yo ye", "や ゆ よ いぇ")
        p("ra ri ru re ro", "ら り る れ ろ")
        p("la li lu le lo", "ぁ ぃ ぅ ぇ ぉ")
        p("xa xi xu xe xo", "ぁ ぃ ぅ ぇ ぉ")
        p("wa wi we wo", "わ うぃ うぇ を")
        p("shi chi tsu fu ji", "し ち つ ふ じ")
        p("kya kyu kyo kye", "きゃ きゅ きょ きぇ")
        p("gya gyu gyo", "ぎゃ ぎゅ ぎょ")
        p("sha shu sho she sya syu syo", "しゃ しゅ しょ しぇ しゃ しゅ しょ")
        p("ja ju jo je jya jyu jyo zya zyu zyo", "じゃ じゅ じょ じぇ じゃ じゅ じょ じゃ じゅ じょ")
        p("cha chu cho che tya tyu tyo cya cyu cyo", "ちゃ ちゅ ちょ ちぇ ちゃ ちゅ ちょ ちゃ ちゅ ちょ")
        p("dya dyu dyo", "ぢゃ ぢゅ ぢょ")
        p("nya nyu nyo", "にゃ にゅ にょ")
        p("hya hyu hyo", "ひゃ ひゅ ひょ")
        p("bya byu byo", "びゃ びゅ びょ")
        p("pya pyu pyo", "ぴゃ ぴゅ ぴょ")
        p("mya myu myo", "みゃ みゅ みょ")
        p("rya ryu ryo", "りゃ りゅ りょ")
        p("fa fi fe fo fyu", "ふぁ ふぃ ふぇ ふぉ ふゅ")
        p("va vi vu ve vo", "ゔぁ ゔぃ ゔ ゔぇ ゔぉ")
        p("thi dhi twu dwu", "てぃ でぃ とぅ どぅ")
        p("xya xyu xyo lya lyu lyo xtu ltu xtsu ltsu xwa lwa", "ゃ ゅ ょ ゃ ゅ ょ っ っ っ っ ゎ ゎ")
        p("ca cu co qa qi qe qo", "か く こ くぁ くぃ くぇ くぉ")
        p("ce ci", "せ し")
        return t
    }()

    private static func isVowel(_ c: Character) -> Bool { "aiueo".contains(c) }
    private static func isLetter(_ c: Character) -> Bool { c >= "a" && c <= "z" }

    /// Converts romaji to hiragana. Unfinished parts ("k", "ky") stay latin
    /// unless `finish` is true, in which case a trailing "n" becomes ん.
    static func toHiragana(_ input: String, finish: Bool) -> String {
        let s = Array(input.lowercased())
        let n = s.count
        var out = ""
        var i = 0
        while i < n {
            let c = s[i]
            if c == "-" { out.append("ー"); i += 1; continue }

            if i + 1 < n, c == s[i + 1], isLetter(c), !isVowel(c), c != "n" {
                out.append("っ"); i += 1; continue
            }

            if c == "n" {
                if i + 1 < n {
                    let d = s[i + 1]
                    if d == "n" {
                        out.append("ん")
                        let nextIsSyllable = i + 2 < n && (isVowel(s[i + 2]) || s[i + 2] == "y")
                        i += nextIsSyllable ? 1 : 2
                        continue
                    }
                    if d == "'" { out.append("ん"); i += 2; continue }
                    if !isVowel(d) && d != "y" { out.append("ん"); i += 1; continue }
                } else if finish {
                    out.append("ん"); i += 1; continue
                }
            }

            var matched = false
            var len = min(4, n - i)
            while len > 0 {
                if let kana = table[String(s[i..<(i + len)])] {
                    out.append(kana); i += len; matched = true; break
                }
                len -= 1
            }
            if !matched { out.append(c); i += 1 }
        }
        return out
    }

    static func toKatakana(_ hira: String) -> String {
        var units = [UInt16]()
        units.reserveCapacity(hira.utf16.count)
        for u in hira.utf16 {
            units.append(u >= 0x3041 && u <= 0x3096 ? u + 0x60 : u)
        }
        return String(decoding: units, as: UTF16.self)
    }
}
