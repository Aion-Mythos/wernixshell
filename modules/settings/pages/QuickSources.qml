// Quick > Sources: switch each source on or off and put the ones you use most first. The groups of results appear in
// this order (a group with an exact match still jumps ahead of the others).
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/QuickSources.js" as Sources

PageBase {
    id: page
    title: "Sources"

    readonly property var on: Settings.quick.sources.filter(id => Sources.byId(id) !== null)
    readonly property var off: Sources.defaults().filter(id => !on.includes(id))

    function save(list) { Settings.set("quick", "sources", list); }
    function toggle(id) { save(on.includes(id) ? on.filter(x => x !== id) : [...on, id]); }
    function move(id, step) {
        const list = on.slice(), i = list.indexOf(id), j = i + step;
        if (i < 0 || j < 0 || j >= list.length) return;
        list.splice(i, 1);
        list.splice(j, 0, id);
        save(list);
    }

    SectionHeader { text: "On"; description: "Searched, in this order." }
    RowGroup {
        Repeater {
            model: page.on
            SourceRow {
                id: src
                required property string modelData
                required property int index
                readonly property var info: Sources.byId(modelData)
                settingId: index === 0 ? "quick.sourceList" : ""
                icon: info.icon; label: info.name; subtext: info.about
                checked: true
                canMoveUp: index > 0
                canMoveDown: index < page.on.length - 1
                onToggled: page.toggle(modelData)
                onMoved: step => page.move(modelData, step)
            }
        }
    }
    SectionHeader { visible: page.off.length > 0; text: "Off" }
    RowGroup {
        visible: page.off.length > 0
        Repeater {
            model: page.off
            SourceRow {
                required property string modelData
                readonly property var info: Sources.byId(modelData)
                icon: info.icon; label: info.name; subtext: info.about
                checked: false
                onToggled: page.toggle(modelData)
            }
        }
    }
    SectionHeader { text: "Reset" }
    RowGroup {
        ActionRow {
            label: "Default sources"; subtext: "Everything on, in the original order."
            buttonText: "Reset"
            onActivated: Settings.reset("quick", "sources")
        }
    }
}
