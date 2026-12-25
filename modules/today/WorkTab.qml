// The Work view of the Today drawer: your git projects as the tall list, and under it the servers that run on this computer.
import QtQuick

Item {
    ProjectList { width: parent.width; height: servers.y - 24 }
    LocalServers { id: servers; width: parent.width; anchors.bottom: parent.bottom }
}
