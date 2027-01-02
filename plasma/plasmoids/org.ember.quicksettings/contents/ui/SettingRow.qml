// One line in the settings card: a small icon, what it is, then the choice.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

RowLayout {
    id: line
    property string glyph
    property string label
    default property alias choice: holder.data
    Layout.fillWidth: true
    Layout.preferredHeight: 48
    Layout.leftMargin: 10
    Layout.rightMargin: 6
    spacing: 10
    Kirigami.Icon { Layout.preferredWidth: 20; Layout.preferredHeight: 20; source: line.glyph; isMask: true; color: Kirigami.Theme.textColor }
    PC3.Label { Layout.preferredWidth: 102; text: line.label; font.weight: Font.Bold; elide: Text.ElideRight }
    RowLayout { id: holder; Layout.fillWidth: true; spacing: 6 }
}
