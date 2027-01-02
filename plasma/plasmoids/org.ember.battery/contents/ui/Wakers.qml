// Apps that ask to keep the computer awake. Unblock lets it sleep anyway; KDE
// remembers that until you choose Allow again.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.batterymonitor

ColumnLayout {
    id: wakers
    readonly property var requests: Array.from(control.requestedInhibitions).filter(r => r.reason !== "Coffee cup is on")
    visible: requests.length > 0
    spacing: 8
    InhibitionControl { id: control }
    PC3.Label { text: i18n("Keeping your computer awake"); font.weight: Font.Bold; color: Kirigami.Theme.disabledTextColor }
    Repeater {
        model: wakers.requests
        Rectangle {
            id: row
            required property var modelData
            readonly property string who: modelData.prettyName || modelData.appName
            Layout.fillWidth: true
            implicitHeight: 56
            radius: 10
            color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PC3.Label { Layout.fillWidth: true; text: row.who; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.Bold; opacity: row.modelData.allowed ? 1 : 0.6 }
                    PC3.Label { Layout.fillWidth: true; text: row.modelData.allowed ? row.modelData.reason : i18n("Blocked"); textFormat: Text.PlainText; elide: Text.ElideRight; color: Kirigami.Theme.disabledTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                }
                T.AbstractButton {
                    id: flip
                    implicitHeight: 30
                    implicitWidth: word.implicitWidth + 24
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: row.modelData.allowed ? i18n("Unblock: let the computer sleep despite %1", row.who) : i18n("Allow %1 to keep it awake again", row.who)
                    onClicked: control.setInhibitionAllowed(row.modelData.appName, row.modelData.reason, !row.modelData.allowed)
                    Keys.onReturnPressed: clicked()
                    background: Rectangle { radius: 15; color: Qt.alpha(Kirigami.Theme.textColor, flip.down ? 0.24 : flip.hovered ? 0.18 : 0.11); border.width: flip.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
                    contentItem: PC3.Label { id: word; text: row.modelData.allowed ? i18n("Unblock") : i18n("Allow"); font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
            }
        }
    }
}
