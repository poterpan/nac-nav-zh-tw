# The zhuyin mode of the factory keyboard, as changes by line number to KeyboardWidget.qml of firmware 44.07.33.32
# (install.sh checks the file before and after). The factory's file itself is not part of this project.
40a\
    // 注音 is a choice in the list of keyboard languages (KeyboardLanguageScreen), kept by the factory's own setting as Traditional Chinese.\
    // English is what that setting holds when nobody has chosen: with Chinese menus it means 注音, until English is chosen in the list.\
    property bool englishChosen: false\
    property bool zhuyinChosen: prKeyboardLanguage === EnumQML.LANG_TRADITIONAL_CHINESE || (prKeyboardLanguage === EnumQML.LANG_ENGLISH \&\& prSystemLanguage === EnumQML.LANG_TRADITIONAL_CHINESE \&\& !englishChosen)\
    property bool latin: false                // the key 中/英: letters, with 注音 still the chosen keyboard\
    property bool zhuyinActive: zhuyinChosen \&\& !latin \&\& !isChinaKBD \&\& !prKeyboardRestricted \&\& prKeyboardState === HMIBWEnum.KB_STATE_ABC\
    // Traditional Chinese has no letters of its own in the factory keyboard, it keeps those of the language before: English goes first\
    property bool zhuyinNext: false\
    function choose(language) {\
        zhuyinItem.clear(); latin = false\
        englishChosen = language === EnumQML.LANG_ENGLISH\
        zhuyinNext = language === EnumQML.LANG_TRADITIONAL_CHINESE \&\& prKeyboardLanguage !== EnumQML.LANG_ENGLISH \&\& prKeyboardLanguage !== language\
        idPrivate.setKeyboardLanguagePersistency(zhuyinNext ? EnumQML.LANG_ENGLISH : language)\
    }\
    onPrKeyboardLanguageChanged: if (zhuyinNext \&\& prKeyboardLanguage === EnumQML.LANG_ENGLISH) { zhuyinNext = false; idPrivate.setKeyboardLanguagePersistency(EnumQML.LANG_TRADITIONAL_CHINESE) }\

225s/idPrivate.setKeyboardLanguagePersistency(/choose(/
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
            text: "中/英"\
            visible: zhuyinChosen \&\& !isChinaKBD \&\& !prKeyboardRestricted \&\& prKeyboardState == HMIBWEnum.KB_STATE_ABC\
            onClicked: { zhuyinItem.clear(); latin = !latin }\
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
