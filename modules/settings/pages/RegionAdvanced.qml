// Language & region > Advanced: how data sizes are written.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Advanced"

    SectionHeader { text: "Units" }
    RowGroup {
        SelectRow {
            settingPath: "region.dataUnits"
            settingId: "reg.data"
            label: "Data sizes"; subtext: "For network speeds."
            options: [{ value: "binary", label: "Binary (KiB, MiB)" }, { value: "decimal", label: "Decimal (KB, MB)" }]
            current: Settings.region.dataUnits
            onPicked: v => Settings.set("region", "dataUnits", v)
        }
    }
}
