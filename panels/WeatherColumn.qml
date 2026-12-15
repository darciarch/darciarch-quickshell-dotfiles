import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

// Weather now, or of one of the next days. The place can be clicked to change it.
ColumnLayout {
    id: root

    property int dayIndex: 0
    readonly property var weather: dayIndex === 0 ? Weather.now : Weather.days[dayIndex] ?? null

    spacing: 0
    Component.onCompleted: Weather.refresh()

    // The place is only known a moment after the shell has started
    Connections {
        target: Weather
        function onPlaceChanged(): void { Weather.refresh(); }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        ActionButton {
            framed: false
            implicitWidth: 30
            implicitHeight: 28
            icon: "󰅁"
            enabled: root.dayIndex > 0
            opacity: enabled ? 1 : 0.35
            onTriggered: root.dayIndex--
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: {
                const date = Weather.days[root.dayIndex]?.date;
                return root.dayIndex === 0 ? "Now" : date ? new Date(`${date}T12:00`).toLocaleDateString(Qt.locale("en_US"), "dddd") : "";
            }
            font.weight: Font.DemiBold
        }
        ActionButton {
            framed: false
            implicitWidth: 30
            implicitHeight: 28
            icon: "󰅂"
            enabled: root.dayIndex < Weather.days.length - 1
            opacity: enabled ? 1 : 0.35
            onTriggered: root.dayIndex++
        }
    }

    RowLayout {
        Layout.topMargin: 22
        Layout.alignment: Qt.AlignHCenter
        spacing: 16

        Glyph {
            visible: root.weather !== null
            text: root.weather ? Weather.icon(root.weather.code, root.weather.isDay) : ""
            font.pixelSize: 56
            color: Theme.peak
        }
        Numeral {
            text: root.weather ? `${Math.round(root.weather.temperature)}°` : "–"
            font.pixelSize: 64
        }
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        text: Weather.problem || (root.weather ? Weather.kind(root.weather.code).name : "Loading")
        font.pixelSize: 14
    }

    Item {
        Layout.topMargin: 2
        Layout.fillWidth: true
        implicitHeight: 24

        Label {
            anchors.centerIn: parent
            visible: !field.visible
            text: Weather.place?.name ?? "Choose a place"
            color: placeMouse.containsMouse ? Theme.text : Theme.dim
            font.underline: placeMouse.containsMouse
            MouseArea {
                id: placeMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                onClicked: { field.text = ""; field.visible = true; field.forceActiveFocus(); }
            }
        }
        // Enter looks the city up, an empty field goes back to the time zone
        Field {
            id: field
            anchors.fill: parent
            visible: false
            placeholder: "City"
            onAccepted: { Weather.choose(text); visible = false; }
            onCancelled: visible = false
        }
    }

    Item { Layout.fillHeight: true; Layout.minimumHeight: 22 }

    RowLayout {
        spacing: 10

        component Gauge: Column {
            id: gauge
            property string icon
            property string name
            property alias value: ring.value
            property alias tint: ring.tint
            property alias figure: figure.text
            spacing: 8
            Ring {
                id: ring
                Numeral { id: figure; anchors.centerIn: parent; font.pixelSize: 12 }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                Glyph { text: gauge.icon; font.pixelSize: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                Label { text: gauge.name; font.pixelSize: 11; color: Theme.dim }
            }
        }

        // 20 m/s is a full gale
        Gauge { icon: "󰖝"; name: "Wind"; value: (root.weather?.wind ?? 0) / 20; figure: root.weather ? `${Math.round(root.weather.wind)} m/s` : "" }
        Gauge { icon: "󰖎"; name: "Humid"; value: (root.weather?.humidity ?? 0) / 100; figure: root.weather ? `${Math.round(root.weather.humidity)}%` : "" }
        Gauge { icon: "󰖌"; name: "Rain"; value: (root.weather?.rain ?? 0) / 100; figure: root.weather ? `${Math.round(root.weather.rain)}%` : "" }
        // From -10 to 35 degrees
        Gauge { icon: "󰔏"; name: "Feels"; tint: Theme.amber; value: ((root.weather?.feels ?? -10) + 10) / 45; figure: root.weather ? `${Math.round(root.weather.feels)}°` : "" }
    }
}
