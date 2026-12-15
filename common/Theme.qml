pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Colours are sampled from the wallpaper: night sky, alpenglow on the peaks, lit water.
// Colour always means something here; everything without a meaning stays lilac-white.
Singleton {
    readonly property int barHeight: 30
    readonly property int itemHeight: 22
    readonly property int panelRadius: 20
    readonly property int panelPadding: 20
    readonly property int joinRadius: 12   // concave corner between bar and panel

    readonly property string displayFont: "URW Gothic"   // numerals and headings
    readonly property string textFont: "Ubuntu Sans"
    readonly property string iconFont: "JetBrainsMono NFP"

    // Surfaces
    readonly property color ink: own("ink", "#0b0629")
    readonly property color tint: own("tint", "#b9a8ff")   // thin layers of this lift things off the night
    readonly property color night: Qt.alpha(ink, 0.85)
    readonly property color whisper: Qt.alpha(tint, 0.06)
    readonly property color raise: Qt.alpha(tint, 0.12)
    readonly property color raiseMore: Qt.alpha(tint, 0.24)
    readonly property color hairline: Qt.alpha(tint, 0.18)

    // Text
    readonly property color text: own("text", "#f1ecff")
    readonly property color dim: own("dim", "#b3a8da")
    readonly property color faint: own("faint", "#7c70b0")

    // Meaning
    readonly property color coral: own("coral", "#ff5470")    // here, now, needs attention
    readonly property color peak: own("peak", "#ffb3bd")      // lit side of the coral ridge
    readonly property color water: own("water", "#4fd6ff")    // levels, on, flowing
    readonly property color amber: "#ffb454"                  // warning, light
    readonly property color violet: own("violet", "#6a35b0")
    readonly property color violetDark: own("violetDark", "#43218a")

    // The colour from the chosen wallpaper (scripts/wallpapers.py), or else the one
    // picked by hand from the first one, which gave them their names
    function own(name: string, handPicked: string): color {
        return Store.palette?.[name] ?? handPicked;
    }
}
