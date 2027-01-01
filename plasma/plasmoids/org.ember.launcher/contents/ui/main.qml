import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons

PlasmoidItem {
    id: root
    Plasmoid.icon: "start-here-kde"
    toolTipMainText: i18n("Start menu")
    toolTipSubText: ""
    hideOnWindowDeactivate: true
    activationTogglesExpanded: true
    preferredRepresentation: compactRepresentation

    // Pinned the first time the menu runs. Apps that are not installed are skipped.
    readonly property var firstPins: [
        "org.kde.dolphin.desktop", "preferred://browser", "org.kde.konsole.desktop",
        "com.mitchellh.ghostty.desktop", "t3code.desktop", "code.desktop", "org.kde.kate.desktop",
        "discord.desktop", "thunderbird.desktop", "obsidian.desktop", "spotify.desktop",
        "com.obsproject.Studio.desktop", "org.kde.kdenlive.desktop", "vlc.desktop", "gimp.desktop",
        "steam.desktop", "libreoffice-startcenter.desktop", "org.kde.discover.desktop",
        "systemsettings.desktop", "org.kde.kcalc.desktop", "org.kde.spectacle.desktop"
    ]

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.ember.launcher.favorites")
            if (!Plasmoid.configuration.pinned) {
                favoritesModel.portOldFavorites(root.firstPins)
                Plasmoid.configuration.pinned = true
            }
            refresh()
        }
    }
    Kicker.RunnerModel {
        id: runner
        appletInterface: root
        favoritesModel: rootModel.favoritesModel
        mergeResults: true
        runners: ["krunner_services", "krunner_systemsettings", "calculator", "baloosearch", "krunner_placesrunner", "krunner_recentdocuments", "krunner_sessions", "krunner_powerdevil", "krunner_shell"]
    }
    Kicker.RecentUsageModel { id: recents; favoritesModel: rootModel.favoritesModel; shownItems: Kicker.RecentUsageModel.OnlyDocs; ordering: 0 }
    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: me }

    property var allApps: null
    function findApps() {
        for (let i = 0; i < rootModel.count; i++) {
            const m = rootModel.modelForRow(i)
            if (m && m.count > 0) { allApps = m; return }
        }
    }
    Connections { target: rootModel; function onRefreshed() { root.findApps() } function onCountChanged() { root.findApps() } }

    compactRepresentation: MouseArea {
        hoverEnabled: true
        Layout.minimumWidth: height
        Layout.maximumWidth: height
        Accessible.name: i18n("Start menu")
        Accessible.role: Accessible.Button
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 8; height: width; source: Plasmoid.icon; active: parent.containsMouse }
    }

    fullRepresentation: FocusScope {
        id: full
        property bool showAll: false
        readonly property bool searching: search.text.trim() !== ""
        readonly property var found: runner.count > 0 ? runner.modelForRow(0) : null
        Layout.preferredWidth: 640
        Layout.minimumWidth: 640
        Layout.maximumWidth: 640
        Layout.preferredHeight: 640
        Layout.minimumHeight: 640
        Layout.maximumHeight: 640
        function launch(model, row) { if (model && row >= 0) { model.trigger(row, "", null); root.expanded = false } }
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) { search.text = ""; full.showAll = false; search.forceActiveFocus(); rootModel.refresh() }
            }
        }
        Connections { target: runner; function onCountChanged() { Qt.callLater(() => { foundList.currentIndex = 0 }) } }
        Keys.onEscapePressed: { if (searching) search.text = ""; else root.expanded = false }

        component AppCell: PC3.ItemDelegate {
            id: cell
            required property int index
            required property var model
            property var source
            padding: 0
            Accessible.name: model.display || ""
            background: Rectangle {
                anchors { fill: parent; margins: 3 }
                radius: 12
                color: Qt.alpha(Kirigami.Theme.textColor, cell.down ? 0.16 : cell.hovered ? 0.09 : 0)
                border.width: cell.GridView.isCurrentItem && cell.GridView.view.activeFocus ? 2 : 0
                border.color: Kirigami.Theme.focusColor
            }
            contentItem: Item {
                Kirigami.Icon { id: pic; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 } width: 54; height: 54; source: cell.model.decoration; animated: false }
                PC3.Label { anchors { top: pic.bottom; topMargin: 7; left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6 } text: cell.model.display || ""; textFormat: Text.PlainText; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
            }
            onClicked: full.launch(source, index)
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: { pinMenu.appId = cell.model.favoriteId || ""; if (pinMenu.appId) pinMenu.popup() } }
        }
        PC3.Menu {
            id: pinMenu
            property string appId
            readonly property bool isPinned: appId !== "" && rootModel.favoritesModel.isFavorite(appId)
            PC3.MenuItem {
                icon.name: pinMenu.isPinned ? "window-unpin" : "window-pin"
                text: pinMenu.isPinned ? i18n("Unpin from Start") : i18n("Pin to Start")
                onTriggered: pinMenu.isPinned ? rootModel.favoritesModel.removeFavorite(pinMenu.appId) : rootModel.favoritesModel.addFavorite(pinMenu.appId)
            }
        }
        component Heading: PC3.Label { font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.smallFont.pointSize; color: Kirigami.Theme.disabledTextColor }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            PC3.TextField {
                id: search
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.preferredHeight: 48
                leftPadding: 16
                focus: true
                placeholderText: i18n("Search apps and files")
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                background: Rectangle {
                    radius: 12
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.05)
                    border.width: search.activeFocus ? 2 : 1
                    border.color: search.activeFocus ? Kirigami.Theme.focusColor : Qt.alpha(Kirigami.Theme.textColor, 0.25)
                }
                onTextChanged: runner.query = text.trim()
                onAccepted: if (full.searching) full.launch(full.found, foundList.currentIndex)
                Keys.onDownPressed: full.searching ? foundList.incrementCurrentIndex() : (full.showAll ? allGrid : pins).forceActiveFocus()
                Keys.onUpPressed: if (full.searching) foundList.decrementCurrentIndex()
            }

            // search results
            ListView {
                id: foundList
                visible: full.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                clip: true
                model: full.searching ? full.found : null
                highlightMoveDuration: 0
                onCountChanged: if (count > 0 && currentIndex < 0) currentIndex = 0
                highlight: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.highlightColor, 0.24) }
                delegate: PC3.ItemDelegate {
                    id: hit
                    required property int index
                    required property var model
                    width: ListView.view.width
                    height: 54
                    background: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, hit.hovered && !hit.ListView.isCurrentItem ? 0.08 : 0) }
                    contentItem: RowLayout {
                        spacing: 14
                        Kirigami.Icon { Layout.leftMargin: 6; Layout.preferredWidth: 36; Layout.preferredHeight: 36; source: hit.model.decoration; animated: false }
                        PC3.Label { Layout.fillWidth: true; text: hit.model.display || ""; textFormat: Text.PlainText; elide: Text.ElideRight }
                        PC3.Label { Layout.rightMargin: 8; Layout.maximumWidth: 220; text: hit.model.group || ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                    }
                    onClicked: full.launch(full.found, index)
                }
                PC3.Label { anchors.centerIn: parent; visible: foundList.count === 0 && !runner.querying; text: i18n("Nothing found"); color: Kirigami.Theme.disabledTextColor }
            }

            // pinned, or every app
            RowLayout {
                visible: !full.searching
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 14
                Heading { text: full.showAll ? i18n("All apps") : i18n("Pinned"); Layout.fillWidth: true }
                PC3.ToolButton { text: full.showAll ? i18n("Back to pinned") : i18n("All apps"); onClicked: { if (!root.allApps) root.findApps(); full.showAll = !full.showAll } }
            }
            GridView {
                id: pins
                visible: !full.searching && !full.showAll
                Layout.fillWidth: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                Layout.preferredHeight: 312
                cellWidth: Math.floor(width / 6)
                cellHeight: 104
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                model: rootModel.favoritesModel
                delegate: AppCell { width: pins.cellWidth; height: pins.cellHeight; source: rootModel.favoritesModel }
                Keys.onReturnPressed: full.launch(rootModel.favoritesModel, currentIndex)
                Keys.onUpPressed: currentIndex < 6 ? search.forceActiveFocus() : moveCurrentIndexUp()
                PC3.ScrollBar.vertical: PC3.ScrollBar {}
            }
            GridView {
                id: allGrid
                visible: !full.searching && full.showAll
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                cellWidth: Math.floor(width / 6)
                cellHeight: 104
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                model: full.showAll ? root.allApps : null
                delegate: AppCell { width: allGrid.cellWidth; height: allGrid.cellHeight; source: root.allApps }
                Keys.onReturnPressed: full.launch(root.allApps, currentIndex)
                Keys.onUpPressed: currentIndex < 6 ? search.forceActiveFocus() : moveCurrentIndexUp()
                PC3.ScrollBar.vertical: PC3.ScrollBar {}
            }

            // recent files
            Heading { visible: recentBox.visible; text: i18n("Recent"); Layout.leftMargin: 20; Layout.topMargin: 8; Layout.bottomMargin: 2 }
            GridLayout {
                id: recentBox
                visible: !full.searching && !full.showAll && recents.count > 0
                Layout.fillWidth: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                columns: 2
                columnSpacing: 4
                rowSpacing: 0
                uniformCellWidths: true
                Repeater {
                    model: recents
                    delegate: PC3.ItemDelegate {
                        id: rec
                        required property int index
                        required property var model
                        visible: index < 4
                        Layout.fillWidth: true
                        Layout.preferredHeight: visible ? 46 : 0
                        background: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, rec.hovered ? 0.09 : 0) }
                        contentItem: RowLayout {
                            spacing: 12
                            Kirigami.Icon { Layout.leftMargin: 4; Layout.preferredWidth: 32; Layout.preferredHeight: 32; source: rec.model.decoration; animated: false }
                            PC3.Label { Layout.fillWidth: true; text: rec.model.display || ""; textFormat: Text.PlainText; elide: Text.ElideMiddle }
                        }
                        onClicked: full.launch(recents, index)
                    }
                }
            }
            Item { Layout.fillHeight: true; visible: !full.searching && !full.showAll }

            // you, and power
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                Layout.leftMargin: 18
                Layout.rightMargin: 12
                spacing: 4
                Rectangle {
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17; color: Kirigami.Theme.highlightColor
                    PC3.Label { anchors.centerIn: parent; text: (me.fullName || me.loginName || "?").charAt(0).toUpperCase(); color: Kirigami.Theme.highlightedTextColor; font.weight: Font.DemiBold }
                }
                PC3.Label { Layout.leftMargin: 8; Layout.fillWidth: true; text: me.fullName || me.loginName; textFormat: Text.PlainText; font.weight: Font.DemiBold; elide: Text.ElideRight }
                RoundButton { glyph: "system-lock-screen-symbolic"; tip: i18n("Lock"); enabled: session.canLock; onClicked: { root.expanded = false; session.lock() } }
                RoundButton { glyph: "system-suspend-symbolic"; tip: i18n("Sleep"); enabled: session.canSuspend; onClicked: { root.expanded = false; session.suspend() } }
                RoundButton { glyph: "system-reboot-symbolic"; tip: i18n("Restart"); enabled: session.canReboot; onClicked: { root.expanded = false; session.requestReboot() } }
                RoundButton { glyph: "system-shutdown-symbolic"; tip: i18n("Shut down"); enabled: session.canShutdown; onClicked: { root.expanded = false; session.requestShutdown() } }
            }
        }
    }
}
