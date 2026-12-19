import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../../services" as Svc

// Dashboard → System: CPU and GPU cards, memory and storage, network graph.
// Cards from quickshell-dots by Juliuszjk (AGPL-3.0), stacked for the narrow
// dashboard. SystemStats polls only while this page exists.
ColumnLayout {
    id: page
    spacing: Theme.gapCard

    Component.onCompleted: { Svc.SystemStats.detailed = true; Svc.SystemStats.running = true }
    Component.onDestruction: { Svc.SystemStats.detailed = false; Svc.SystemStats.running = false }

    HeroCard {
        Layout.fillWidth: true
        icon:        "\u{F0EE0}"
        label:       "CPU"
        subLabel:    Svc.SystemStats.cpuName
        usage:       Svc.SystemStats.cpu / 100
        temperature: Svc.SystemStats.cpuTemp
        accent:      Theme.accent
    }
    HeroCard {
        visible: Svc.SystemStats.hasGpu
        Layout.fillWidth: true
        icon:        "\u{F08AE}"
        label:       "GPU"
        // Memory first: the model name is long and gets cut off
        subLabel:    Svc.SystemStats.gpuAsleep ? "Asleep (not polled)"
            : (Svc.SystemStats.gpuMemTotal > 0
                 ? (Svc.SystemStats.gpuMemUsed / 1024).toFixed(1) + " / " + Math.round(Svc.SystemStats.gpuMemTotal / 1024) + " GB · "
                 : "") + (Svc.SystemStats.gpuName || "GPU")
        usage:       Svc.SystemStats.gpuAsleep ? NaN : Svc.SystemStats.gpu / 100
        temperature: Svc.SystemStats.gpuAsleep ? NaN : Svc.SystemStats.gpuTemp
        accent:      Theme.accentBlue
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gapCard
        MemoryCard  { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
        StorageCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
    }
    NetworkCard {
        Layout.fillWidth: true
        Layout.preferredHeight: 200
    }
}
