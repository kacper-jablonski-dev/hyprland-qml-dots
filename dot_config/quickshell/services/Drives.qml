pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Drives for the bar's drive menu (like KDE's Disks & Devices): internal disks
// with their mounted filesystems, and removable drives (USB sticks, SD cards,
// USB disks) with mount / unmount / eject through udisks, the same backend KDE
// uses (polkit asks for a password where udisks wants one).
// Event-driven: `udevadm monitor` prints a line per block device change; after a
// short debounce `lsblk -J` is read again. Nothing polls.
Singleton {
    id: root

    // [{ path, name, size, removable, parts: [{ path, name, fstype, size, mount, used, total, busy }] }]
    property var internal: []
    property var removable: []
    property string error: ""           // last failed action, shown in the menu
    property var busy: ({})             // device path → "mount" | "unmount" | "eject"
    signal added(string name)           // a removable drive was plugged in
    signal removed(string name)         // a removable drive was pulled out
    signal ejected(string name)         // eject finished: safe to pull out

    property var ejectedPaths: ({})     // ejected disks not yet gone from lsblk
    property var known: null            // removable disks seen so far, path → name (null before the first read)

    // ── ACTIONS ──────────────────────────────────────────────────────────────
    function mount(path)   { act(path, "mount",   ["udisksctl", "mount",   "-b", path]) }
    function unmount(path) { act(path, "unmount", ["udisksctl", "unmount", "-b", path]) }
    // Unmount every mounted filesystem of the disk, then power it off (safe to pull)
    function eject(disk) {
        const d = removable.find(x => x.path === disk)
        if (!d) return
        const script = d.parts.filter(p => p.mount !== "")
                              .map(p => `udisksctl unmount -b '${p.path}' &&`).join(" ")
                     + ` udisksctl power-off -b '${disk}'`
        act(disk, "eject", ["sh", "-c", script])
    }
    function openIn(mount, app) {
        Quickshell.execDetached(app === "yazi"
            ? ["uwsm", "app", "--", "kitty", "--class", "yazi", "yazi", mount]
            : ["uwsm", "app", "--", "dolphin", mount])
    }

    // One Process per action, so a slow unmount doesn't block a mount elsewhere
    function act(path, kind, cmd) {
        if (busy[path]) return
        error = ""
        setBusy(path, kind)
        actionComp.createObject(root, { path: path, kind: kind, command: cmd })
    }
    function setBusy(path, kind) {
        const b = Object.assign({}, busy)
        if (kind) b[path] = kind; else delete b[path]
        busy = b
    }
    Component {
        id: actionComp
        Process {
            id: proc
            property string path
            property string kind
            running: true
            stderr: StdioCollector { id: err }
            onExited: code => {
                root.setBusy(proc.path, "")
                if (code === 0 && proc.kind === "eject") {
                    root.ejectedPaths[proc.path] = true
                    root.ejected(root.removable.find(d => d.path === proc.path)?.name ?? proc.path)
                }
                if (code !== 0) {
                    // udisksctl: "Error unmounting /dev/sdb1: GDBus.Error:…: Target is busy" → the useful tail
                    const msg = err.text.trim().split("\n").pop().replace(/^.*GDBus\.Error:[^:]*:\s*/, "")
                    root.error = `${proc.kind} failed: ${msg || "exit " + code}`
                }
                root.refresh()
                proc.destroy()
            }
        }
    }

    // ── READ ─────────────────────────────────────────────────────────────────
    function refresh() { if (!lsblk.running) lsblk.running = true; else again = true }
    property bool again: false

    // Partition types that are never worth showing (boot / reserved / recovery)
    readonly property var hiddenTypes: ["EFI System", "Microsoft reserved", "BIOS boot",
                                        "Windows recovery environment"]

    function partOf(x) {
        const mps = (x.mountpoints || []).filter(m => m)
        // btrfs subvolumes: one partition, many mountpoints; "/" wins, else the shortest
        const mount = mps.includes("/") ? "/" : mps.sort((a, b) => a.length - b.length)[0] || ""
        return {
            path: x.path,
            name: x.label || (mount === "/" ? "System" : mount ? mount.split("/").pop() : x.fstype.toUpperCase() + " volume"),
            fstype: x.fstype,
            size: Number(x.size) || 0,
            mount: mount,
            used: Number(x.fsused) || 0,
            total: Number(x.fssize) || 0,
        }
    }
    function shown(x) {
        return x.fstype && x.fstype !== "swap" && !hiddenTypes.includes(x.parttypename)
            && !(x.mountpoints || []).some(m => m === "/boot" || m === "/efi" || m === "/boot/efi")
    }

    // "ADATA" + "ADATA SD620" → "ADATA SD620"; vendor alone is often padding or "ATA"
    function diskName(d) {
        const v = (d.vendor || "").trim(), m = (d.model || "").trim()
        if (!m) return v || d.path
        return !v || v === "ATA" || m.toLowerCase().startsWith(v.toLowerCase()) ? m : v + " " + m
    }

    function parse(text) {
        const devs = JSON.parse(text).blockdevices || []
        const internal = [], removable = []
        for (const d of devs) {
            if (d.type !== "disk" || d.path.startsWith("/dev/zram")) continue
            const rem = d.rm || (d.hotplug && ["usb", "mmc", "ieee1394"].includes(d.tran))
            // Partitions (and filesystems straight on the disk, common on sticks)
            const parts = []
            if (d.fstype && shown(d)) parts.push(partOf(d))
            for (const c of d.children || []) if (shown(c)) parts.push(partOf(c))
            if (!parts.length && !rem) continue
            const disk = {
                path: d.path,
                name: diskName(d),
                size: Number(d.size) || 0,
                removable: rem,
                parts: parts,
            }
            // Internal disks only list what is mounted; removable drives list everything
            if (rem) removable.push(disk)
            else if (parts.some(p => p.mount)) { disk.parts = parts.filter(p => p.mount); internal.push(disk) }
        }
        root.internal = internal
        root.removable = removable

        const now = {}
        for (const d of removable) now[d.path] = d.name
        if (known !== null) {
            for (const d of removable) if (!(d.path in known)) root.added(d.name)
            for (const p in known) if (!(p in now)) {
                // Pulled out after an eject: "Safe to remove" already said it
                if (ejectedPaths[p]) delete ejectedPaths[p]
                else root.removed(known[p])
            }
        }
        known = now
    }

    Process {
        id: lsblk
        command: ["lsblk", "-J", "-b", "-o",
                  "NAME,PATH,TYPE,RM,HOTPLUG,TRAN,SIZE,FSTYPE,LABEL,VENDOR,MODEL,PARTTYPENAME,MOUNTPOINTS,FSUSED,FSSIZE"]  // NAME: without it the JSON is flat, not a tree
        running: true
        stdout: StdioCollector {
            onStreamFinished: { try { root.parse(this.text) } catch (e) { console.warn("Drives:", e) } }
        }
        onExited: if (root.again) { root.again = false; running = true }
    }

    // udev events come in bursts (disk, then each partition, then the mount)
    Timer { id: settle; interval: 500; onTriggered: root.refresh() }
    Process {
        id: watcher
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=block"]
        running: true
        stdout: SplitParser { onRead: line => { if (line.startsWith("UDEV")) settle.restart() } }
        onExited: restartWatch.start()
    }
    Timer { id: restartWatch; interval: 5000; onTriggered: { watcher.running = true; root.refresh() } }

    // Mounts don't always produce a udev event (mount/unmount from a terminal):
    // findmnt --poll prints a line whenever the mount table changes
    Process {
        id: mounts
        command: ["findmnt", "--poll", "-o", "TARGET", "-n"]
        running: true
        stdout: SplitParser { onRead: settle.restart() }
        onExited: restartMounts.start()
    }
    Timer { id: restartMounts; interval: 5000; onTriggered: mounts.running = true }
}
