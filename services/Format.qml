pragma Singleton

import Quickshell

Singleton {
    // 5400 -> "1 h 30 min"
    function duration(seconds: real): string {
        const minutes = Math.round(seconds / 60);
        return minutes >= 60 ? `${Math.floor(minutes / 60)} h ${minutes % 60} min` : `${minutes} min`;
    }

    // 62 -> "01:02", 3700 -> "1:01:40"
    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${pad(Math.floor(s / 60) % 60)}:${pad(s % 60)}`
                         : `${pad(Math.floor(s / 60))}:${pad(s % 60)}`;
    }

    // Local date as "2026-12-15"
    function day(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd");
    }
}
