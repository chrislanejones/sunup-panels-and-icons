import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NM
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// A spot at the left end of the taskbar. Empty until a notification arrives,
// then shows it for as long as its popup would have stayed.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.status: shown ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus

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
    function stillThere() { if (shown && find(shownId) < 0) shown = false }
    function dismiss() {          // the X: gone from the bar and from the history
        const i = find(shownId)
        shown = false
        if (i >= 0) list.close(list.index(i, 0))
    }
    function open() {
        const i = find(shownId)
        if (i >= 0 && opens) { list.invokeDefaultAction(list.index(i, 0), NM.Notifications.Close); shown = false }
    }
    // the history keeps it; it only leaves the bar
    NumberAnimation { id: countdown; target: root; property: "remaining"; from: 1; to: 0; duration: root.lasts; paused: running && root.hovered; onFinished: root.shown = false }
    property real remaining: 0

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
        property real wide: on ? Math.min(360, Screen.width * 0.25) : 0
        Behavior on wide { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        Layout.minimumWidth: wide
        Layout.preferredWidth: wide
        Layout.maximumWidth: wide
        clip: true

        Rectangle {
            id: card
            anchors { fill: parent; leftMargin: 6; rightMargin: 2; topMargin: 3; bottomMargin: 3 }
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
                RoundButton { Layout.preferredWidth: 28; Layout.preferredHeight: 28; glyph: "window-close-symbolic"; tip: i18n("Dismiss notification"); onClicked: root.dismiss() }
            }
            // how long it has left
            Rectangle { anchors { left: parent.left; bottom: parent.bottom; leftMargin: 10 } width: (parent.width - 20) * root.remaining; height: 2; radius: 1; color: Kirigami.Theme.highlightColor }
        }
    }
}
