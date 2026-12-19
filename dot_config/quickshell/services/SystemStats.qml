// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Adapted: GPU from amdgpu sysfs (busy %, VRAM, hwmon temperature), NVIDIA via
// nvidia-smi only when there is no AMD card; CPU sensor found by driver name.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SystemStats — CPU and RAM usage, the uptime and the OS name, read straight from
// /proc and /etc/os-release. CPU usage is the busy share of the jiffies between
// two reads. Polls only while `running` is true (the Dashboard binds it to its
// visibility).
// `detailed` adds what only the Performance tab shows: CPU temperature (hwmon),
// the GPU (amdgpu sysfs, or nvidia-smi; skipped while the card sleeps so polling
// never wakes it), root filesystem usage (df) and network throughput (/proc/net/dev).

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int interval:         4000
    readonly property int detailedInterval: 2000
    readonly property int diskInterval:     30000
    readonly property int historyLength:    30    // network samples kept for the graph
    readonly property string diskMount:     "/"

    // Virtual interfaces would count traffic twice (VPN) or not at all (lo)
    readonly property var netIgnore: /^(lo|tailscale|tun|wg|docker|veth|br-|virbr)/

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running:  false
    property bool detailed: false

    property int  cpu:     0
    property int  ram:     0
    property real ramUsedKb:  0
    property real ramTotalKb: 0
    property int  uptime:  0   // seconds since boot

    property real cpuTemp: NaN   // °C

    property string gpuName:    ""
    property bool   gpuAsleep:  false
    property real   gpu:        NaN   // percent
    property real   gpuTemp:    NaN   // °C
    property real   gpuMemUsed:  0    // MiB
    property real   gpuMemTotal: 0

    property real diskUsed:  0   // bytes (root filesystem)
    property real diskTotal: 0
    // Every mounted drive once (subvolumes of one partition count once):
    // [{ name, mount, used, total }], the system drive first
    property var disks: []

    property real netDown:      0   // bytes per second
    property real netUp:        0
    property real netDownTotal: 0   // bytes since the shell started
    property real netUpTotal:   0
    property var  netDownHistory: []
    property var  netUpHistory:   []

    readonly property string osName: (osFile.text().match(/^NAME="?([^"\n]+)"?/m) || [])[1] || "Linux"

    // "Intel Core i7-13700HX" from "13th Gen Intel(R) Core(TM) i7-13700HX"
    readonly property string cpuName: {
        const raw = (cpuInfoFile.text().match(/^model name\s*:\s*(.+)$/m) || [])[1] || "CPU"
        return raw.replace(/\(R\)|\(TM\)|CPU|Processor|\d+th Gen |\d+-Core/g, "")
                  .replace(/@.*$/, "").replace(/\s+/g, " ").trim()
    }

    // "3 h 12 min", "2 d 5 h", "12 min"
    readonly property string uptimeShort: {
        const d = Math.floor(root.uptime / 86400)
        const h = Math.floor(root.uptime % 86400 / 3600)
        const m = Math.floor(root.uptime % 3600 / 60)
        if (d > 0) return d + " d " + h + " h"
        if (h > 0) return h + " h " + m + " min"
        return m + " min"
    }

    // "1.4 MB/s", "512 KB", "3.2 GB"
    function formatBytes(b, perSecond) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1024 && i < units.length - 1) { b /= 1024; i++ }
        return (i === 0 ? Math.round(b) : b.toFixed(b < 10 ? 1 : 0)) + " " + units[i] + (perSecond ? "/s" : "")
    }

    property real _prevIdle:  0
    property real _prevTotal: 0
    property real _prevRx:    -1
    property real _prevTx:    -1
    property real _prevNetMs: 0
    property real _baseRx:    -1
    property real _baseTx:    -1

    // blockLoading: reload() reads synchronously, so sample() sees fresh text
    FileView { id: statFile;    path: "/proc/stat";       blockLoading: true }
    FileView { id: memFile;     path: "/proc/meminfo";    blockLoading: true }
    FileView { id: upFile;      path: "/proc/uptime";     blockLoading: true }
    FileView { id: netFile;     path: "/proc/net/dev";    blockLoading: true }
    FileView { id: osFile;      path: "/etc/os-release";  blockLoading: true }
    FileView { id: cpuInfoFile; path: "/proc/cpuinfo";    blockLoading: true }
    FileView { id: cpuTempFile; path: root._cpuTempPath;  blockLoading: true }
    // GPU: the amdgpu card's device folder ("" = none), its hwmon temperature,
    // or "nvidia" when only nvidia-smi is there
    property string _gpuDev: ""
    property string _gpuTempPath: ""
    property bool   _nvidia: false
    FileView { id: gpuPmFile;   path: root._gpuDev ? root._gpuDev + "/power/runtime_status" : ""; blockLoading: true; printErrors: false }
    FileView { id: gpuBusyFile; path: root._gpuDev ? root._gpuDev + "/gpu_busy_percent" : "";     blockLoading: true; printErrors: false }
    FileView { id: vramUsed;    path: root._gpuDev ? root._gpuDev + "/mem_info_vram_used" : "";   blockLoading: true; printErrors: false }
    FileView { id: vramTotal;   path: root._gpuDev ? root._gpuDev + "/mem_info_vram_total" : "";  blockLoading: true; printErrors: false }
    FileView { id: gpuTempFile; path: root._gpuTempPath;                                          blockLoading: true; printErrors: false }

    // hwmon numbers change between boots, so sensors are found by driver name
    property string _cpuTempPath: ""
    Process {
        running: true
        command: ["sh", "-c", `
            for h in /sys/class/hwmon/hwmon*; do
                case "$(cat $h/name)" in k10temp|zenpower|coretemp) echo "CPU $h/temp1_input"; break;; esac
            done
            for c in /sys/class/drm/card*/device; do
                [ -f "$c/gpu_busy_percent" ] || continue
                c=$(readlink -f "$c"); echo "DEV $c"
                for h in "$c"/hwmon/hwmon*; do [ -f "$h/temp1_input" ] && echo "GTEMP $h/temp1_input" && break; done
                echo "NAME $(lspci -s "\${c##*/}" 2>/dev/null | sed -E 's/.*\\[([^]]*)\\][^[]*$/\\1/; s/^.*: //')"
                exit
            done
            command -v nvidia-smi >/dev/null && echo NVIDIA`]
        stdout: StdioCollector {
            onStreamFinished: String(text).split("\n").forEach(l => {
                const i = l.indexOf(" "), k = l.slice(0, i), v = l.slice(i + 1).trim()
                if (k === "CPU") root._cpuTempPath = v
                else if (k === "DEV") root._gpuDev = v
                else if (k === "GTEMP") root._gpuTempPath = v
                else if (k === "NAME") root.gpuName = v.replace(/^Radeon /, "Radeon ")
                else if (l.trim() === "NVIDIA") root._nvidia = true
            })
        }
    }
    readonly property bool hasGpu: _gpuDev !== "" || _nvidia

    Timer {
        interval:         root.detailed ? root.detailedInterval : root.interval
        repeat:           true
        running:          root.running
        triggeredOnStart: true
        onTriggered:      root.sample()
    }

    Timer {
        interval:         root.diskInterval
        repeat:           true
        running:          root.running && root.detailed
        triggeredOnStart: true
        onTriggered:      dfProc.running = true
    }

    // ── SAMPLING ──────────────────────────────────────────────────────────────
    function sample() {
        statFile.reload()
        memFile.reload()
        upFile.reload()
        root.uptime = Math.floor(Number(upFile.text().split(" ")[0]) || 0)

        // "cpu  user nice system idle iowait irq softirq steal ..."
        const parts = statFile.text().split("\n")[0].trim().split(/\s+/)
        const idle  = Number(parts[4]) + Number(parts[5])
        const total = parts.slice(1).reduce((s, v) => s + Number(v), 0)
        if (!isNaN(idle) && !isNaN(total)) {
            const diff = total - root._prevTotal
            if (diff > 0)   // the first read gives the average since boot
                root.cpu = Math.round((1 - (idle - root._prevIdle) / diff) * 100)
            root._prevIdle  = idle
            root._prevTotal = total
        }

        const mem     = memFile.text()
        const totalKb = Number((mem.match(/MemTotal:\s+(\d+)/)     || [])[1] || 0)
        const availKb = Number((mem.match(/MemAvailable:\s+(\d+)/) || [])[1] || 0)
        if (totalKb > 0) {
            root.ramTotalKb = totalKb
            root.ramUsedKb  = totalKb - availKb
            root.ram        = Math.round((totalKb - availKb) / totalKb * 100)
        }

        if (root.detailed) root.sampleDetailed()
    }

    function sampleDetailed() {
        if (root._cpuTempPath !== "") {
            cpuTempFile.reload()
            const milli = Number(cpuTempFile.text())
            root.cpuTemp = milli > 0 ? milli / 1000 : NaN
        }

        if (root._gpuDev !== "") {
            gpuPmFile.reload()
            root.gpuAsleep = gpuPmFile.text().trim() === "suspended"
            if (!root.gpuAsleep) {
                gpuBusyFile.reload(); vramUsed.reload(); vramTotal.reload(); gpuTempFile.reload()
                root.gpu         = Number(gpuBusyFile.text())
                root.gpuMemUsed  = Number(vramUsed.text()) / 1048576
                root.gpuMemTotal = Number(vramTotal.text()) / 1048576
                const t = Number(gpuTempFile.text())
                root.gpuTemp     = t > 0 ? t / 1000 : NaN
            }
        } else if (root._nvidia && !gpuProc.running) {
            gpuProc.running = true
        }

        root.sampleNetwork()
    }

    function sampleNetwork() {
        netFile.reload()
        let rx = 0, tx = 0
        for (const line of netFile.text().split("\n").slice(2)) {
            const m = line.trim().match(/^([^:]+):\s*(.*)$/)
            if (!m || root.netIgnore.test(m[1])) continue
            const f = m[2].split(/\s+/)
            rx += Number(f[0]) || 0
            tx += Number(f[8]) || 0
        }

        const now = Date.now()
        if (root._baseRx < 0) { root._baseRx = rx; root._baseTx = tx }
        root.netDownTotal = rx - root._baseRx
        root.netUpTotal   = tx - root._baseTx

        if (root._prevRx >= 0) {
            const secs = Math.max(0.001, (now - root._prevNetMs) / 1000)
            root.netDown = Math.max(0, (rx - root._prevRx) / secs)
            root.netUp   = Math.max(0, (tx - root._prevTx) / secs)
            root.netDownHistory = root.netDownHistory.concat([root.netDown]).slice(-root.historyLength)
            root.netUpHistory   = root.netUpHistory.concat([root.netUp]).slice(-root.historyLength)
        }
        root._prevRx    = rx
        root._prevTx    = tx
        root._prevNetMs = now
    }

    // The graph starts over each time the Performance tab opens
    onDetailedChanged: if (!detailed) {
        root._prevRx = -1
        root._prevTx = -1
        root.netDownHistory = []
        root.netUpHistory   = []
    }

    // ── GPU ───────────────────────────────────────────────────────────────────
    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total",
                  "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/\s*,\s*/)
                if (f.length < 5) return
                root.gpuName     = f[0].replace(/^NVIDIA (GeForce )?/, "").replace(/ Laptop GPU$/, "")
                root.gpu         = Number(f[1])
                root.gpuTemp     = Number(f[2])
                root.gpuMemUsed  = Number(f[3])
                root.gpuMemTotal = Number(f[4])
            }
        }
    }

    // ── DISK ──────────────────────────────────────────────────────────────────
    Process {
        id: dfProc
        command: ["sh", "-c", "df -B1 --output=source,target,size,used -x tmpfs -x devtmpfs -x efivarfs -x vfat -x overlay -x squashfs | tail -n +2"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}, list = []
                String(text).trim().split("\n").forEach(l => {
                    const f = l.trim().split(/\s+/)
                    if (f.length < 4 || seen[f[0]] || !f[0].startsWith("/dev/")) return
                    seen[f[0]] = true
                    const mount = f[1]
                    const base = mount.split("/").pop()
                    list.push({ mount: mount, total: Number(f[2]) || 0, used: Number(f[3]) || 0,
                                name: mount === "/" ? "System" : base.charAt(0).toUpperCase() + base.slice(1) })
                })
                list.sort((a, b) => (b.mount === "/") - (a.mount === "/") || a.mount.localeCompare(b.mount))
                root.disks = list
                const rootDisk = list.find(d => d.mount === "/")
                if (rootDisk) { root.diskTotal = rootDisk.total; root.diskUsed = rootDisk.used }
            }
        }
    }
}
