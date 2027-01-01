import QtQuick 2.0

// one zhuyin sign, centred; the tones are small and high up in the font, so they are drawn larger and lower
Item {
    id: item
    property string sign
    property alias color: glyph.color
    property int size
    readonly property bool tone: "ˊˇˋ˙".indexOf(sign) >= 0
    Text {
        id: glyph
        anchors.centerIn: parent
        anchors.verticalCenterOffset: item.tone ? item.size * 0.8 : 0
        text: item.sign === "ㄧ" ? "一" : item.sign           // upright in the font; the character for "one" is the lying form
        font.family: "GM Sans UI Global Condensed"
        font.pixelSize: item.size * (item.tone ? 2.6 : 1.1)
    }
}
