import QtQuick
import Quickshell
import qs.services

Numeral {
    text: {
        clock.date; // re-evaluate every second while running
        return Format.clock(Store.stopwatchElapsed(Date.now()) / 1000);
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
        enabled: Store.stopwatchRunning
    }
}
