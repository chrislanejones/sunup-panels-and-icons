import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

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

    // same cards and round buttons as Quick Settings
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    fullRepresentation: FocusScope {
        id: full
        Layout.preferredWidth: 400
        Layout.minimumWidth: 400
        Layout.preferredHeight: col.implicitHeight + 16
        Layout.minimumHeight: col.implicitHeight + 16
        Layout.maximumHeight: col.implicitHeight + 16
        focus: true

        readonly property var loc: Qt.locale()
        property date shown: new Date()      // any day in the month on screen
        readonly property int year: shown.getFullYear()
        readonly property int month: shown.getMonth()
        readonly property bool thisMonth: year === root.now.getFullYear() && month === root.now.getMonth()
        // the first square: the start of the week that holds the 1st
        readonly property int lead: (new Date(year, month, 1).getDay() - loc.firstDayOfWeek % 7 + 7) % 7
        readonly property int weeks: Math.ceil((lead + new Date(year, month + 1, 0).getDate()) / 7)
        function move(n) { shown = new Date(year, month + n, 1) }
        function today() { shown = new Date() }
        Connections { target: root; function onExpandedChanged() { if (root.expanded) { full.today(); full.forceActiveFocus() } } }
        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_PageUp) { move(-1); event.accepted = true }
            else if (event.key === Qt.Key_PageDown) { move(1); event.accepted = true }
            else if (event.key === Qt.Key_Home) { today(); event.accepted = true }
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 8

            // today
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 76
                radius: 12
                color: Kirigami.Theme.highlightColor
                RowLayout {
                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                    spacing: 12
                    ColumnLayout {
                        spacing: 0
                        PC3.Label { text: full.loc.toString(root.now, "dddd"); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.25; color: Kirigami.Theme.highlightedTextColor }
                        PC3.Label { text: full.loc.toString(root.now, "MMMM d, yyyy"); color: Kirigami.Theme.highlightedTextColor; opacity: 0.85 }
                    }
                    Item { Layout.fillWidth: true }
                    PC3.Label { text: root.time; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2; font.features: { "tnum": 1 }; color: Kirigami.Theme.highlightedTextColor }
                }
            }

            // the month
            Card {
                implicitHeight: page.implicitHeight + 16
                WheelHandler { property real sum: 0; onWheel: event => { sum += event.angleDelta.y; if (Math.abs(sum) >= 120) { full.move(sum > 0 ? -1 : 1); sum = 0 } } }
                ColumnLayout {
                    id: page
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PC3.Label { Layout.leftMargin: 12; Layout.fillWidth: true; text: full.loc.standaloneMonthName(full.month) + " " + full.year; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1 }
                        RoundButton { glyph: "go-previous-symbolic"; tip: i18n("Month before"); onClicked: full.move(-1) }
                        RoundButton { glyph: "go-next-symbolic"; tip: i18n("Month after"); onClicked: full.move(1) }
                    }
                    Grid {
                        id: days
                        Layout.fillWidth: true
                        columns: 7
                        readonly property real cell: width / 7
                        Repeater {
                            model: 7
                            PC3.Label {
                                required property int index
                                width: days.cell; height: 28
                                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                text: full.loc.standaloneDayName((full.loc.firstDayOfWeek + index) % 7, Locale.ShortFormat)
                                font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.smallFont.pointSize
                                color: Kirigami.Theme.disabledTextColor
                            }
                        }
                        Repeater {
                            model: full.weeks * 7
                            Item {
                                id: square
                                required property int index
                                readonly property date day: new Date(full.year, full.month, 1 - full.lead + index)
                                readonly property bool inside: day.getMonth() === full.month
                                readonly property bool now: day.toDateString() === root.now.toDateString()
                                width: days.cell; height: 40
                                Accessible.role: Accessible.StaticText
                                Accessible.name: full.loc.toString(day, "dddd, MMMM d")
                                Rectangle { anchors.centerIn: parent; width: 36; height: 36; radius: 18; visible: square.now; color: Kirigami.Theme.highlightColor }
                                PC3.Label {
                                    anchors.centerIn: parent
                                    text: square.day.getDate()
                                    font.weight: square.now ? Font.Bold : Font.Medium
                                    opacity: square.inside || square.now ? 1 : 0.35
                                    color: square.now ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 2
                PC3.Label {
                    Layout.leftMargin: 12
                    text: full.thisMonth ? i18n("Week %1", full.week(root.now)) : ""
                    color: Kirigami.Theme.disabledTextColor
                }
                Item { Layout.fillWidth: true }
                PC3.AbstractButton {
                    id: back
                    visible: !full.thisMonth
                    hoverEnabled: true
                    focusPolicy: Qt.TabFocus
                    implicitHeight: 30
                    implicitWidth: word.implicitWidth + 28
                    Accessible.name: word.text
                    onClicked: full.today()
                    Keys.onReturnPressed: clicked()
                    background: Rectangle { radius: 15; color: Qt.alpha(Kirigami.Theme.textColor, back.down ? 0.20 : back.hovered ? 0.15 : 0.08); border.width: back.activeFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
                    contentItem: PC3.Label { id: word; text: i18n("Back to today"); font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
                RoundButton { glyph: "preferences-system-time-symbolic"; tip: i18n("Date and time settings"); onClicked: { root.expanded = false; run.connectSource("systemsettings kcm_clock") } }
            }
        }
        // ISO week number
        function week(d) {
            const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
            t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
            return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
        }
    }
}
