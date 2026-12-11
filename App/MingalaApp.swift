import SwiftUI

@main
struct MingalaApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var text = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Keyboard ထည့်နည်း")) {
                    Text("၁။ Settings → General → Keyboard → Keyboards")
                    Text("၂။ Add New Keyboard… → Mingala Keyboard ကိုရွေး")
                    Text("၃။ စာရိုက်တဲ့အခါ 🌐 ကိုဖိထားပြီး Mingala Keyboard ကိုရွေး")
                    Button("Settings ကိုဖွင့်မယ်") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                Section(header: Text("စမ်းရိုက်ကြည့်ပါ")) {
                    TextEditor(text: $text).frame(minHeight: 120)
                }
                Section(header: Text("日本語")) {
                    Text("• かな keyboard: ひらがな ၅၀ လုံး အကုန်ပြထားတယ်၊ တိုက်ရိုက်နှိပ်ရုံပဲ")
                    Text("• ゛゜小 = か→が・は→ば→ぱ・つ→っ・や→ゃ")
                    Text("• ABC / かな ခလုတ် = romaji ⇄ かな keyboard")
                    Text("• romaji: konnichiha → こんにちは")
                    Text("• အပေါ်က bar ထဲက 漢字 ကိုနှိပ်ပြီးရွေး")
                    Text("• 変換 (space) = နောက် suggestion၊ ⏎ = အတည်ပြု")
                    Text("• Bar ဘယ်ဘက်က あ/ア = ひらがな ⇄ カタカナ")
                }
                Section(header: Text("အခြား")) {
                    Text("• 日 / EN / မြ ခလုတ် = ဘာသာစကားပြောင်း")
                    Text("• မြန်မာ: ◌ာ = သရ/ဗျည်းတွဲ စာမျက်နှာ၊ ေ ကို ဗျည်းအရင်ရိုက်လို့ရ")
                    Text("• ⌫ ဖိထား = ဆက်တိုက်ဖျက်")
                }
            }
            .navigationTitle("Mingala Keyboard")
        }
    }
}
