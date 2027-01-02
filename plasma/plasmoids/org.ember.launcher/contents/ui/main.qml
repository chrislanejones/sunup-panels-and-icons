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

    // What to pin for an entry. Settings pages found by searching have no ID of
    // their own, so use the name of their app file.
    function pinId(entry) {
        if (entry.favoriteId) return entry.favoriteId
        const file = String(entry.url || "").match(/\/([^\/]+\.desktop)$/)
        return file ? decodeURIComponent(file[1]) : ""
    }

    // The first group is every app, A to Z. The others are KDE's categories, each A to Z.
    property var allApps: null
    property var groups: []
    function findApps() {
        let all = null
        const list = []
        for (let i = 0; i < rootModel.count; i++) {
            const m = rootModel.modelForRow(i)
            if (!m || m.count < 1) continue
            if (!all) { all = m; continue }
            const at = rootModel.index(i, 0)
            list.push({ name: rootModel.data(at, Qt.DisplayRole) || "", icon: glyphFor(rootModel.data(at, Qt.DecorationRole)), apps: m })
        }
        list.sort((a, b) => a.name.localeCompare(b.name))
        allApps = all
        groups = list
    }
    // KDE's category icons are a mix of styles, so use the Ember ones where there is one.
    readonly property var drawn: ["development", "education", "games", "graphics", "internet", "network", "multimedia", "office", "science", "education-science", "engineering", "system", "utilities", "accessories", "other", "all", "help"]
    function glyphFor(decoration) {
        const name = String(decoration && decoration.name ? decoration.name : decoration)
        const kind = name.replace(/^applications-/, "").replace(/-symbolic$/, "")
        if (name.startsWith("applications-") && drawn.includes(kind)) return "ember-category-" + kind
        return name.startsWith("preferences-") ? "configure" : decoration
    }
    Connections { target: rootModel; function onRefreshed() { root.findApps() } function onCountChanged() { root.findApps() } }

    compactRepresentation: MouseArea {
        hoverEnabled: true
        Layout.minimumWidth: height
        Layout.maximumWidth: height
        Accessible.name: i18n("Start menu")
        Accessible.role: Accessible.Button
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon { anchors.centerIn: parent; width: Math.min(Math.min(parent.width, parent.height) - 2, 40); height: width; roundToIconSize: false; source: Plasmoid.icon; active: parent.containsMouse }
    }

    fullRepresentation: FocusScope {
        id: full
        property string view: "pinned"   // pinned, groups or all
        readonly property bool searching: search.text.trim() !== ""
        readonly property var found: runner.count > 0 ? runner.modelForRow(0) : null
        // 640 square, or smaller when the screen is small or heavily scaled
        readonly property int wide: Math.min(640, Screen.width - 24)
        readonly property int tall: Math.max(420, Math.min(640, Screen.height - 80))
        readonly property bool short_: tall < 600
        Layout.preferredWidth: wide
        Layout.minimumWidth: wide
        Layout.maximumWidth: wide
        Layout.preferredHeight: tall
        Layout.minimumHeight: tall
        Layout.maximumHeight: tall
        function launch(model, row) { if (model && row >= 0) { model.trigger(row, "", null); root.expanded = false } }
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) { search.text = ""; full.view = "pinned"; search.forceActiveFocus(); rootModel.refresh() }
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
                Kirigami.Icon {
                    id: pic
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 9 }
                    width: 50; height: 50; source: cell.model.decoration; animated: false
                    scale: cell.down ? 0.94 : cell.hovered ? 1.07 : 1
                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
                }
                PC3.Label { anchors { top: pic.bottom; topMargin: 4; left: parent.left; right: parent.right; leftMargin: 5; rightMargin: 5 } text: cell.model.display || ""; textFormat: Text.PlainText; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.92; elide: Text.ElideRight }
            }
            onClicked: full.launch(source, index)
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: { pinMenu.show(cell.model) } }
        }
        PC3.Menu {
            id: pinMenu
            property string appId
            function show(entry) { appId = root.pinId(entry); if (appId) popup() }
            readonly property bool isPinned: appId !== "" && rootModel.favoritesModel.isFavorite(appId)
            PC3.MenuItem {
                icon.name: pinMenu.isPinned ? "window-unpin" : "window-pin"
                text: pinMenu.isPinned ? i18n("Unpin from Start") : i18n("Pin to Start")
                onTriggered: pinMenu.isPinned ? rootModel.favoritesModel.removeFavorite(pinMenu.appId) : rootModel.favoritesModel.addFavorite(pinMenu.appId)
            }
        }
        // small rounded button
        component Badge: PC3.AbstractButton {
            id: badge
            property bool on: false
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            implicitHeight: 30
            implicitWidth: label.implicitWidth + 28
            Accessible.role: Accessible.Button
            Accessible.name: text
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
            background: Rectangle {
                radius: height / 2
                color: badge.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, badge.down ? 0.20 : badge.hovered ? 0.15 : 0.08)
                border.width: badge.activeFocus ? 2 : 0
                border.color: badge.on ? Kirigami.Theme.textColor : Kirigami.Theme.focusColor
            }
            contentItem: PC3.Label { id: label; text: badge.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold; color: badge.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
        }
        // Click a badge to open that view, and again to go back to the pinned apps.
        component ViewBadge: Badge {
            property string view
            on: full.view === view
            onClicked: { if (!root.allApps) root.findApps(); full.view = on ? "pinned" : view }
        }
        // one line: icon left, name right
        component Line: PC3.ItemDelegate {
            id: line
            property var glyph
            property real glyphSize: 32
            property bool current: false
            height: 44
            padding: 0
            leftPadding: 10
            rightPadding: 10
            Accessible.name: text
            Keys.onReturnPressed: clicked()
            background: Rectangle {
                radius: 10
                color: line.current ? Qt.alpha(Kirigami.Theme.highlightColor, 0.20) : Qt.alpha(Kirigami.Theme.textColor, line.down ? 0.16 : line.hovered ? 0.09 : 0)
                border.width: line.activeFocus ? 2 : 0
                border.color: Kirigami.Theme.focusColor
            }
            contentItem: RowLayout {
                spacing: 12
                Kirigami.Icon { Layout.preferredWidth: line.glyphSize; Layout.preferredHeight: line.glyphSize; source: line.glyph; animated: false }
                PC3.Label { Layout.fillWidth: true; text: line.text; textFormat: Text.PlainText; elide: Text.ElideRight }
            }
        }
        component Title: PC3.Label { font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1 }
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
                Keys.onDownPressed: full.searching ? foundList.incrementCurrentIndex() : (full.view === "all" ? allGrid : full.view === "groups" ? groupList : pins).forceActiveFocus()
                Keys.onUpPressed: if (full.searching) foundList.decrementCurrentIndex()
            }

            // search results
            ListView {
                id: foundList
                visible: full.searching
                Layout.fillWidth: true
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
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
                    TapHandler { acceptedButtons: Qt.RightButton; onTapped: pinMenu.show(hit.model) }
                }
                PC3.Label { anchors.centerIn: parent; visible: foundList.count === 0 && !runner.querying; text: i18n("Nothing found"); color: Kirigami.Theme.disabledTextColor }
            }

            // what you are looking at, and the other two ways to look
            Title { visible: !full.searching; text: full.view === "groups" ? i18n("Categories") : full.view === "all" ? i18n("All apps") : i18n("Pinned"); Layout.leftMargin: 20; Layout.topMargin: 2 }
            RowLayout {
                visible: !full.searching
                Layout.leftMargin: 18
                Layout.topMargin: 8
                Layout.bottomMargin: 10
                spacing: 8
                ViewBadge { view: "groups"; text: i18n("Categories") }
                ViewBadge { view: "all"; text: i18n("All apps") }
                Badge { visible: full.view !== "pinned"; text: i18n("Back to pinned"); onClicked: { full.view = "pinned"; search.forceActiveFocus() } }
            }
            GridView {
                id: pins
                visible: !full.searching && full.view === "pinned"
                Layout.fillWidth: true
                Layout.leftMargin: 14
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                Layout.rightMargin: 14
                // As tall as its rows. More than three rows scroll.
                Layout.preferredHeight: cellHeight * Math.max(1, Math.min(full.short_ ? 2 : 3, Math.ceil(count / 6)))
                cellWidth: Math.floor((width - (count > 18 ? 16 : 0)) / 6)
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
                visible: !full.searching && full.view === "all"
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 14
                Layout.rightMargin: 6
                cellWidth: Math.floor((width - 20) / 6)
                cellHeight: 104
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                model: full.view === "all" ? root.allApps : null
                delegate: AppCell { width: allGrid.cellWidth; height: allGrid.cellHeight; source: root.allApps }
                Keys.onReturnPressed: full.launch(root.allApps, currentIndex)
                Keys.onUpPressed: currentIndex < 6 ? search.forceActiveFocus() : moveCurrentIndexUp()
                PC3.ScrollBar.vertical: PC3.ScrollBar {}
            }

            // categories on the left, and every app under its category on the right
            FocusScope {
                id: groupList
                visible: !full.searching && full.view === "groups"
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 14
                Layout.rightMargin: 6
                property int current: 0
                function jump(i) {
                    const s = sections.itemAt(i)
                    if (!s) return
                    glide.stop()
                    glide.to = Math.max(0, Math.min(s.y, flick.contentHeight - flick.height))
                    glide.start()
                    current = i
                }
                Flickable {
                    id: rail
                    width: 190
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    contentHeight: names.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: names
                        width: parent.width
                        Repeater {
                            model: root.groups
                            delegate: Line {
                                required property int index
                                required property var modelData
                                width: names.width
                                height: 40
                                glyphSize: 22
                                glyph: modelData.icon
                                text: modelData.name
                                focus: index === 0
                                current: groupList.current === index
                                onClicked: groupList.jump(index)
                                Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
                                Keys.onUpPressed: index === 0 ? search.forceActiveFocus() : nextItemInFocusChain(false).forceActiveFocus()
                                Keys.onRightPressed: { groupList.jump(index); sections.itemAt(index).first.forceActiveFocus() }
                            }
                        }
                    }
                }
                Rectangle { anchors { left: rail.right; leftMargin: 7; top: parent.top; bottom: parent.bottom; bottomMargin: 10 } width: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
                Flickable {
                    id: flick
                    anchors { left: rail.right; leftMargin: 15; right: parent.right; top: parent.top; bottom: parent.bottom }
                    contentHeight: column.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    NumberAnimation { id: glide; target: flick; property: "contentY"; duration: 180; easing.type: Easing.OutCubic }
                    // keep the left side in step while scrolling
                    onContentYChanged: {
                        if (glide.running) return
                        let at = 0
                        for (let i = 0; i < sections.count; i++) { const s = sections.itemAt(i); if (s && s.y <= contentY + 24) at = i }
                        if (atYEnd && contentY > 0) at = sections.count - 1
                        groupList.current = at
                    }
                    function reveal(item) {
                        const y = item.mapToItem(column, 0, 0).y
                        if (y < contentY) contentY = Math.max(0, y - 30)
                        else if (y + item.height > contentY + height) contentY = y + item.height - height
                    }
                    PC3.ScrollBar.vertical: PC3.ScrollBar {}
                    Column {
                        id: column
                        width: flick.width - 14
                        Repeater {
                            id: sections
                            model: full.view === "groups" ? root.groups : []
                            delegate: Column {
                                id: section
                                required property var modelData
                                property alias first: title
                                width: column.width
                                bottomPadding: 10
                                Heading { id: title; text: section.modelData.name; leftPadding: 10; height: 28; verticalAlignment: Text.AlignVCenter; Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus() }
                                Repeater {
                                    model: section.modelData.apps
                                    delegate: Line {
                                        required property int index
                                        required property var model
                                        width: section.width
                                        glyph: model.decoration
                                        text: model.display || ""
                                        onClicked: full.launch(section.modelData.apps, index)
                                        onActiveFocusChanged: if (activeFocus) flick.reveal(this)
                                        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
                                        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
                                        Keys.onLeftPressed: names.children[groupList.current].forceActiveFocus()
                                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: { pinMenu.show(model) } }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // recent files
            Title { visible: recentBox.visible; text: i18n("Recent"); Layout.leftMargin: 20; Layout.topMargin: 10; Layout.bottomMargin: 4 }
            GridLayout {
                id: recentBox
                visible: !full.searching && full.view === "pinned" && recents.count > 0 && full.tall >= 560
                Layout.fillWidth: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                // fewer rows of pinned apps leave room for more recent files
                readonly property int most: full.short_ || pins.count > 12 ? 2 : pins.count > 6 ? 6 : 10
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
                        visible: index < recentBox.most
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
            Item { Layout.fillHeight: true; visible: !full.searching && full.view === "pinned" }
            Badge {
                visible: recentBox.visible
                Layout.leftMargin: 18
                Layout.bottomMargin: 12
                text: i18n("Clear recent")
                onClicked: { recents.trigger(0, "forgetAll", null); search.forceActiveFocus() }
            }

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
