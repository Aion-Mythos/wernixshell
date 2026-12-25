// The one drawer beside the rail. Every panel that opens there says its name here, and the others close.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    signal opening(string name)
    signal closing(string name)
}
