pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The 2D workspace grid from hyprland.lua: rows of 10, stacked downwards
Singleton {
    id: root

    readonly property int columns: 10
    readonly property var byId: {
        const map = {};
        for (const w of Hyprland.workspaces.values)
            if (w.id > 0) // special workspaces have negative ids
                map[w.id] = w;
        return map;
    }

    function windows(id: int): var {
        return byId[id]?.toplevels.values ?? [];
    }

    function rowOf(id: int): int {
        return Math.floor((id - 1) / columns);
    }

    // Rows with a window in them
    readonly property var occupiedRows: {
        const rows = new Set();
        for (const id in byId)
            if (byId[id].toplevels.values.length > 0)
                rows.add(rowOf(Number(id)));
        return Array.from(rows).sort((a, b) => a - b);
    }

    function go(target: string): void {
        // Hyprland runs a Lua config, which expects Lua dispatchers
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${target} })` : `workspace ${target.replace(/"/g, "")}`);
    }
}
