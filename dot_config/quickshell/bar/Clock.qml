import QtQuick
import Quickshell
import ".."

Text {
    SystemClock { id: clock; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm")
    font.family: Theme.font
    font.pointSize: Theme.fontSize
    font.weight: Font.DemiBold
    color: Theme.text
}
