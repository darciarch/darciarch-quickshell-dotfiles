pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The pictures in ~/Pictures/Wallpapers. The current one is whatever hyprpaper.conf
// says; its colours become the colours of the shell (see common/Theme.qml).
Singleton {
    id: root

    readonly property string folder: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    property var list: []       // [{ path, name, thumb, colour, colours, palette }]
    property bool loaded: false
    property string listed: ""  // what the script printed last; the list is only replaced when it differs
    readonly property string current: config.text().match(/^\s*path\s*=\s*(.+?)\s*$/m)?.[1] ?? ""

    function refresh(): void {
        scan.running = true;
    }

    function apply(wallpaper: var): void {
        Store.palette = wallpaper.palette ?? {};
        Quickshell.execDetached([Quickshell.shellPath("scripts/wallpaper.sh"), wallpaper.path]);
    }

    // Also catches a wallpaper that was changed by hand
    function takeColours(): void {
        const found = list.find(w => w.path === current);
        if (found)
            Store.palette = found.palette ?? {};
    }

    onCurrentChanged: takeColours()

    Process {
        id: scan
        running: true
        command: ["python3", Quickshell.shellPath("scripts/wallpapers.py"), root.folder, Quickshell.cachePath("wallpapers")]
        stdout: StdioCollector {
            onStreamFinished: {
                // A new list would make the picker build all its cards again
                if (text !== root.listed) {
                    try {
                        root.list = JSON.parse(text);
                        root.listed = text;
                    } catch (e) {
                        console.warn("Wallpapers could not be listed:", e);
                    }
                }
                root.loaded = true;
                root.takeColours();
            }
        }
    }

    FileView {
        id: config
        path: Quickshell.env("HOME") + "/.config/hypr/hyprpaper.conf"
        watchChanges: true
        onFileChanged: reload()
    }
}
