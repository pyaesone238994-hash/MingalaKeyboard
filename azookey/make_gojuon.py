#!/usr/bin/env python3
"""Makes gojuon.json: a 50音 (gojūon) kana keyboard for the azooKey app (CustardKit format).

Every hiragana has its own key — just tap, no flicking. azooKey does the kanji conversion.
Load it in azooKey: 拡張 → カスタムタブの管理 → URLから読み込む
"""
import json

KANA = [  # rows = vowels, columns = あ か さ た な は ま や ら わ
    ["あ", "か", "さ", "た", "な", "は", "ま", "や", "ら", "わ"],
    ["い", "き", "し", "ち", "に", "ひ", "み", "「", "り", "を"],
    ["う", "く", "す", "つ", "ぬ", "ふ", "む", "ゆ", "る", "ん"],
    ["え", "け", "せ", "て", "ね", "へ", "め", "」", "れ", "ー"],
    ["お", "こ", "そ", "と", "の", "ほ", "も", "よ", "ろ", "？"],
]


def no_longpress():
    return {"duration": "normal", "start": [], "repeat": []}


def custom(label, color, press, longpress=None, image=False):
    return {
        "design": {
            "label": {"type": "system_image", "system_image": label} if image else {"type": "text", "text": label},
            "color": color,
        },
        "press_actions": press,
        "longpress_actions": longpress or no_longpress(),
        "variations": [],
    }


def place(x, y, key, w=1, h=1, system=False):
    return {
        "specifier_type": "grid_fit",
        "specifier": {"x": x, "y": y, "width": w, "height": h},
        "key_type": "system" if system else "custom",
        "key": key,
    }


keys = []
for y, row in enumerate(KANA):
    for x, kana in enumerate(row):
        keys.append(place(x, y, custom(kana, "normal", [{"type": "input", "text": kana}])))

b = len(KANA)  # bottom row
keys += [
    place(0, b, custom("list.bullet", "special", [{"type": "toggle_tab_bar"}], image=True)),
    place(1, b, {"type": "change_keyboard"}, system=True),
    place(2, b, custom("゛゜小", "special", [{"type": "replace_default"}])),
    place(3, b, custom("、", "normal", [{"type": "input", "text": "、"}])),
    place(4, b, custom("。", "normal", [{"type": "input", "text": "。"}])),
    place(5, b, {"type": "next_candidate"}, w=2, system=True),
    place(7, b, custom("delete.left", "special", [{"type": "delete", "count": 1}],
                       longpress={"duration": "normal", "start": [], "repeat": [{"type": "delete", "count": 1}]},
                       image=True)),
    place(8, b, {"type": "enter"}, w=2, system=True),
]

custard = {
    "identifier": "mingala_gojuon",
    "language": "ja_JP",
    "input_style": "direct",
    "metadata": {"custard_version": "1.0", "display_name": "50音"},
    "interface": {
        "key_style": "tenkey_style",
        "key_layout": {"type": "grid_fit", "row_count": 10, "column_count": len(KANA) + 1},
        "keys": keys,
    },
}

with open("gojuon.json", "w", encoding="utf-8") as f:
    json.dump(custard, f, ensure_ascii=False, indent=1)
print("keys:", len(keys))
