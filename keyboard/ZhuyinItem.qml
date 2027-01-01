import QtQuick 2.0
import UiKit 1.0
import "zhuyin-data.js" as Words

// Zhuyin input for the factory keyboard: four rows of keys (the usual arrangement) and, while something is being
// typed, a line of candidates above them. Tones may be left out, and a syllable may be only its first sign.
Item {
    id: root
    signal type(string text)
    property var syllables: []
    property bool composing: syllables.length > 0
    property var found: []
    readonly property string tones: "ˊˇˋ˙"
    // a font of the unit whose signs are as plain as its Chinese characters; Peugeot's has them in brush style. Missing: Qt takes another
    readonly property string signFont: "GM Sans UI Global Condensed"
    function shown(s) { return s.replace(/ㄧ/g, "一") }      // the font draws this sign upright; the character for "one" is the lying form

    function kind(c) { return "ㄅㄆㄇㄈㄉㄊㄋㄌㄍㄎㄏㄐㄑㄒㄓㄔㄕㄖㄗㄘㄙ".indexOf(c) >= 0 ? 0 : "ㄧㄨㄩ".indexOf(c) >= 0 ? 1 : tones.indexOf(c) >= 0 || c === "ˉ" ? 3 : 2 }
    function clear() { syllables = []; found = [] }
    // true: the key was used here
    function press(key) {
        var s = syllables.slice(), last = s.length ? s[s.length - 1] : ""
        if (key === "\u0008L") { if (!s.length) return false; clear(); return true }
        if (key === "\u0008") {
            if (!s.length) return false
            last = last.slice(0, -1); if (last) s[s.length - 1] = last; else s.pop()
        } else if (key === "\u0020") {
            if (!s.length) return false
            if (kind(last.slice(-1)) === 3) { if (found.length) choose(0); return true }
            s[s.length - 1] = last + "ˉ"
        } else {
            if (!/^[ㄅ-ㄩˊˇˋ˙]$/.test(key)) { clear(); return false }
            var k = kind(key)
            if (k === 3 && !s.length) return true
            if (k === 3) s[s.length - 1] = (kind(last.slice(-1)) === 3 ? last.slice(0, -1) : last) + key
            else if (last && kind(last.slice(-1)) < k) s[s.length - 1] = last + key
            else if (s.length < 5) s.push(key)
        }
        syllables = s; look(); return true
    }
    function look() {
        var out = [], have = {}
        if (syllables.length) {
            var d = Words.D[syllables[0].charAt(0)] || ""
            for (var n = syllables.length; n > 0 && out.length < 40; n--) {
                var p = "\\n([^ ]+)"
                for (var i = 0; i < n; i++) {
                    var y = syllables[i], t = y.slice(-1)
                    p += " " + (t === "ˉ" ? y.slice(0, -1) : kind(t) === 3 ? y : y + "[^ \\n]*")
                }
                var r = new RegExp(p + "(?=\\n)", "g"), m
                while (out.length < 40 && (m = r.exec(d))) if (!have[m[1]]) { have[m[1]] = 1; out.push({ w: m[1], n: n }) }
            }
        }
        found = out; list.contentX = 0
    }
    function choose(i) {
        var c = found[i]; if (!c) return
        syllables = syllables.slice(c.n); root.type(c.w); look()
    }

    Column {
        anchors.fill: parent
        z: 1                                                    // the bubble of a pressed key lies above the candidates
        Repeater {
            model: ["ㄅㄉˇˋㄓˊ˙ㄚㄞㄢㄦ", "ㄆㄊㄍㄐㄔㄗㄧㄛㄟㄣ", "ㄇㄋㄎㄑㄕㄘㄨㄜㄠㄤ", "ㄈㄌㄏㄒㄖㄙㄩㄝㄡㄥ"]
            Row {
                property string keys: modelData
                Repeater {
                    model: keys.length
                    Alphabetics {
                        id: signKey
                        width: Math.floor(root.width / keys.length)
                        height: Math.floor(root.height / 4)
                        property string sign: keys.charAt(index)
                        property bool tone: root.tones.indexOf(sign) >= 0
                        property bool held: false               // long pressed: the factory closes its bubble
                        text: ""                                // the signs are drawn here, in the other font
                        onPressed: held = false
                        onLongPressed: held = true
                        onClicked: root.press(sign)
                        Sign { sign: signKey.sign; color: signKey.label.color; size: Style.ambiance.global_alphanum_font_size; anchors.centerIn: parent }
                        Sign {                                  // in the factory's bubble, which stands on the key
                            visible: signKey.isClicked && !signKey.held
                            sign: signKey.sign; color: Style.ambiance.global_alphanum_font_color_up; size: Style.ambiance.global_alphanum_font_size_down
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.top; anchors.verticalCenterOffset: -ScreenInfo.dpiPx(32)
                            z: 1
                        }
                    }
                }
            }
        }
    }
    Repeater {
        model: 3
        Rectangle { width: root.width; height: Style.ambiance.global_alphanum_line_height; y: (index + 1) * Math.floor(root.height / 4); color: Style.ambiance.global_alphanum_line_color; opacity: 0.5 }
    }

    Rectangle {
        anchors.bottom: parent.top
        width: root.width
        height: ScreenInfo.dpiPx(54)
        color: "black"
        visible: root.composing
        MouseArea { anchors.fill: parent }
        Rectangle { width: parent.width; height: Style.ambiance.global_alphanum_line_height; color: Style.ambiance.global_alphanum_line_color }
        Text {
            id: typed
            anchors.left: parent.left; anchors.leftMargin: ScreenInfo.dpiPx(10); anchors.verticalCenter: parent.verticalCenter
            color: Style.ambiance.global_alphanum_font_color_up
            opacity: 0.7
            font.family: root.signFont
            font.pixelSize: ScreenInfo.dpiPx(22)
            text: root.shown(root.syllables.join(" ").replace(/ˉ/g, ""))
        }
        Flickable {
            id: list
            anchors.left: typed.right; anchors.leftMargin: ScreenInfo.dpiPx(12); anchors.right: parent.right
            height: parent.height
            contentWidth: line.width
            flickableDirection: Flickable.HorizontalFlick
            clip: true
            Row {
                id: line
                Repeater {
                    model: root.found
                    LabelButton {
                        text: modelData.w
                        height: list.height
                        width: Math.max(ScreenInfo.dpiPx(56), label.contentWidth + ScreenInfo.dpiPx(24))
                        label.elide: Text.ElideNone
                        onClicked: root.choose(index)
                    }
                }
            }
        }
    }
}
