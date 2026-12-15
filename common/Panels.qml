pragma Singleton

import Quickshell

// Which panel is open, and on which monitor. Only one at a time.
Singleton {
    property string current: ""
    property string screenName: ""

    function toggle(name: string, screen: string): void {
        if (current === name && screenName === screen) {
            close();
        } else {
            screenName = screen;
            current = name;
        }
    }

    function close(): void {
        current = "";
    }
}
