// What you copied, newest first. Click one to copy it again. KDE's clipboard
// service keeps the history; this only shows it.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.clipboard as Klipper

ColumnLayout {
    id: page
    spacing: 8
    signal picked()
    property var history: Klipper.HistoryModel {}
    property bool sure: false      // clearing asks twice

    ListView {
        id: rows
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: page.history
        boundsBehavior: Flickable.StopAtBounds
        PC3.ScrollBar.vertical: PC3.ScrollBar {}
        delegate: PC3.ItemDelegate {
            id: row
            required property var model
            readonly property bool picture: String(model.decoration || "") !== ""
            width: ListView.view.width
            height: picture ? 96 : Math.max(44, words.implicitHeight + 20)
            padding: 0
            Accessible.name: picture ? i18n("A picture. Copy it again") : i18n("Copy again: %1", String(model.display).slice(0, 80))
            onClicked: { page.history.moveToTop(model.uuid); page.picked() }
            Keys.onReturnPressed: clicked()
            background: Rectangle {
                radius: 12
                color: Qt.alpha(Kirigami.Theme.textColor, row.down ? 0.16 : row.hovered ? 0.11 : 0.06)
                border.width: row.visualFocus ? 2 : 0
                border.color: Kirigami.Theme.focusColor
            }
            contentItem: RowLayout {
                spacing: 6
                Image { visible: row.picture; Layout.leftMargin: 10; Layout.fillWidth: true; Layout.preferredHeight: 76; source: row.picture ? row.model.decoration : ""; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; asynchronous: true; sourceSize.height: 152 }
                PC3.Label { id: words; visible: !row.picture; Layout.leftMargin: 10; Layout.fillWidth: true; text: String(row.model.display || "").trim().slice(0, 400); textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                RoundButton { Layout.preferredWidth: 28; Layout.preferredHeight: 28; Layout.rightMargin: 2; glyph: "window-close-symbolic"; tip: i18n("Remove from the clipboard history"); onClicked: page.history.remove(row.model.uuid) }
            }
        }
        PC3.Label { anchors.centerIn: parent; visible: rows.count === 0; text: i18n("Nothing copied yet"); color: Kirigami.Theme.disabledTextColor }
    }
    PC3.Button {
        Layout.alignment: Qt.AlignHCenter
        visible: rows.count > 0
        text: page.sure ? i18n("Click again to clear everything") : i18n("Clear clipboard")
        onClicked: if (page.sure) { page.history.clearHistory(); page.sure = false } else { page.sure = true; forget.restart() }
    }
    Timer { id: forget; interval: 4000; onTriggered: page.sure = false }
}
