# 注音 as the first entry of the factory's list of keyboard languages, as changes by line number to KeyboardLanguageScreen.qml
# of firmware 44.07.33.32 (install.sh checks the file before and after).
4a\
import QtQml 2.1
9c\
    // the factory's list, with 注音 before it: kept as the keyboard language Traditional Chinese (EnumQML, 10)\
    property var prModel\
    model: ListModel {\
        id: languages\
        ListElement { languageTextIDRole: "注音"; flagIconSourceRole: "1257_Taiwan"; keyboardLanguageRole: 10 }\
    }\
    property QtObject factoryLanguages: Instantiator {\
        model: keyboardLanguageScreen.prModel\
        delegate: QtObject { property string name: model.languageTextIDRole; property string flag: model.flagIconSourceRole; property int language: model.keyboardLanguageRole }\
        onObjectAdded: languages.insert(index + 1, { languageTextIDRole: object.name, flagIconSourceRole: object.flag, keyboardLanguageRole: object.language })\
    }
