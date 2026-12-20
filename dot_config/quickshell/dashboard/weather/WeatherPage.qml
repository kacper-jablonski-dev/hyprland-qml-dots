// Layout from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import QtQuick.Layouts
import "../../services" as Svc
import "../../theme.js" as Theme
import "../system" as Sys

// Dashboard → Weather: now on the left (big temperature, description, feels
// like / high / low, humidity, wind, sunrise / sunset); on the right the next
// 24 hours, then the daily highs and lows as a curve (Svc.Weather, OpenWeatherMap).
RowLayout {
    id: root
    spacing: Theme.gapCard

    readonly property var w: Svc.Weather
    readonly property var today: root.w.days.length > 0 ? root.w.days[0] : null
    readonly property string unit: root.w.units === "imperial" ? " mph" : " m/s"

    Component.onCompleted: root.w.refresh()

    function clock(d) { return d ? Qt.formatTime(d, "HH:mm") : "--:--" }

    // Not set up / failed: one message instead of empty cards
    Sys.Tile {
        visible: !root.w.ready
        Layout.fillWidth: true
        Layout.preferredHeight: 160
        Text {
            anchors.centerIn: parent
            text: root.w.error || "Loading…"
            font.family: Theme.textFont; font.pixelSize: 13
            color: Theme.fgMuted
        }
    }

    // ── NOW ──
    Sys.Tile {
        visible: root.w.ready
        Layout.preferredWidth: 300
        Layout.fillHeight: true

        ColumnLayout {
            anchors { fill: parent; margins: 22 }
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: root.w.place + " · " + Qt.locale("en_GB").toString(new Date(), "dddd, d MMMM")
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 13
                color: Theme.fgMuted
            }

            RowLayout {
                Layout.topMargin: 6
                spacing: 14
                // Thin number with a raised degree sign
                Row {
                    Text {
                        text: Math.round(root.w.temp)
                        font.family: Theme.textFont; font.pixelSize: 80; font.weight: 300; font.letterSpacing: -2
                        color: Theme.fgMain
                    }
                    Text {
                        y: 10
                        text: "°"
                        font.family: Theme.textFont; font.pixelSize: 32
                        color: Theme.fgMuted
                    }
                }
                Text {
                    text: root.w.glyph(root.w.icon)
                    font.family: Theme.iconFont; font.pixelSize: 52
                    color: Theme.accentBlue
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.w.description.charAt(0).toUpperCase() + root.w.description.slice(1)
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 16
                color: Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text: "Feels like " + Math.round(root.w.feels) + "°"
                      + (root.today ? " · H " + Math.round(root.today.max) + "° L " + Math.round(root.today.min) + "°" : "")
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 13
                color: Theme.fgMuted
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 12 }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.outline }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 7
                Repeater {
                    model: [
                        { label: "Humidity", value: root.w.humidity + " %" },
                        { label: "Wind", value: root.w.wind.toFixed(1) + root.unit },
                        { label: "Sunrise / sunset", value: root.clock(root.w.sunrise) + " / " + root.clock(root.w.sunset) }
                    ]
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: parent.modelData.label
                            font.family: Theme.textFont; font.pixelSize: 13
                            color: Theme.fgMuted
                        }
                        Text {
                            text: parent.modelData.value
                            font.family: Theme.textFont; font.pixelSize: 13; font.features: { "tnum": 1 }
                            color: Theme.fgMain
                        }
                    }
                }
            }
        }
    }

    // ── FORECAST ──
    ColumnLayout {
        visible: root.w.ready
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Theme.gapCard

        // Next 24 hours, every 3 h
        Sys.Tile {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            Row {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                Repeater {
                    model: root.w.hours
                    Column {
                        required property var modelData
                        required property int index
                        width: parent.width / Math.max(1, root.w.hours.length)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: index === 0 ? "Now" : Qt.formatTime(modelData.time, "HH:mm")
                            font.family: Theme.textFont; font.pixelSize: 12
                            color: index === 0 ? Theme.accent : Theme.fgMuted
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.w.glyph(modelData.icon)
                            font.family: Theme.iconFont; font.pixelSize: 20
                            color: modelData.icon.startsWith("01") ? Theme.accent : Theme.accentBlue
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Math.round(modelData.temp) + "°"
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                            color: Theme.fgMain
                        }
                    }
                }
            }
        }

        // Daily highs and lows
        Sys.Tile {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 250
            ColumnLayout {
                anchors { fill: parent; margins: 16; topMargin: 14 }
                spacing: 4
                Text {
                    text: root.w.days.length + "-day forecast"
                    visible: root.w.days.length > 0
                    font.family: Theme.textFont; font.pixelSize: 12; font.capitalization: Font.AllUppercase; font.letterSpacing: 1
                    color: Theme.fgMuted
                }
                ForecastGraph {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    days: root.w.days
                }
            }
        }
    }
}
