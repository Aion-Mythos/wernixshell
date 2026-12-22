// The body of a floating panel in the Settings look: one flat, slightly see-through surface (a step above the page in dark
// themes, the lightest one in light themes) with a hairline outline. Quick and the launcher both use it.
import QtQuick
import qs.services

Rectangle {
    id: surface
    radius: Theme.radius(28)
    color: Qt.alpha(Theme.themeMode === "light" ? Theme.surfaceLowest : Theme.surface, 0.96 * Theme.opacity)
    border { width: 1; color: Qt.alpha(Theme.text, Theme.themeMode === "light" ? 0.14 : 0.12) }
}
