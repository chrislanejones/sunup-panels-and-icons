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
    property bool world: false    // the globe button: the world map in place of the calendar
    property string months: "one"   // one, last, next or three
    property date now: new Date()
    readonly property string time: Qt.formatTime(now, Qt.locale().timeFormat(Locale.ShortFormat).replace(/[:.]ss/, "").replace(/\s*t+$/, ""))
    readonly property string shortDay: Qt.formatDate(now, Qt.locale().dateFormat(Locale.ShortFormat))
    readonly property string fullDay: Qt.locale().toString(now, "ddd") + " " + shortDay
    Plasmoid.icon: "preferences-system-time"
    toolTipMainText: time
    toolTipSubText: now.toLocaleDateString(Qt.locale(), Locale.LongFormat)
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
        // a very thin taskbar only has room for the time
        readonly property bool dated: room >= 28
        readonly property real wide: Math.ceil(Math.max(timeSize.advanceWidth, dated ? daySize.advanceWidth : 0))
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
            Words { id: small; visible: spot.dated; text: spot.day; natural: daySize.advanceWidth; font.pixelSize: spot.smallPx; font.weight: Font.Medium; opacity: 0.72; lineHeight: Math.round(font.pixelSize * 1.14); height: lineHeight }
        }
    }

    // a rounded button with a word on it; amber when it is the chosen one
    component Pick: PC3.AbstractButton {
        id: pick
        property bool on: false
        property bool big: false
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        implicitHeight: 30
        implicitWidth: face.implicitWidth + 16
        Accessible.name: text
        Accessible.checked: on
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        background: Rectangle {
            radius: Math.min(height / 2, 12)
            color: pick.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, pick.down ? 0.20 : pick.hovered ? 0.11 : 0)
            border.width: pick.visualFocus ? 2 : 0
            border.color: pick.on ? Kirigami.Theme.textColor : Kirigami.Theme.focusColor
        }
        contentItem: PC3.Label {
            id: face
            text: pick.text
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.weight: pick.big ? Font.Bold : Font.DemiBold
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * (pick.big ? 1.1 : 1)
            color: pick.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
    }
    // a row of choices where one is on
    component Choices: Rectangle {
        id: group
        property var options     // [key, words]
        property string chosen
        signal picked(string key)
        Layout.fillWidth: true
        implicitHeight: 36
        radius: 18
        color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
        RowLayout {
            anchors { fill: parent; margins: 3 }
            spacing: 3
            Repeater {
                model: group.options
                Pick {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    text: modelData[1]
                    on: group.chosen === modelData[0]
                    onClicked: group.picked(modelData[0])
                }
            }
        }
    }
    // same cards and round buttons as Quick Settings
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    fullRepresentation: FocusScope {
        id: full
        readonly property int wide: Math.min(root.world ? 760 : panes === 1 ? 400 : panes === 2 ? 760 : 1100, Screen.width - 24)
        Layout.preferredWidth: wide
        Layout.minimumWidth: wide
        Layout.maximumWidth: wide
        Layout.preferredHeight: col.implicitHeight + 16
        Layout.minimumHeight: col.implicitHeight + 16
        Layout.maximumHeight: col.implicitHeight + 16
        focus: true

        readonly property var loc: Qt.locale()
        property date shown: new Date()      // any day in the month on screen
        readonly property int year: shown.getFullYear()
        readonly property int month: shown.getMonth()
        readonly property bool thisMonth: year === root.now.getFullYear() && month === root.now.getMonth()
        readonly property bool hasLast: root.months === "last" || root.months === "three"
        readonly property bool hasNext: root.months === "next" || root.months === "three"
        readonly property int panes: 1 + (hasLast ? 1 : 0) + (hasNext ? 1 : 0)
        readonly property bool span: panes > 1
        readonly property date before: new Date(year, month - 1, 1)
        readonly property date after: new Date(year, month + 1, 1)
        // squares from the start of the week that holds the 1st
        function leadOf(y, m) { return (new Date(y, m, 1).getDay() - loc.firstDayOfWeek % 7 + 7) % 7 }
        function weeksOf(y, m) { return Math.ceil((leadOf(y, m) + new Date(y, m + 1, 0).getDate()) / 7) }
        readonly property int weeks: Math.max(weeksOf(year, month), hasLast ? weeksOf(before.getFullYear(), before.getMonth()) : 0, hasNext ? weeksOf(after.getFullYear(), after.getMonth()) : 0)
        property string view: "days"         // days, months or years
        // of the 12 years on screen; this year starts out in the second row
        readonly property int firstYear: root.now.getFullYear() - 4 + 12 * Math.floor((year - root.now.getFullYear() + 4) / 12)
        // the arrows go a month, a year or 12 years, to match what is on screen
        function move(n) { shown = new Date(year, month + n * (view === "days" ? 1 : view === "months" ? 12 : 144), 1) }
        function today() { shown = new Date(); view = "days" }
        function show(y, m, next) { shown = new Date(y, m, 1); view = next; forceActiveFocus() }
        Connections { target: root; function onExpandedChanged() { if (root.expanded) { full.today(); globe.reset(); full.forceActiveFocus() } } }
        // Esc goes back to the days first, then closes the calendar
        Keys.onEscapePressed: event => { if (root.world) root.world = false; else if (view === "days") event.accepted = false; else view = "days" }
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

            WorldMap {
                id: globe
                visible: root.world
                live: root.world && root.expanded
                Layout.fillWidth: true
            }

            // today
            Rectangle {
                visible: !root.world
                Layout.fillWidth: true
                implicitHeight: 62   // as tall as a Quick Settings tile
                radius: 12
                color: Kirigami.Theme.highlightColor
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 12
                    ColumnLayout {
                        spacing: 0
                        PC3.Label { text: full.loc.toString(root.now, "dddd"); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1; color: Kirigami.Theme.highlightedTextColor }
                        PC3.Label { text: full.loc.toString(root.now, "MMMM d, yyyy"); color: Kirigami.Theme.highlightedTextColor; opacity: 0.85 }
                    }
                    Item { Layout.fillWidth: true }
                    PC3.Label { text: root.time; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.65; font.features: { "tnum": 1 }; color: Kirigami.Theme.highlightedTextColor }
                }
            }

            // the month
            Card {
                visible: !root.world
                implicitHeight: page.implicitHeight + 16
                WheelHandler { property real sum: 0; onWheel: event => { sum += event.angleDelta.y; if (Math.abs(sum) >= 120) { full.move(sum > 0 ? -1 : 1); sum = 0 } } }
                // last month and next month, to see where you are
                ColumnLayout {
                    id: past
                    visible: full.hasLast
                    anchors { left: parent.left; top: parent.top; margins: 8 }
                    width: parent.width / full.panes - 16
                    spacing: 4
                    PC3.Label { Layout.leftMargin: 12; Layout.preferredHeight: 38; verticalAlignment: Text.AlignVCenter; text: full.loc.standaloneMonthName(full.before.getMonth()) + " " + full.before.getFullYear(); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1; color: Kirigami.Theme.disabledTextColor }
                    MonthGrid { Layout.fillWidth: true; year: full.before.getFullYear(); month: full.before.getMonth() }
                }
                Rectangle { visible: full.hasLast; anchors { left: past.right; leftMargin: 8; top: parent.top; bottom: parent.bottom; topMargin: 14; bottomMargin: 14 } width: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
                ColumnLayout {
                    id: coming
                    visible: full.hasNext
                    anchors { right: parent.right; top: parent.top; margins: 8 }
                    width: past.width
                    spacing: 4
                    PC3.Label { Layout.leftMargin: 12; Layout.preferredHeight: 38; verticalAlignment: Text.AlignVCenter; text: full.loc.standaloneMonthName(full.after.getMonth()) + " " + full.after.getFullYear(); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1; color: Kirigami.Theme.disabledTextColor }
                    MonthGrid { Layout.fillWidth: true; year: full.after.getFullYear(); month: full.after.getMonth() }
                }
                Rectangle { visible: full.hasNext; anchors { right: coming.left; rightMargin: 8; top: parent.top; bottom: parent.bottom; topMargin: 14; bottomMargin: 14 } width: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
                ColumnLayout {
                    id: page
                    anchors { left: full.hasLast ? past.right : parent.left; right: full.hasNext ? coming.left : parent.right; top: parent.top; margins: 8; leftMargin: full.hasLast ? 16 : 8; rightMargin: full.hasNext ? 16 : 8 }
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        // click the month or the year to jump
                        Pick { Layout.leftMargin: 4; visible: full.view === "days"; text: full.loc.standaloneMonthName(full.month); big: true; onClicked: full.view = "months" }
                        Pick { Layout.leftMargin: full.view === "days" ? 0 : 4; visible: full.view !== "years"; text: full.year; big: true; onClicked: full.view = "years" }
                        PC3.Label { Layout.leftMargin: 12; visible: full.view === "years"; text: full.firstYear + " – " + (full.firstYear + 11); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1 }
                        Item { Layout.fillWidth: true }
                        RoundButton { glyph: "go-previous-symbolic"; tip: full.view === "days" ? i18n("Month before") : full.view === "months" ? i18n("Year before") : i18n("12 years before"); onClicked: full.move(-1) }
                        RoundButton { glyph: "go-next-symbolic"; tip: full.view === "days" ? i18n("Month after") : full.view === "months" ? i18n("Year after") : i18n("12 years after"); onClicked: full.move(1) }
                    }
                    MonthGrid {
                        visible: full.view === "days"
                        Layout.fillWidth: true
                        year: full.year; month: full.month
                    }
                    Grid {
                        id: jump
                        visible: full.view !== "days"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28 + full.weeks * 40
                        columns: 3
                        Repeater {
                            model: 12
                            Item {
                                id: choice
                                required property int index
                                readonly property bool months: full.view === "months"
                                width: jump.width / 3; height: jump.height / 4
                                Pick {
                                    anchors { fill: parent; margins: 4 }
                                    text: choice.months ? full.loc.standaloneMonthName(choice.index, Locale.ShortFormat) : full.firstYear + choice.index
                                    on: choice.months ? choice.index === full.month : full.firstYear + choice.index === full.year
                                    onClicked: choice.months ? full.show(full.year, choice.index, "days") : full.show(full.firstYear + choice.index, full.month, "months")
                                }
                            }
                        }
                    }
                }
            }

            // what to pick from
            Choices {
                visible: !root.world
                chosen: full.view
                options: [["days", i18n("Days")], ["months", i18n("Months")], ["years", i18n("Years")]]
                onPicked: key => full.view = key
            }
            // how many months side by side
            Choices {
                visible: !root.world
                chosen: root.months
                options: [["one", i18n("This Month")], ["last", i18n("Last + This")], ["next", i18n("This + Next")], ["three", i18n("All Three")]]
                onPicked: key => root.months = key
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
                    visible: !root.world && (!full.thisMonth || full.view !== "days")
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
                RoundButton { round: true; Layout.leftMargin: 4; glyph: "globe-symbolic"; on: root.world; tip: root.world ? i18n("Back to the calendar") : i18n("World map"); onClicked: root.world = !root.world }
                RoundButton { round: true; Layout.leftMargin: 4; glyph: "preferences-system-time-symbolic"; tip: i18n("Date and time settings"); onClicked: { root.expanded = false; run.connectSource("systemsettings kcm_clock") } }
            }
        }
        // the day names and the squares of one month
        component MonthGrid: Grid {
            id: days
            property int year
            property int month
            readonly property int lead: full.leadOf(year, month)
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
                model: full.weeksOf(days.year, days.month) * 7
                Item {
                    id: square
                    required property int index
                    readonly property date day: new Date(days.year, days.month, 1 - days.lead + index)
                    readonly property bool inside: day.getMonth() === days.month
                    readonly property bool now: day.toDateString() === root.now.toDateString()
                    width: days.cell; height: 40
                    // side by side, each month shows only its own days, so none appears twice
                    opacity: full.span && !inside ? 0 : 1
                    Accessible.role: Accessible.StaticText
                    Accessible.ignored: opacity === 0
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
        // ISO week number
        function week(d) {
            const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
            t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
            return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
        }
    }
}
