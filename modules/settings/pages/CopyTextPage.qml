// Language & region > Copy text from the screen: the languages tesseract reads (services/ScreenText.qml). Only those that
// are installed can be chosen.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Copy text from the screen"
    Component.onCompleted: ScreenText.find()           // one may have been installed since
    readonly property bool own: Settings.capture.textLanguages.some(c => ScreenText.installed.includes(c))

    // The first choice of your own starts from the languages in use; without any left, it is the system's turn again.
    function choose(code, on) {
        const rest = ScreenText.languages.filter(c => c !== code);
        Settings.set("capture", "textLanguages", on ? [...rest, code] : rest);
    }

    SectionHeader { text: "Languages"; description: "Choose Copy text in the capture menu, then an area of the screen. Fewer languages are faster and make fewer mistakes." }
    RowGroup {
        visible: ScreenText.installed.length > 0
        ToggleRow {
            settingPath: "capture.textLanguages"
            settingId: "capture.text"
            text: "Follow the system language"
            subtext: "Together with English. " + (ScreenText.systemLanguage === "" || ScreenText.installed.includes(ScreenText.systemLanguage) ? ""
                     : ScreenText.name(ScreenText.systemLanguage) + " needs the package tesseract-data-" + ScreenText.systemLanguage + ".")
            checked: !page.own
            onToggled: v => Settings.set("capture", "textLanguages", v ? [] : ScreenText.languages)
        }
        Repeater {
            model: ScriptModel { values: ScreenText.installed }
            ToggleRow {
                required property string modelData
                text: ScreenText.name(modelData)
                checked: ScreenText.languages.includes(modelData)
                onToggled: v => page.choose(modelData, v)
            }
        }
    }
    RowGroup {
        visible: ScreenText.missing !== ""
        InfoRow { label: "Not ready yet"; subtext: ScreenText.missing + "." }
    }

    SectionHeader { text: "More languages" }
    RowGroup {
        InfoRow { label: "Install more"; subtext: "Each language is a package: tesseract-data-urd for Urdu, tesseract-data-ara for Arabic, tesseract-data-deu for German." }
    }
}
