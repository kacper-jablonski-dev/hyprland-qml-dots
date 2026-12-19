// Based on ClipboardEngine.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import Quickshell
import Quickshell.Io
import "match.js" as Match

// Clipboard history from cliphist. Images get PNG thumbnails cached in
// ~/.cache/quickshell/halogen-clip/ (cleaned of entries cliphist dropped).
Item {
    id: root

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell/halogen-clip"

    property var  items: []
    property bool ready: false

    Process {
        id: loader
        running: true
        command: ["python3", "-c", `
import subprocess, os, json, hashlib, time

cache_dir = '${root.cacheDir}'
os.makedirs(cache_dir, exist_ok=True)
try:
    out = subprocess.check_output(['cliphist', 'list']).decode('utf-8', errors='replace')
except (OSError, subprocess.CalledProcessError):
    print('[]'); raise SystemExit

results, wanted = [], set()
for line in out.splitlines():
    cid, _, content = line.partition('\\t')
    if not cid.isdigit(): continue
    content = content.strip()
    if content.startswith('[[ binary data') and content.endswith(']]'):
        # The preview text is hashed into the name, so a reused id never shows an old image
        name = cid + '-' + hashlib.sha1(content.encode()).hexdigest()[:10]
        png, bad = os.path.join(cache_dir, name + '.png'), os.path.join(cache_dir, name + '.bad')
        wanted.update((name + '.png', name + '.bad'))
        if not os.path.exists(png) and not os.path.exists(bad):
            tmp = png + '.' + str(os.getpid()) + '.part'
            try:
                with open(tmp, 'wb') as f:
                    ok = subprocess.run(['cliphist', 'decode', cid], stdout=f).returncode == 0
                if ok and os.path.getsize(tmp) > 0: os.replace(tmp, png)
                else:
                    os.remove(tmp); open(bad, 'w').close()
            except OSError: pass
        info = content[2:-2].replace('binary data', '').strip()
        results.append({'id': cid, 'text': 'Image ' + info, 'icon': png if os.path.exists(png) else '', 'image': True})
    else:
        results.append({'id': cid, 'text': content, 'icon': '', 'image': False})
    if len(results) >= 1000: break

now = time.time()
for name in os.listdir(cache_dir):
    path = os.path.join(cache_dir, name)
    try:
        if name.endswith(('.png', '.bad')) and name not in wanted: os.remove(path)
        elif name.endswith('.part') and now - os.path.getmtime(path) > 60: os.remove(path)
    except OSError: pass
print(json.dumps(results))
`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.items = JSON.parse(text)
                    root.ready = true
                } catch (e) { console.warn("Halogen clipboard: parse error:", e) }
            }
        }
    }

    function search(query, limit) {
        if (!ready) return []
        const terms = Match.terms(query)
        return root.items
            .filter(it => terms.every(t => it.text.toLowerCase().includes(t)))
            .slice(0, limit)
            .map(it => ({
                section: "Clipboard",
                kind: it.image ? "clip_image" : "clip_text",
                name: it.text,
                sub: "",
                icon: it.icon,
                glyph: "󰅍",
                action: it.id,
                extra: ""
            }))
    }

    // A stale id would pipe nothing into wl-copy and empty the clipboard
    function restore(id) {
        Quickshell.execDetached(["bash", "-c",
            'if cliphist list | grep -q "^$0\t"; then cliphist decode "$0" | wl-copy; '
          + 'else notify-send -a Halogen -t 2000 "Clipboard entry gone" "It is no longer in the history"; fi', id])
    }

    function remove(id) {
        Quickshell.execDetached(["bash", "-c", 'printf "%s\\t\\n" "$0" | cliphist delete', id])
        root.items = root.items.filter(it => it.id !== id)
    }
}
