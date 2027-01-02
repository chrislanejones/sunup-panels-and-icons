import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NM
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

// The left end of the taskbar. A bell opens the drawer. When a notification
// arrives it shows beside the bell for as long as its popup would have stayed.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.status: PlasmaCore.Types.ActiveStatus

    readonly property date since: new Date()   // nothing older than this shows
    property int row: -1                       // where the shown one is in the list
    property int shownId: 0
    property bool shown: false
    property bool hovered: false
    property string app
    property string summary
    property string body
    property var picture: "preferences-desktop-notification"
    property int lasts: 5000
    property bool opens: false
    // "Pop-up" chosen in Quick Settings: this spot stays empty and KDE's popups are on
    readonly property bool popups: Plasmoid.configuration.popups
    onPopupsChanged: if (popups) shown = false
    Binding { when: root.quiet !== null; target: root.quiet; property: "active"; value: !root.popups }
    // urgent ones still pop up, so they are left to KDE
    property var quiet: null

    NM.Settings { id: settings }

    // everything still in the history, for the drawer
    NM.Notifications {
        id: history
        limit: 50
        showExpired: true
        showDismissed: false
        showJobs: false
        sortMode: NM.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        groupMode: NM.Notifications.GroupDisabled
        urgencies: NM.Notifications.CriticalUrgency | NM.Notifications.NormalUrgency | NM.Notifications.LowUrgency
    }
    property bool unread: false

    Weather {
        id: weather
        onArrived: { if (root.greet) { root.greet = false; root.tellWeather() } warn.restart() }
    }
    property bool greet: false   // show it once, right after it is asked for
    readonly property bool announce: Plasmoid.configuration.announce
    onAnnounceChanged: if (announce) { greet = true; weather.refresh() }
    Timer { running: root.announce && weather.on; interval: 2 * 3600000; repeat: true; onTriggered: { root.greet = true; weather.refresh() } }
    property bool isWeather: false
    // heads-ups are real notifications, so they stay in the drawer and follow
    // do not disturb. Waits a moment for every town to report.
    Timer { id: warn; interval: 4000; onTriggered: root.giveHeadsUps() }
    P5.DataSource { id: send; engine: "executable"; onNewData: source => disconnectSource(source) }
    function quoted(x) { return "'" + String(x).replace(/'/g, "'\\''") + "'" }
    function giveHeadsUps() {
        if (!announce) return
        let said = []
        try { said = JSON.parse(Plasmoid.configuration.said || "[]") } catch (e) {}
        for (const h of weather.headsUps(new Date())) {
            if (said.includes(h.key)) continue
            said.push(h.key)
            send.connectSource("notify-send -a Weather -i weather-many-clouds -- " + quoted(h.title) + " " + quoted(h.body))
        }
        Plasmoid.configuration.said = JSON.stringify(said.slice(-60))
    }
    property int turn: 0
    // never over a notification, and not in do not disturb
    function tellWeather() {
        const until = settings.notificationsInhibitedUntil
        const city = weather.cities[turn % Math.max(1, weather.cities.length)]
        const sky = city ? weather.forecasts[weather.key(city)] : null
        if (!announce || popups || shown || !sky || (!isNaN(until.getTime()) && until > new Date())) return
        const next = sky.days[1]
        turn++      // the next town next time
        isWeather = true
        shownId = -1
        app = i18n("Weather")
        summary = city.name + " " + sky.temp + "° " + weather.words(sky.code)
        body = next ? i18n("Tomorrow %1° / %2°, %3", next.high, next.low, weather.words(next.code)) : ""
        picture = weather.icon(sky.code)
        lasts = 8000
        opens = true
        shown = true
        countdown.restart()
    }
    NM.Notifications {
        id: list
        limit: 20
        showExpired: true
        showDismissed: false
        showJobs: false
        showAddedDuringInhibition: false
        urgencies: NM.Notifications.NormalUrgency | (settings.lowPriorityPopups ? NM.Notifications.LowUrgency : 0)
        blacklistedDesktopEntries: settings.popupBlacklistedApplications
        blacklistedNotifyRcNames: settings.popupBlacklistedServices
        sortMode: NM.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        groupMode: NM.Notifications.GroupDisabled
        onRowsInserted: Qt.callLater(root.look)
        onDataChanged: Qt.callLater(root.look)
        onRowsRemoved: Qt.callLater(root.stillThere)
    }

    function get(r, role) { return list.data(list.index(r, 0), role) }
    function find(id) {
        for (let i = 0; i < list.count; i++) if (get(i, NM.Notifications.IdRole) === id) return i
        return -1
    }
    property double seen: 0     // time of the latest one handled
    function look() {
        let best = -1, when = Math.max(seen, since.getTime())
        for (let i = 0; i < list.count; i++) {
            const t = get(i, NM.Notifications.UpdatedRole) || get(i, NM.Notifications.CreatedRole)
            if (t && t.getTime() > when) { when = t.getTime(); best = i }
        }
        if (best < 0) return
        seen = when
        unread = true
        isWeather = false
        if (popups) return
        row = best
        shownId = get(best, NM.Notifications.IdRole)
        app = get(best, NM.Notifications.ApplicationNameRole) || ""
        summary = get(best, NM.Notifications.SummaryRole) || app
        body = String(get(best, NM.Notifications.BodyRole) || "").replace(/<\?xml[^>]*>|<\/?html>|<br\s*\/?>/g, " ")
        picture = get(best, NM.Notifications.ImageRole) || get(best, NM.Notifications.IconNameRole) || get(best, NM.Notifications.ApplicationIconNameRole) || "preferences-desktop-notification"
        const t = get(best, NM.Notifications.TimeoutRole)
        lasts = t > 0 ? t : settings.popupTimeout > 0 ? settings.popupTimeout : 5000
        opens = !!get(best, NM.Notifications.HasDefaultActionRole)
        shown = true
        countdown.restart()
    }
    function stillThere() { if (shown && !isWeather && find(shownId) < 0) shown = false }
    function dismiss() {          // the X: gone from the bar and from the history
        const i = find(shownId)
        shown = false
        if (i >= 0) list.close(list.index(i, 0))
    }
    function open() {
        if (isWeather) { shown = false; showDrawer(); return }
        const i = find(shownId)
        if (i >= 0 && opens) { list.invokeDefaultAction(list.index(i, 0), NM.Notifications.Close); shown = false }
    }
    // the history keeps it; it only leaves the bar
    NumberAnimation { id: countdown; target: root; property: "remaining"; from: 1; to: 0; duration: root.lasts; paused: running && root.hovered; onFinished: root.shown = false }
    property real remaining: 0

    // the drawer slides out from the left edge
    property var drawer: null
    property double closedAt: 0
    function showDrawer() {
        if (!drawer) drawer = drawerWindow.createObject(root)
        // a click on the bell first closes an open drawer; do not open it again
        if (Date.now() - closedAt < 300) return
        if (drawer.visible) { drawer.visible = false; return }
        unread = false
        drawer.open()
    }
    Component {
        id: drawerWindow
        PlasmaCore.Dialog {
            id: window
            type: PlasmaCore.Dialog.AppletPopup
            location: PlasmaCore.Types.LeftEdge
            hideOnWindowDeactivate: true
            onVisibleChanged: if (!visible) root.closedAt = Date.now()
            function open() {
                // the whole height of the screen, above the taskbar
                const screen = Plasmoid.containment.screenGeometry
                inside.width = 380
                inside.height = screen.height - root.spot.Window.window.height - 16
                inside.now = new Date()
                x = screen.x    // flush with the left edge
                y = screen.y
                visible = true
                requestActivate()
                inside.forceActiveFocus()
            }
            mainItem: Drawer { id: inside; history: root.historyList; weather: root.sky; onClose: window.visible = false }
        }
    }
    readonly property var historyList: history
    readonly property var sky: weather
    property Item spot: null

    // KDE's popup settings only exist once its notification widget has loaded
    Timer {
        running: root.quiet === null
        interval: 1000
        repeat: true
        triggeredOnStart: true
        property int tries: 0
        onTriggered: {
            const part = Qt.createComponent(Qt.resolvedUrl("Quiet.qml"))
            if (part.status === Component.Ready) root.quiet = part.createObject(root)
            else if (++tries === 30) { console.warn("Ember notification slot: KDE's popups stay on.", part.errorString()); stop() }
        }
    }

    fullRepresentation: Item {
        id: spot
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property bool on: root.shown && !upright
        readonly property bool tall: height >= 38
        readonly property real bell: upright ? width : Math.round(Math.min(height, 48) * 0.9)
        Component.onCompleted: root.spot = spot
        property real wide: on ? Math.min(360, Screen.width * 0.25) : 0
        Behavior on wide { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        Layout.minimumWidth: upright ? -1 : bell + wide
        Layout.preferredWidth: upright ? -1 : bell + wide
        Layout.maximumWidth: upright ? Infinity : bell + wide
        Layout.minimumHeight: upright ? bell : -1
        clip: true

        MouseArea {
            width: spot.bell
            height: spot.upright ? spot.bell : parent.height
            hoverEnabled: true
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: root.unread ? i18n("Notifications and weather, new") : i18n("Notifications and weather")
            Accessible.onPressAction: root.showDrawer()
            Keys.onReturnPressed: root.showDrawer()
            Keys.onSpacePressed: root.showDrawer()
            onClicked: root.showDrawer()
            Kirigami.Icon { anchors.centerIn: parent; width: Math.round(Math.min(parent.height, 40) * 0.56 * 22 / 18); height: width; roundToIconSize: false; source: Qt.resolvedUrl("bell.svg"); active: parent.containsMouse }   // level with the icons at the other end
            Rectangle { visible: root.unread; anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: -8 } width: 8; height: 8; radius: 4; color: Kirigami.Theme.highlightColor }
        }

        Rectangle {
            id: card
            anchors { fill: parent; leftMargin: spot.bell + 2; rightMargin: 2; topMargin: 3; bottomMargin: 3 }
            visible: spot.wide > 40
            opacity: spot.on ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            radius: 10
            color: Qt.alpha(Kirigami.Theme.textColor, area.containsMouse && root.opens ? 0.13 : 0.08)
            Accessible.role: Accessible.Notification
            Accessible.name: root.app + ": " + root.summary
            Accessible.description: root.body.replace(/<[^>]*>/g, "")
            HoverHandler { onHoveredChanged: root.hovered = hovered }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: root.opens ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.open() }
            RowLayout {
                anchors { fill: parent; leftMargin: 8; rightMargin: 3; bottomMargin: 2 }
                spacing: 8
                Kirigami.Icon { Layout.preferredWidth: spot.tall ? 26 : 18; Layout.preferredHeight: Layout.preferredWidth; source: root.picture }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PC3.Label { Layout.fillWidth: true; text: root.summary; textFormat: Text.PlainText; maximumLineCount: 1; elide: Text.ElideRight; font.weight: Font.DemiBold }
                    PC3.Label { Layout.fillWidth: true; Layout.topMargin: -2; visible: spot.tall && root.body !== ""; text: root.body; textFormat: Text.StyledText; maximumLineCount: 1; elide: Text.ElideRight; opacity: 0.72; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                }
                RoundButton { Layout.preferredWidth: 28; Layout.preferredHeight: 28; glyph: "window-close-symbolic"; tip: i18n("Dismiss notification"); onClicked: root.isWeather ? root.shown = false : root.dismiss() }
            }
            // how long it has left
            Rectangle { anchors { left: parent.left; bottom: parent.bottom; leftMargin: 10 } width: (parent.width - 20) * root.remaining; height: 2; radius: 1; color: Kirigami.Theme.highlightColor }
        }
    }
}
