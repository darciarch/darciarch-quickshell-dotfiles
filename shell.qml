//@ pragma UseQApplication
//@ pragma IconTheme Yaru-dark

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.bar
import qs.common
import qs.panels
import qs.services

ShellRoot {
    // Singletons start when first used; these have to run from the start
    readonly property var background: [Usage, Equalizer, Wallpapers, Notifications]

    // One bar per monitor
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    WallpaperPicker {}
    NotificationPopups {}

    // SUPER+A in hyprland.lua: qs ipc call bar toggle
    IpcHandler {
        target: "bar"

        function toggle(): void {
            Store.toggleWorkspaceBar();
        }
    }

    // qs ipc call panel toggle time|usage|map|control|media|network|power|wallpaper|notifications|focus|screentime
    IpcHandler {
        target: "panel"

        function toggle(name: string): void {
            Panels.toggle(name, Hyprland.focusedMonitor?.name ?? "");
        }

        function close(): void {
            Panels.close();
        }
    }
}
