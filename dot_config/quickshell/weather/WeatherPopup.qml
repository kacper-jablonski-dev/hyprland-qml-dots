import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// Weather details under the weather pill: now, the next 24 h in 3 h steps,
// and 5 days. Click outside or Esc closes it.
PanelWindow {
    id: popup
    required property Item anchorItem
    required property var barWindow

    screen: barWindow.screen
    anchors { top: true; right: true }
    margins.top: 8
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(8, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-weather"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    PanelWindow {
        screen: popup.screen
        visible: popup.visible
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-click-catcher"
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: popup.visible = false }
    }

    readonly property var w: Svc.Weather

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: content.implicitHeight + 32
        radius: Theme.radiusOuter
        color: Qt.alpha(Theme.bgCard, 0.97)
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: popup.visible = false

        Column {
            id: content
            x: 18; y: 16
            width: parent.width - 36
            spacing: 14

            // Error
            Text {
                visible: popup.w.error !== ""
                width: parent.width
                wrapMode: Text.Wrap
                text: popup.w.error === "Invalid API key"
                      ? "OpenWeatherMap doesn't accept the key yet. New keys can take up to 2 hours to start working."
                      : popup.w.error
                font.family: Theme.textFont; font.pixelSize: 13
                color: Theme.accentRed
            }

            // Now
            Row {
                visible: popup.w.ready && popup.w.error === ""
                spacing: 14
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: popup.w.glyph(popup.w.icon)
                    font.family: Theme.iconFont; font.pixelSize: 46
                    color: Theme.accent
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        text: popup.w.place
                        font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                        color: Theme.accent
                    }
                    Text {
                        text: Math.round(popup.w.temp) + popup.w.unitSign
                        font.family: Theme.textFont; font.pixelSize: 30; font.weight: 800
                        color: Theme.fgMain
                    }
                    Text {
                        text: popup.w.description.charAt(0).toUpperCase() + popup.w.description.slice(1)
                              + " · feels " + Math.round(popup.w.feels) + "°"
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Theme.fgMuted
                    }
                }
            }

            // Details row
            Row {
                visible: popup.w.ready && popup.w.error === ""
                spacing: 16
                Repeater {
                    model: popup.w.ready ? [
                        { g: "\u{F058E}", t: popup.w.humidity + "%" },
                        { g: "\u{F059D}", t: Math.round(popup.w.wind * (popup.w.units === "imperial" ? 1 : 3.6)) + (popup.w.units === "imperial" ? " mph" : " km/h") },
                        { g: "\u{F059C}", t: Qt.formatTime(popup.w.sunrise, "HH:mm") },
                        { g: "\u{F059B}", t: Qt.formatTime(popup.w.sunset, "HH:mm") }
                    ] : []
                    Row {
                        required property var modelData
                        spacing: 5
                        Text { text: modelData.g; font.family: Theme.iconFont; font.pixelSize: 14; color: Theme.accentBlue; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.t; font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600; color: Theme.fgMain; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }

            // Next 24 h
            Rectangle {
                visible: popup.w.hours.length > 0 && popup.w.error === ""
                width: parent.width
                height: 82
                radius: Theme.radiusInner
                color: Theme.bgItem
                Row {
                    anchors.centerIn: parent
                    Repeater {
                        model: popup.w.hours
                        Column {
                            required property var modelData
                            width: (content.width - 8) / 8
                            spacing: 4
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(modelData.time, "HH"); font.family: Theme.textFont; font.pixelSize: 11; color: Theme.fgMuted }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: popup.w.glyph(modelData.icon); font.family: Theme.iconFont; font.pixelSize: 18; color: Theme.accent }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.temp) + "°"; font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700; color: Theme.fgMain }
                        }
                    }
                }
            }

            // 5 days
            Column {
                visible: popup.w.days.length > 0 && popup.w.error === ""
                width: parent.width
                spacing: 4
                Repeater {
                    model: popup.w.days
                    Item {
                        required property var modelData
                        required property int index
                        width: content.width
                        height: 26
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: index === 0 ? "Today" : Qt.formatDate(modelData.date, "dddd")
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                            color: Theme.fgMain
                        }
                        Text {
                            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
                            text: popup.w.glyph(modelData.icon)
                            font.family: Theme.iconFont; font.pixelSize: 16
                            color: Theme.accent
                        }
                        Text {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            textFormat: Text.StyledText
                            text: "<font color='" + Theme.fgMuted + "'>" + Math.round(modelData.min) + "°</font>  " + Math.round(modelData.max) + "°"
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                            color: Theme.fgMain
                        }
                    }
                }
            }

            Text {
                visible: popup.w.ready
                text: "Updated " + Qt.formatTime(popup.w.updated, "HH:mm") + " · OpenWeatherMap"
                font.family: Theme.textFont; font.pixelSize: 10
                color: Theme.fgMuted
            }
        }
    }
}
