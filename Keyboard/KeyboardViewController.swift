import UIKit

final class KeyboardViewController: UIInputViewController {

    private enum Lang: Int { case english = 0, myanmar = 1, japanese = 2 }
    private enum Shift { case off, once, lock }

    private let defaults = UserDefaults.standard
    private let maxCandidates = 40
    private let maxLearned = 3000

    // MARK: views
    private let keysView = KeysView()
    private let candidateBar = UIView()
    private let candidateScroll = UIScrollView()
    private let kanaToggle = KeyView(text: "あ", fontSize: 18, bold: true)
    private var heightConstraint: NSLayoutConstraint?

    // MARK: state
    private var lang: Lang = .japanese
    private var shift: Shift = .off
    private var lastShiftTap = Date.distantPast
    private var symbols = false
    private var symbolPage = 1
    private var katakana = false
    private var jaFlick = false

    // Japanese composition
    private var jaKana: [UInt16] = []       // kana already converted (may also hold 、。ー)
    private var jaTail = ""                 // romaji not yet converted ("k", "ky", "n")
    private var jaDoubleN = false           // right after "nn" -> ん ("konna" -> こんな)
    private var candidates: [Candidate] = []
    private var selected = -1               // candidate chosen with space, or -1
    private var converter: KanaKanjiConverter?
    private var dictLoading = true
    private var learned: [String: String] = [:]
    private var learnedOrder: [String] = []

    // Multi-tap on the kana keyboard
    private var lastTapKey: String?
    private var lastTapIndex = 0
    private var lastTapTime = Date.distantPast

    // Myanmar prefix signs (ေ / ြ) typed before their consonant
    private var myPrefix = ""

    /// True while we have underlined (marked) text in the app.
    private var hasMarked = false

    private var deleteTimer: Timer?

    // MARK: lifecycle

