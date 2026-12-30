# The zhuyin mode of the factory keyboard, as changes by line number to KeyboardWidget.qml of firmware 44.07.33.32
# (install.sh checks the file before and after). The factory's file itself is not part of this project.
40a\
    // zhuyin mode (ZhuyinItem.qml); it starts switched on when the menus are in Chinese\
    property bool zhuyin: false\
    property bool zhuyinSet: false\
    property bool zhuyinActive: zhuyin \&\& !isChinaKBD \&\& !prKeyboardRestricted \&\& prKeyboardState === HMIBWEnum.KB_STATE_ABC\
    function zhuyinStart() { if (!zhuyinSet \&\& prSystemLanguage === EnumQML.LANG_TRADITIONAL_CHINESE) { zhuyin = true; zhuyinSet = true } }\
    onPrSystemLanguageChanged: zhuyinStart()\
    Component.onCompleted: zhuyinStart()\

245a\
                opacity: !zhuyinActive || index === 0 || index === 3 ? 1 : 0
261a\
        opacity: zhuyinActive ? 0 : 1\
        enabled: !zhuyinActive
314s/visible: /&!zhuyinActive \&\& /
322s/visible: /&!zhuyinActive \&\& /
368s/$/ - (zhuyinToggle.visible ? helper.regularKeyWidth : 0) + (zhuyinActive ? 2 * helper.regularKeyWidth : 0)/
373s/prSpaceText/zhuyinActive ? (zhuyinItem.composing ? "一聲" : "空白") : &/
380a\
        LabelButton {\
            id: zhuyinToggle\
            height: parent.height\
            width: helper.regularKeyWidth\
            text: zhuyin ? "ABC" : "注音"\
            visible: !isChinaKBD \&\& !prKeyboardRestricted \&\& prKeyboardState == HMIBWEnum.KB_STATE_ABC\
            onClicked: { zhuyinItem.clear(); zhuyinSet = true; zhuyin = !zhuyin }\
        }\

433a\
    ZhuyinItem {\
        id: zhuyinItem\
        anchors.left: parent.left\
        anchors.top: parent.top\
        width: parent.width\
        height: 3 * Math.round(idHMI_2115Skin.height/4)\
        visible: zhuyinActive\
        z: 10\
        onType: sgnEVKeyPressed(text)\
    }\

473a\
        if (zhuyinActive \&\& zhuyinItem.press(key)) return
620a\
        zhuyinItem.clear()
