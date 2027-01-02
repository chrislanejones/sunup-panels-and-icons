import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.workspace.calendar as PlasmaCalendar

// The time over the date, both stretched to exactly the same width.
PlasmoidItem {
    id: root
    property date now: new Date()
    readonly property string time: Qt.formatTime(now, Qt.locale().timeFormat(Locale.ShortFormat).replace(/[:.]ss/, "").replace(/\s*t+$/, ""))
    readonly property string shortDay: Qt.formatDate(now, "M/d/yy")
    readonly property string fullDay: Qt.locale().toString(now, "ddd") + " " + shortDay
    Plasmoid.icon: "preferences-system-time"
    toolTipMainText: time
    toolTipSubText: Qt.locale().toString(now, Locale.LongFormat).length ? Qt.locale().toString(now, "dddd, MMMM d, yyyy") : ""
    preferredRepresentation: compactRepresentation

    // Wakes up right as the minute changes, and every 10 seconds in case the laptop slept.
    Timer {
        id: tick
        running: true
        repeat: true
        interval: 1000
        onTriggered: {
            const d = new Date()
            if (d.getMinutes() !== root.now.getMinutes() || d.getTime() - root.now.getTime() > 60000 || d < root.now) root.now = d
            interval = Math.min(10000, 60050 - (d.getTime() % 60000))
        }
    }
    P5.DataSource { id: run; engine: "executable"; onNewData: source => disconnectSource(source) }

    compactRepresentation: MouseArea {
        id: spot
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real room: upright ? Math.min(width, 64) * 0.62 : height
        readonly property int bigPx: Math.max(11, Math.min(22, Math.round(room * 0.40)))
        readonly property int smallPx: Math.max(9, Math.min(17, Math.round(room * 0.30)))
        // no weekday when the time is short, so nothing gets stretched thin
        readonly property string day: fullSize.advanceWidth > timeSize.advanceWidth * 1.12 ? root.shortDay : root.fullDay
        readonly property real wide: Math.ceil(Math.max(timeSize.advanceWidth, daySize.advanceWidth))
        Layout.minimumWidth: upright ? -1 : wide + 12
        Layout.maximumWidth: upright ? Infinity : wide + 12
        Layout.minimumHeight: upright ? room + 12 : -1
        Layout.maximumHeight: upright ? room + 12 : Infinity
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: root.time + ", " + root.toolTipSubText
        onClicked: root.expanded = !root.expanded

        component Words: Text {
            property real natural
            color: Kirigami.Theme.textColor
            width: spot.wide
            font.family: Kirigami.Theme.defaultFont.family
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
            lineHeightMode: Text.FixedHeight
            verticalAlignment: Text.AlignVCenter
            // spread what is left over evenly between the letters
            font.letterSpacing: text.length > 1 ? Math.max(0, (spot.wide - natural) / (text.length - 1)) : 0
        }
        TextMetrics { id: timeSize; text: root.time; font { family: Kirigami.Theme.defaultFont.family; pixelSize: spot.bigPx; weight: Font.DemiBold; features: { "tnum": 1 } } }
        TextMetrics { id: fullSize; text: root.fullDay; font: daySize.font }
        TextMetrics { id: daySize; text: spot.day; font { family: Kirigami.Theme.defaultFont.family; pixelSize: spot.smallPx; weight: Font.Medium; features: { "tnum": 1 } } }
        Column {
            anchors.centerIn: parent
            Words { id: big; text: root.time; natural: timeSize.advanceWidth; font.pixelSize: spot.bigPx; font.weight: Font.DemiBold; lineHeight: Math.round(font.pixelSize * 1.14); height: lineHeight }
            Words { id: small; text: spot.day; natural: daySize.advanceWidth; font.pixelSize: spot.smallPx; font.weight: Font.Medium; opacity: 0.72; lineHeight: Math.round(font.pixelSize * 1.14); height: lineHeight }
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: 360
        Layout.minimumWidth: 360
        Layout.maximumWidth: 360
        Layout.preferredHeight: 400
        Layout.minimumHeight: 400
        Layout.maximumHeight: 400
        spacing: 6
        PlasmaCalendar.MonthView {
            id: month
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 6
            borderOpacity: 0
            today: root.now
            firstDayOfWeek: Qt.locale().firstDayOfWeek
            Connections { target: root; function onExpandedChanged() { if (root.expanded) month.resetToToday() } }
        }
        PC3.ToolButton {
            Layout.alignment: Qt.AlignRight
            Layout.margins: 6
            icon.name: "configure"
            text: i18n("Date and time settings")
            onClicked: { root.expanded = false; run.connectSource("systemsettings kcm_clock") }
        }
    }
}