    override func loadView() {
        let root = KeyboardRootView(frame: .zero, inputViewStyle: .keyboard)
        root.allowsSelfSizing = true
        inputView = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background

        lang = Lang(rawValue: defaults.object(forKey: "lang") as? Int ?? Lang.japanese.rawValue) ?? .japanese
        jaFlick = defaults.bool(forKey: "jaFlick")
        loadLearned()

        candidateBar.backgroundColor = Theme.bar
        candidateScroll.showsHorizontalScrollIndicator = false
        candidateBar.addSubview(candidateScroll)
        kanaToggle.normalColor = Theme.special
        kanaToggle.onEnd = { [weak self] _, inside in
            guard let self = self, inside else { return }
            self.click()
            self.toggleKatakana()
        }
        candidateBar.addSubview(kanaToggle)
        view.addSubview(candidateBar)
        view.addSubview(keysView)

        let h = view.heightAnchor.constraint(equalToConstant: 270)
        h.priority = UILayoutPriority(999)
        h.isActive = true
        heightConstraint = h

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var conv: KanaKanjiConverter?
            if let url = Bundle.main.url(forResource: "dict", withExtension: "bin")
                    ?? Bundle.main.url(forResource: "dict", withExtension: "bin", subdirectory: "Resources"),
               let dict = try? KanjiDictionary(url: url) {
                conv = KanaKanjiConverter(dictionary: dict)
            }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.converter = conv
                self.dictLoading = false
                if self.hasJaComposition { self.refreshJa() } else { self.showCandidates() }
            }
        }
        build()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        clearBuffers()
        shift = .off
        symbolPage = 1
        let kb = textDocumentProxy.keyboardType ?? .default
        symbols = [.numberPad, .phonePad, .decimalPad, .numbersAndPunctuation, .asciiCapableNumberPad].contains(kb)
        build()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width
        let barH: CGFloat = lang == .japanese ? 44 : 0
        candidateBar.frame = CGRect(x: 0, y: 0, width: w, height: barH)
        kanaToggle.frame = CGRect(x: 4, y: 5, width: 48, height: max(0, barH - 10))
        candidateScroll.frame = CGRect(x: 56, y: 0, width: max(0, w - 56), height: barH)
        keysView.frame = CGRect(x: 0, y: barH, width: w, height: view.bounds.height - barH)
    }

    // MARK: building the keyboard

    private var flickLayout: Bool { lang == .japanese && jaFlick && !symbols }

    private func currentRows() -> [[String]] {
        var rows: [[String]]
        if symbols {
            rows = symbolPage == 2 ? Layouts.symbols2 : Layouts.symbols1
            if symbolPage == 1 && lang == .myanmar { rows[0] = Layouts.myDigits }
        } else {
            switch lang {
            case .myanmar: rows = shift != .off ? Layouts.myanmar2 : Layouts.myanmar1
            case .japanese: rows = jaFlick ? Layouts.flick : Layouts.japaneseRomaji
            case .english: rows = Layouts.english
            }
        }
        // Apple requires a "next keyboard" key on devices that need it.
        if needsInputModeSwitchKey {
            var last = rows[rows.count - 1]
            if let i = last.firstIndex(of: "LANG") { last.insert("GLOBE", at: i + 1) }
            rows[rows.count - 1] = last
        }
        return rows
    }

    private func build() {
        let rows = currentRows().map { row in
            row.map { key -> (view: UIView, weight: CGFloat) in
                (view: makeKey(key) as UIView, weight: flickLayout ? 2 : Layouts.weight(key))
            }
        }
        keysView.setRows(rows)
        candidateBar.isHidden = lang != .japanese
        heightConstraint?.constant = lang == .japanese ? 270 : 226
        kanaToggle.label.text = katakana ? "ア" : "あ"
        kanaToggle.normalColor = katakana ? Theme.active : Theme.special
        view.setNeedsLayout()
        showCandidates()
    }

    private func makeKey(_ key: String) -> KeyView {
        let special = Layouts.isSpecial(key)
        let group = flickLayout ? Layouts.flickGroup(key) : nil
        var size: CGFloat = special ? 15 : 22
        if ["SHIFT", "DEL", "ENTER", "GLOBE"].contains(key) { size = 20 }
        if key == "SPACE" { size = 14 }
        if group != nil { size = 24 }

        let kv = KeyView(text: label(key), fontSize: size, bold: special)
        kv.accessibilityIdentifier = key
        let active = key == "SHIFT" && shift != .off
        kv.normalColor = active ? Theme.active : (special && key != "SPACE" ? Theme.special : Theme.key)

        if let group = group {
            kv.onMove = { [weak kv] off in
                let d = Self.direction(off)
                kv?.label.text = group[d].isEmpty ? group[0] : group[d]
            }
            kv.onEnd = { [weak self, weak kv] off, _ in
                guard let self = self else { return }
                kv?.label.text = self.label(key)
                let d = Self.direction(off)
                self.click()
                if d == 0 {
                    self.onKanaTap(key, group)
                } else if !group[d].isEmpty {
                    self.lastTapKey = nil
                    self.typeKana(group[d])
                }
            }
            kv.onCancel = { [weak self, weak kv] in kv?.label.text = self?.label(key) }
        } else if key == "DEL" {
            kv.onBegin = { [weak self] in
                guard let self = self else { return }
                self.click()
                self.onDelete()
                self.deleteTimer?.invalidate()
                self.deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
                    self?.deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
                        self?.onDelete()
                    }
                }
            }
            let stop: () -> Void = { [weak self] in self?.deleteTimer?.invalidate(); self?.deleteTimer = nil }
            kv.onEnd = { _, _ in stop() }
            kv.onCancel = stop
        } else if key == "GLOBE" {
            kv.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        } else {
            kv.onEnd = { [weak self] _, inside in
                guard let self = self, inside else { return }
                self.click()
                self.onKey(key)
            }
        }
        return kv
    }

    /// 0 = tap, 1 = left, 2 = up, 3 = right, 4 = down.
    private static func direction(_ off: CGSize) -> Int {
        if off.width * off.width + off.height * off.height < 22 * 22 { return 0 }
        if abs(off.width) > abs(off.height) { return off.width < 0 ? 1 : 3 }
        return off.height < 0 ? 2 : 4
    }

    private func label(_ key: String) -> String {
        switch key {
        case "SHIFT":
            if lang == .myanmar && !symbols { return shift != .off ? "က" : "ာ" }
            return shift == .lock ? "⇪" : "⇧"
        case "DEL": return "⌫"
        case "SYM": return lang == .myanmar ? "၁၂၃" : "123"
        case "ABC": return lang == .myanmar ? "ကခဂ" : (lang == .japanese ? "あいう" : "ABC")
        case "PAGE": return symbolPage == 1 ? "#+=" : "123"
        case "LANG":
            switch lang {
            case .english: return "EN"
            case .myanmar: return "မြ"
            case .japanese: return "日"
            }
        case "GLOBE": return "🌐"
        case "ENTER": return "⏎"
        case "JAMODE": return jaFlick ? "ABC" : "かな"
        case "MOD": return "゛゜小"
        case "PUNCT": return "。?!"
        case "SPACE":
            switch lang {
            case .myanmar: return "မြန်မာ"
            case .japanese: return hasJaComposition ? "変換" : (katakana ? "カタカナ" : "空白")
            case .english: return "space"
            }
        default:
            if lang == .english && !symbols && shift != .off { return key.uppercased() }
            if let u = key.unicodeScalars.first, key.unicodeScalars.count == 1,
               u.value >= 0x102B && u.value <= 0x103E {
                return "◌" + key   // show Myanmar combining signs on a dotted circle
            }
            return key
        }
    }

    private func click() {
        UIDevice.current.playInputClick()
    }

    // MARK: candidate bar

    private func showCandidates() {
        candidateScroll.subviews.forEach { $0.removeFromSuperview() }
        guard lang == .japanese else { return }
        let h = candidateScroll.bounds.height > 0 ? candidateScroll.bounds.height : 44

        if candidates.isEmpty {
            let hint = UILabel()
            hint.textColor = Theme.hint
            hint.font = .systemFont(ofSize: 14)
            hint.text = dictLoading ? "辞書を準備中…"
                : converter == nil ? "Kanji dictionary not found"
                : jaFlick ? "タップ: あ   フリック: ←い ↑う →え ↓お"
                : "ローマ字で入力 (romaji → かな → 漢字)"
            hint.sizeToFit()
            hint.frame = CGRect(x: 10, y: 0, width: hint.bounds.width, height: h)
            candidateScroll.addSubview(hint)
            candidateScroll.contentSize = CGSize(width: hint.frame.maxX + 10, height: h)
            candidateScroll.contentOffset = .zero
            return
        }

        var x: CGFloat = 2
        var selectedFrame: CGRect?
        for (i, c) in candidates.enumerated() {
            let kv = KeyView(text: c.text, fontSize: 19, bold: i == 0 && selected < 0)
            kv.layer.cornerRadius = 6
            kv.normalColor = i == selected ? Theme.active : Theme.bar
            kv.label.adjustsFontSizeToFitWidth = false
            let w = max(44, ceil(kv.label.intrinsicContentSize.width) + 26)
            kv.frame = CGRect(x: x, y: 4, width: w, height: h - 8)
            if i == selected { selectedFrame = kv.frame }
            kv.onEnd = { [weak self] _, inside in
                guard let self = self, inside else { return }
                self.click()
                self.commitCandidate(i)
            }
            candidateScroll.addSubview(kv)
            x += w + 4
        }
        candidateScroll.contentSize = CGSize(width: x, height: h)
        if let f = selectedFrame {
            candidateScroll.scrollRectToVisible(f.insetBy(dx: -40, dy: 0), animated: true)
        } else {
            candidateScroll.contentOffset = .zero
        }
    }

    // MARK: text editing helpers

    private func setComposing(_ text: String) {
        if text.isEmpty {
            if hasMarked {
                textDocumentProxy.setMarkedText("", selectedRange: NSRange(location: 0, length: 0))
                textDocumentProxy.unmarkText()
            }
            hasMarked = false
        } else {
            textDocumentProxy.setMarkedText(text, selectedRange: NSRange(location: (text as NSString).length, length: 0))
            hasMarked = true
        }
    }

    /// Inserts final text (replacing the underlined text, if any).
    private func commitText(_ text: String) {
        if hasMarked {
            textDocumentProxy.setMarkedText(text, selectedRange: NSRange(location: (text as NSString).length, length: 0))
            textDocumentProxy.unmarkText()
            hasMarked = false
        } else if !text.isEmpty {
            textDocumentProxy.insertText(text)
        }
    }

    // MARK: keys

    private func onKey(_ key: String) {
        lastTapKey = nil
        switch key {
        case "SHIFT": onShift()
        case "SYM": commitPending(); symbols = true; symbolPage = 1; build()
        case "ABC": symbols = false; build()
        case "PAGE": symbolPage = symbolPage == 1 ? 2 : 1; build()
        case "LANG": switchLanguage()
        case "SPACE": onSpace()
        case "ENTER": onEnter()
        case "JAMODE":
            commitPending()
            jaFlick.toggle()
            defaults.set(jaFlick, forKey: "jaFlick")
            build()
        case "MOD": modifyLastKana()
        default: type(key)
        }
    }

    private func toggleKatakana() {
        katakana.toggle()
        build()
        if hasJaComposition { refreshJa() }
    }

    private func onShift() {
        let now = Date()
        switch shift {
        case .off: shift = .once
        case .once: shift = now.timeIntervalSince(lastShiftTap) < 0.4 ? .lock : .off
        case .lock: shift = .off
        }
        lastShiftTap = now
        build()
    }

    private func switchLanguage() {
        commitPending()
        lang = Lang(rawValue: (lang.rawValue + 1) % 3) ?? .english
        symbols = false
        shift = .off
        defaults.set(lang.rawValue, forKey: "lang")
        build()
    }

    private func type(_ text: String) {
        if symbols {
            commitPending()
            textDocumentProxy.insertText(text)
            return
        }
        switch lang {
        case .english:
            textDocumentProxy.insertText(shift != .off ? text.uppercased() : text)
        case .myanmar:
            typeMyanmar(text)
        case .japanese:
            typeJapanese(text)
            return
        }
        if shift == .once { shift = .off; build() }
    }

    private func onSpace() {
        if lang == .japanese && !symbols && hasJaComposition {
            // Space = 変換: step through the candidates.
            if !candidates.isEmpty {
                selected = (selected + 1) % candidates.count
                refreshJa()
            }
            return
        }
        commitPending()
        textDocumentProxy.insertText(" ")
    }

    private func onEnter() {
        if hasJaComposition { commitPending(); return }   // confirm the Japanese text
        commitPending()
        textDocumentProxy.insertText("\n")
    }

    private func onDelete() {
        if hasJaComposition {
            if selected >= 0 {
                selected = -1
            } else if !jaTail.isEmpty {
                jaTail.removeLast()
            } else {
                jaKana.removeLast()
            }
            jaDoubleN = false
            refreshJa()
            return
        }
        if !myPrefix.isEmpty {
            myPrefix.removeLast()
            setComposing(prefixInUnicodeOrder())
            return
        }
        textDocumentProxy.deleteBackward()
    }

    // MARK: Myanmar

    private static func isMyBase(_ c: UInt32) -> Bool { (c >= 0x1000 && c <= 0x102A) || c == 0x103F }
    private static func isMyMedial(_ c: UInt32) -> Bool { c >= 0x103B && c <= 0x103E }

    private func lastScalarBeforeCursor() -> UInt32? {
        textDocumentProxy.documentContextBeforeInput?.unicodeScalars.last?.value
    }

    /// Lets people type ေ (and ြ) before the consonant, like on paper; stores Unicode order.
    private func typeMyanmar(_ text: String) {
        guard let c = text.unicodeScalars.first?.value else { return }

        if c == 0x1031 {                                    // ေ
            myPrefix.append(text)
            setComposing(prefixInUnicodeOrder())
            return
        }
        if c == 0x103C {                                    // ြ
            let afterBase = lastScalarBeforeCursor().map(Self.isMyBase) ?? false
            if !myPrefix.isEmpty || !afterBase {
                myPrefix.append(text)
                setComposing(prefixInUnicodeOrder())
                return
            }
        }
        if !myPrefix.isEmpty {
            if Self.isMyBase(c) {
                commitText(text + prefixInUnicodeOrder())
                myPrefix = ""
                return
            }
            commitPending()
        }
        // A medial typed after "ကေ" belongs before the ေ: ကေ + ျ -> ကျေ
        if Self.isMyMedial(c), lastScalarBeforeCursor() == 0x1031 {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(text + "\u{1031}")
            return
        }
        textDocumentProxy.insertText(text)
    }

    private func prefixInUnicodeOrder() -> String {
        (myPrefix.contains("\u{103C}") ? "\u{103C}" : "") + (myPrefix.contains("\u{1031}") ? "\u{1031}" : "")
    }

    // MARK: Japanese

    private var hasJaComposition: Bool { !jaKana.isEmpty || !jaTail.isEmpty }

    private func typeJapanese(_ text: String) {
        if selected >= 0 { commitCandidate(selected) }   // typing confirms the chosen candidate

        var c = Character(text)
        let romajiChar = (c >= "a" && c <= "z") || c == "'" || text == "ー"
        if !romajiChar {                                  // 、。 go into the sentence as-is
            flushTail()
            jaKana.append(contentsOf: text.utf16)
            jaDoubleN = false
            refreshJa()
            return
        }
        if text == "ー" { c = "-" }

        if jaDoubleN && "aiueoy".contains(c) { jaTail.append("n") }   // "konn" + "a" -> こんな
        let wasSingleN = jaTail == "n"
        jaTail.append(c)

        let conv = Array(Romaji.toHiragana(jaTail, finish: false))
        var k = 0
        while k < conv.count, !((conv[k] >= "a" && conv[k] <= "z") || conv[k] == "'") { k += 1 }
        jaKana.append(contentsOf: String(conv[0..<k]).utf16)
        jaTail = String(conv[k...])
        jaDoubleN = wasSingleN && c == "n" && jaTail.isEmpty
        refreshJa()
    }

    /// Leftover romaji -> kana (a trailing "n" becomes ん).
    private func flushTail() {
        guard !jaTail.isEmpty else { return }
        jaKana.append(contentsOf: Romaji.toHiragana(jaTail, finish: true).utf16)
        jaTail = ""
    }

    /// Hiragana used for lookups (a pending "n" counts as ん).
    private func lookupKana() -> String {
        String(decoding: jaKana, as: UTF16.self) + (jaTail == "n" ? "ん" : "")
    }

    private func kanaForDisplay(_ s: String) -> String { katakana ? Romaji.toKatakana(s) : s }

    // Kana keyboard
    private func typeKana(_ kana: String) {
        if selected >= 0 { commitCandidate(selected) }
        flushTail()
        jaKana.append(contentsOf: kana.utf16)
        jaDoubleN = false
        refreshJa()
    }

    /// Tapping the same key again quickly cycles あ → い → う → え → お.
    private func onKanaTap(_ key: String, _ group: [String]) {
        let now = Date()
        let again = key == lastTapKey && now.timeIntervalSince(lastTapTime) < 0.9
            && selected < 0 && jaTail.isEmpty && !jaKana.isEmpty
            && String(decoding: [jaKana[jaKana.count - 1]], as: UTF16.self) == group[lastTapIndex]
        if again {
            var next = lastTapIndex
            repeat { next = (next + 1) % group.count } while group[next].isEmpty
            jaKana[jaKana.count - 1] = group[next].utf16.first!
            lastTapIndex = next
            refreshJa()
        } else {
            typeKana(group[0])
            lastTapIndex = 0
        }
        lastTapKey = key
        lastTapTime = now
    }

    /// ゛゜小 key: が / ぱ / っ ... for the last kana.
    private func modifyLastKana() {
        selected = -1
        if jaTail.isEmpty, let last = jaKana.last {
            let ch = Character(String(decoding: [last], as: UTF16.self))
            if let m = Layouts.modify(ch), let u = String(m).utf16.first {
                jaKana[jaKana.count - 1] = u
            }
        }
        if hasJaComposition { refreshJa() }
    }

    /// Recomputes candidates and the underlined text.
    private func refreshJa() {
        if !hasJaComposition {
            candidates = []
            selected = -1
            setComposing("")
            showCandidates()
            updateSpaceLabel()
            return
        }
        let lookup = lookupKana()
        if selected < 0 { candidates = buildCandidates(lookup) }

        let display: String
        if selected >= 0 && selected < candidates.count {
            let c = candidates[selected]
            let u = Array(lookup.utf16)
            let rest = c.length < u.count ? String(decoding: u[c.length...], as: UTF16.self) : ""
            display = c.text + kanaForDisplay(rest)
        } else {
            display = kanaForDisplay(String(decoding: jaKana, as: UTF16.self)) + jaTail
        }
        setComposing(display)
        showCandidates()
        updateSpaceLabel()
    }

    private func buildCandidates(_ lookup: String) -> [Candidate] {
        if lookup.isEmpty { return [] }
        let n = lookup.utf16.count
        var list: [Candidate]
        if let conv = converter {
            list = conv.candidates(lookup, limit: maxCandidates)
        } else {
            list = [Candidate(text: lookup, length: n), Candidate(text: Romaji.toKatakana(lookup), length: n)]
        }
        func moveToFront(_ text: String) {
            if let i = list.firstIndex(where: { $0.text == text && $0.length == n }) {
                list.insert(list.remove(at: i), at: 0)
            } else {
                list.insert(Candidate(text: text, length: n), at: 0)
            }
        }
        if katakana { moveToFront(Romaji.toKatakana(lookup)) }
        if let last = learned[lookup] { moveToFront(last) }   // what the user picked last time
        return list
    }

    private func commitCandidate(_ index: Int) {
        guard index >= 0 && index < candidates.count else { return }
        let c = candidates[index]
        let lookup = Array(lookupKana().utf16)
        let used = min(c.length, lookup.count)

        commitText(c.text)
        learn(String(decoding: lookup[0..<used], as: UTF16.self), c.text)

        // Keep the part of the input the candidate did not cover.
        if used >= jaKana.count {
            if used > jaKana.count { jaTail = "" }   // the pending "n" was used as ん
            jaKana = []
        } else {
            jaKana.removeFirst(used)
        }
        jaDoubleN = false
        selected = -1
        refreshJa()
    }

    private func learn(_ reading: String, _ text: String) {
        guard !reading.isEmpty else { return }
        learned[reading] = text
        learnedOrder.removeAll { $0 == reading }
        learnedOrder.append(reading)
        if learnedOrder.count > maxLearned {
            let old = learnedOrder.removeFirst()
            learned.removeValue(forKey: old)
        }
        defaults.set(learnedOrder.map { "\($0)\t\(learned[$0] ?? "")" }, forKey: "learned")
    }

    private func loadLearned() {
        for line in defaults.stringArray(forKey: "learned") ?? [] {
            let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
            if parts.count == 2 { learned[parts[0]] = parts[1]; learnedOrder.append(parts[0]) }
        }
    }

    private func updateSpaceLabel() {
        for case let kv as KeyView in keysView.allKeys where kv.accessibilityIdentifier == "SPACE" {
            kv.label.text = label("SPACE")
        }
    }

    // MARK: common

    /// Commits any half-typed text (Japanese composition or Myanmar prefix).
    private func commitPending() {
        if hasJaComposition {
            if selected >= 0 { commitCandidate(selected) }
            if hasJaComposition {
                flushTail()
                commitText(kanaForDisplay(String(decoding: jaKana, as: UTF16.self)))
            }
            clearJa()
            showCandidates()
            updateSpaceLabel()
        }
        if !myPrefix.isEmpty {
            commitText(prefixInUnicodeOrder())
            myPrefix = ""
        }
    }

    private func clearJa() {
        jaKana = []
        jaTail = ""
        jaDoubleN = false
        selected = -1
        candidates = []
    }

    private func clearBuffers() {
        clearJa()
        myPrefix = ""
        hasMarked = false
        showCandidates()
    }
}
