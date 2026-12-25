// Lock Screen > Widgets > Your picture
import qs.modules.settings
import qs.services

PageBase {
    id: page
    title: "Your picture"
    stickyHeight: height - 120
    sticky: FacePicker { anchors.fill: parent; onDone: SettingsState.popPage() }
}
