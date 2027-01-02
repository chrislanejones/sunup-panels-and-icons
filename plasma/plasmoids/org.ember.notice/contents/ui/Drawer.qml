// The drawer on the left: what you missed at the top, the weather at the bottom.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NM
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid

FocusScope {
    id: drawer
    property var history        // the notification list
    property var weather
    property date now: new Date()
    readonly property int hours: 36
    signal close()
    property bool copied: false      // the clipboard tab, in place of notifications
    focus: true
    NM.Settings { id: settings }
    Keys.onEscapePressed: close()

    function ago(t) {
        const m = Math.max(0, Math.round((now - t) / 60000))
        return m < 1 ? i18n("now") : m < 60 ? i18n("%1 min ago", m) : i18n("%1 h ago", Math.floor(m / 60))
    }

    // one by one: nothing here is ever marked as expired, so KDE's "clear" would skip them
    function clearAll() {
        for (let i = history.count - 1; i >= 0; i--) history.close(history.index(i, 0))
    }

    component Pill: T.AbstractButton {
        id: pill
        property bool on: false
        implicitHeight: 30
        implicitWidth: word.implicitWidth + 28
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.name: text
        Keys.onReturnPressed: clicked()
        background: Rectangle { radius: 15; color: pill.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, pill.down ? 0.20 : pill.hovered ? 0.15 : 0.08); border.width: pill.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
        contentItem: PC3.Label { id: word; text: pill.text; textFormat: Text.PlainText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.weight: Font.DemiBold; color: pill.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
    }
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    ColumnLayout {
        anchors { fill: parent; margins: 8; bottomMargin: 14 }
        spacing: 8

        RowLayout {
            spacing: 4
            Pill { Layout.fillWidth: true; Layout.preferredWidth: 1; text: i18n("Notifications"); on: !drawer.copied; onClicked: drawer.copied = false }
            Pill { Layout.fillWidth: true; Layout.preferredWidth: 1; text: i18n("Clipboard"); on: drawer.copied; onClicked: drawer.copied = true }
        }
        PC3.Label { visible: !drawer.copied; Layout.leftMargin: 8; text: i18n("Last %1 hours", drawer.hours); font.weight: Font.Bold }
        Loader {
            id: clips
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: drawer.copied
            active: drawer.copied
            source: "Clipboard.qml"
            onLoaded: item.picked.connect(() => drawer.close())
        }
        Item {
            visible: !drawer.copied
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: rows
                anchors.fill: parent
                clip: true
                model: drawer.history
                boundsBehavior: Flickable.StopAtBounds
                PC3.ScrollBar.vertical: PC3.ScrollBar {}
                delegate: Item {
                    id: row
                    required property int index
                    required property var model
                    readonly property var when: model.updated && model.updated.getTime() ? model.updated : model.created
                    readonly property bool fresh: drawer.now - when < drawer.hours * 3600000
                    width: ListView.view.width
                    height: fresh ? body.implicitHeight + 22 : 0
                    visible: fresh
                    Rectangle {
                        anchors { fill: parent; bottomMargin: 6 }
                        radius: 12
                        color: Qt.alpha(Kirigami.Theme.textColor, tap.containsMouse ? 0.11 : 0.06)
                        MouseArea {
                            id: tap
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: if (row.model.hasDefaultAction) { drawer.history.invokeDefaultAction(drawer.history.index(row.index, 0), NM.Notifications.Close); drawer.close() }
                        }
                        RowLayout {
                            id: body
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 2 }
                            spacing: 10
                            Kirigami.Icon { Layout.preferredWidth: 28; Layout.preferredHeight: 28; Layout.alignment: Qt.AlignTop; source: row.model.image || row.model.iconName || row.model.applicationIconName || "preferences-desktop-notification" }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                PC3.Label { Layout.fillWidth: true; text: row.model.summary || row.model.applicationName || ""; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.DemiBold }
                                PC3.Label { Layout.fillWidth: true; visible: text !== ""; text: String(row.model.body || "").replace(/<\?xml[^>]*>|<\/?html>/g, ""); textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                                PC3.Label { text: drawer.ago(row.when); color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                            }
                            RoundButton { Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 28; Layout.preferredHeight: 28; glyph: "window-close-symbolic"; tip: i18n("Dismiss notification"); onClicked: drawer.history.close(drawer.history.index(row.index, 0)) }
                        }
                    }
                }
            }
            PC3.Label { anchors.centerIn: parent; visible: rows.contentHeight <= 0; text: i18n("Nothing you missed"); color: Kirigami.Theme.disabledTextColor }
        }

        // clear on the left, the same size as the two tabs; do not disturb on the right
        RowLayout {
            spacing: 4
            Pill {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                readonly property bool any: drawer.copied ? !!clips.item && clips.item.count > 0 : rows.contentHeight > 0
                enabled: any
                opacity: any ? 1 : 0.45
                text: !drawer.copied ? i18n("Clear notifications") : clips.item && clips.item.sure ? i18n("Click again to clear") : i18n("Clear clipboard")
                onClicked: if (drawer.copied) clips.item.clear(); else drawer.clearAll()
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 30
                PC3.CheckBox {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    id: quiet
                    visible: !drawer.copied      // nothing to do with the clipboard
                    text: i18n("Do not disturb")
                    // the same switch as the tile in Quick Settings
                    readonly property bool asked: { const d = settings.notificationsInhibitedUntil; return !isNaN(d.getTime()) && d > drawer.now }
                    checked: asked
                    onToggled: {
                        if (checked) { const d = new Date(); d.setFullYear(d.getFullYear() + 1); settings.notificationsInhibitedUntil = d }
                        else settings.notificationsInhibitedUntil = undefined
                        settings.save()
                        drawer.now = new Date()
                        checked = Qt.binding(() => asked)
                    }
                }
            }
        }

        Card {
            implicitHeight: sky.implicitHeight + 20
            ColumnLayout {
                id: sky
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 8

                // no towns yet: weather is off
                PC3.Label { visible: !drawer.weather.on; text: i18n("Weather is off"); font.weight: Font.Bold }
                PC3.Label { visible: !drawer.weather.on; Layout.fillWidth: true; wrapMode: Text.Wrap; text: i18n("Add a town to turn it on, up to %1. Only your towns are sent, to open-meteo.com.", drawer.weather.most); color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }

                RowLayout {
                    visible: drawer.weather.on
                    spacing: 4
                    PC3.Label { Layout.fillWidth: true; text: i18n("Weather"); font.weight: Font.Bold }
                    Pill { text: "°F"; on: drawer.weather.fahrenheit; Accessible.name: i18n("Fahrenheit"); onClicked: drawer.weather.useUnit("f") }
                    Pill { text: "°C"; on: !drawer.weather.fahrenheit; Accessible.name: i18n("Celsius"); onClicked: drawer.weather.useUnit("c") }
                }
                // a row for each town: its name, then three days
                Repeater {
                    model: drawer.weather.cities
                    Rectangle {
                        id: city
                        required property int index
                        required property var modelData
                        readonly property var sky: drawer.weather.forecasts[drawer.weather.key(modelData)]
                        Layout.fillWidth: true
                        implicitHeight: 70
                        radius: 10
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 2 }
                            spacing: 4
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                PC3.Label { Layout.fillWidth: true; text: city.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.Bold }
                                PC3.Label { Layout.fillWidth: true; text: city.sky ? city.sky.temp + "° " + i18n("now") : i18n("Loading…"); elide: Text.ElideRight; color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                            }
                            Repeater {
                                model: city.sky ? city.sky.days.slice(0, 3) : []
                                ColumnLayout {
                                    id: day
                                    required property int index
                                    required property var modelData
                                    Layout.preferredWidth: 58
                                    Layout.maximumWidth: 58
                                    spacing: 0
                                    Accessible.role: Accessible.StaticText
                                    Accessible.name: Qt.locale().toString(modelData.date, "dddd") + ", " + drawer.weather.words(modelData.code) + ", " + modelData.high + "°, " + modelData.low + "°"
                                    PC3.Label { Layout.alignment: Qt.AlignHCenter; text: day.index === 0 ? i18n("Today") : Qt.locale().toString(day.modelData.date, "ddd"); font.pointSize: Kirigami.Theme.smallFont.pointSize }
                                    Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 22; Layout.preferredHeight: 22; source: drawer.weather.drawing(day.modelData.code); isMask: true; color: Kirigami.Theme.textColor }
                                    PC3.Label { Layout.alignment: Qt.AlignHCenter; text: day.modelData.high + "° <font color='" + Kirigami.Theme.disabledTextColor + "'>" + day.modelData.low + "°</font>"; textFormat: Text.StyledText; font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                                }
                            }
                            RoundButton { Layout.preferredWidth: 26; Layout.preferredHeight: 26; glyph: "window-close-symbolic"; tip: i18n("Remove %1", city.modelData.name); onClicked: drawer.weather.remove(city.index) }
                        }
                    }
                }
                // add another
                RowLayout {
                    visible: drawer.weather.cities.length < drawer.weather.most
                    PC3.TextField { id: town; Layout.fillWidth: true; placeholderText: drawer.weather.on ? i18n("Add a town or city") : i18n("Town or city"); Accessible.name: placeholderText; onAccepted: drawer.weather.find(text) }
                    Pill { text: i18n("Find"); onClicked: drawer.weather.find(town.text) }
                }
                Repeater {
                    model: drawer.weather.matches
                    Pill { required property var modelData; Layout.fillWidth: true; text: modelData.name + (modelData.where ? ", " + modelData.where : ""); onClicked: { town.text = ""; drawer.weather.choose(modelData) } }
                }
                PC3.Label { visible: drawer.weather.problem !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; text: drawer.weather.problem; color: Kirigami.Theme.negativeTextColor }
                RowLayout {
                    visible: drawer.weather.on
                    Pill { text: i18n("Weather updates"); on: Plasmoid.configuration.announce; Accessible.checkable: true; Accessible.checked: on; onClicked: Plasmoid.configuration.announce = !Plasmoid.configuration.announce }
                }
                PC3.Label { visible: drawer.weather.on; text: i18n("Weather by Open-Meteo.com. Not official warnings."); color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }
            }
        }
    }
}
