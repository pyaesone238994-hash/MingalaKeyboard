# Mingala Keyboard (iPhone)

iPhone keyboard — **日本語** (50音 かな · romaji · 漢字変換) · မြန်မာ · English

## 日本語

- **かな keyboard (50音)**: ひらがな အကုန် ခလုတ်ပေါ်မှာ မြင်ရ၊ တိုက်ရိုက်နှိပ်ရိုက် (ပွတ်ဆွဲစရာမလို)
- **゛゜小**: か→が၊ は→ば→ぱ၊ つ→っ→づ၊ や→ゃ
- **romaji keyboard**: `konnichiha` → こんにちは (`ABC` / `かな` ခလုတ်နဲ့ ပြောင်း)
- **漢字**: keyboard အပေါ်က bar ထဲကနေ ရွေး၊ ဝါကျလိုက်လည်း ပြောင်းပေးတယ် (わたしはがくせいです → 私は学生です)
- **変換 (space)** = နောက် suggestion၊ **⏎** = အတည်ပြု
- Bar ဘယ်ဘက်က **あ/ア** = ひらがな ⇄ カタカナ
- ရွေးခဲ့တဲ့ 漢字 ကို မှတ်ထားပြီး နောက်တစ်ခါ ရှေ့ဆုံးမှာ ပြတယ်

Kanji dictionary: Google Mozc open-source dictionary (Viterbi conversion)။ Internet မလိုပါ၊ "Full Access" မလိုပါ။

## IPA download

အသစ်ဆုံး IPA: **Actions → Build iOS (unsigned IPA) → ✅ နောက်ဆုံး run → Artifacts → MingalaKeyboard-ipa-macos-15-intel**
(GitHub Mac server မရရင် `codemagic.yaml` နဲ့ Codemagic မှာလည်း build လုပ်လို့ရ)

## Build (GitHub Actions — Mac မလို)

Repository ကို GitHub ပေါ်တင်လိုက်ရင် **Actions → Build iOS (unsigned IPA)** က
Kanji dictionary ကို ထည့်ပြီး `MingalaKeyboard.ipa` (signature မပါ) ကို ထုတ်ပေးပါတယ်။

## iPhone ပေါ် install လုပ်နည်း

Apple က App Store အပြင်ကနေ app ထည့်တာကို ကန့်သတ်ထားလို့ **computer တစ်လုံး (Windows သို့ Mac)** တော့ လိုပါတယ်။

### နည်း ၁ — Sideloadly (Windows / Mac၊ အခမဲ့)
1. Computer မှာ [Sideloadly](https://sideloadly.io) နဲ့ iTunes (Windows) ကို install လုပ်ပါ။
2. iPhone ကို cable နဲ့ချိတ်၊ `MingalaKeyboard.ipa` ကို Sideloadly ထဲ ဆွဲထည့်၊ Apple ID ရိုက်ပြီး **Start**။
3. iPhone: **Settings → Privacy & Security → Developer Mode** ဖွင့် (iOS 16+)၊
   **Settings → General → VPN & Device Management** မှာ ကိုယ့် Apple ID ကို **Trust**။
4. အခမဲ့ Apple ID ဆိုရင် **၇ ရက်တစ်ခါ** Sideloadly နဲ့ ပြန်ထည့်ရပါတယ်။

### နည်း ၂ — Mac + Xcode
```
brew install xcodegen
# dict.bin ကို အရင်လုပ် (README ထဲက workflow အတိုင်း) → Keyboard/Resources/dict.bin
xcodegen generate && open MingalaKeyboard.xcodeproj
```
Signing မှာ ကိုယ့် Team ရွေး၊ Bundle ID ကို unique ပြောင်း၊ iPhone ချိတ်ပြီး ▶ Run။

### နည်း ၃ — Apple Developer ($99/နှစ်)
TestFlight နဲ့ computer မလိုဘဲ ဖုန်းထဲ တိုက်ရိုက်ထည့်လို့ရ၊ ၉၀ ရက်တစ်ခါ update။

## Keyboard ဖွင့်နည်း
**Settings → General → Keyboard → Keyboards → Add New Keyboard… → Mingala Keyboard**
ပြီးရင် စာရိုက်တဲ့အခါ 🌐 ကိုဖိထားပြီး ရွေးပါ။

## Code
| ဖိုင် | တာဝန် |
|---|---|
| `Keyboard/KeyboardViewController.swift` | keyboard logic (かな/romaji/漢字/မြန်မာ/English) |
| `Keyboard/KeyViews.swift` | ခလုတ်၊ flick၊ layout |
| `Keyboard/KanaKanjiConverter.swift` | かな → 漢字 |
| `Keyboard/KanjiDictionary.swift` | dict.bin ဖတ်ခြင်း (memory-mapped) |
| `Keyboard/Romaji.swift` | romaji → かな |
| `Keyboard/Layouts.swift` | layout များ |
| `App/MingalaApp.swift` | setup app |
| `tools/build_dict.py` | Mozc → dict.bin |
