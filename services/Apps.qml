pragma Singleton

import Quickshell

// Name and icon for a window's app id
Singleton {
    // Browser web apps: "brave-web.whatsapp.com__-Default" -> ["brave", "web.whatsapp.com"]
    function webApp(appId: string): var {
        const match = appId.match(/^(\w+)-(.+?)__/);
        return match ? [match[1], match[2]] : null;
    }

    function entry(appId: string): var {
        if (!appId)
            return null;
        const id = webApp(appId)?.[0] ?? appId;
        const wanted = id.toLowerCase();
        // Snap entries are named <snap>_<app>. Reading `applications` also makes
        // bindings run again once the entries are loaded.
        return DesktopEntries.applications.values.find(e => e.id.toLowerCase() === `${wanted}_${wanted}`)
            ?? DesktopEntries.heuristicLookup(id);
    }

    function icon(appId: string): string {
        const found = entry(appId);
        return found ? Quickshell.iconPath(found.icon, true) : "";
    }

    function name(appId: string): string {
        return webApp(appId)?.[1] ?? (entry(appId)?.name || appId.split(".").pop() || "");
    }
}
