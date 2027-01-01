import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kwindowsystem
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// KDE's own button stops growing at 32 pixels. This one keeps the same size as
// the tray icons and the Quick Settings button at every taskbar height.
PlasmoidItem {
    id: root
    Plasmoid.icon: "user-desktop-symbolic"
    Plasmoid.onActivated: toggle()
    function toggle() { KWindowSystem.showingDesktop = !KWindowSystem.showingDesktop }
    toolTipMainText: KWindowSystem.showingDesktop ? i18n("Bring windows back") : i18n("Show desktop")
    toolTipSubText: ""
    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        Layout.minimumWidth: upright ? -1 : height
        Layout.maximumWidth: upright ? Infinity : height
        Layout.minimumHeight: upright ? width : -1
        Layout.maximumHeight: upright ? width : Infinity
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        Accessible.onPressAction: root.toggle()
        Keys.onPressed: event => { if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].includes(event.key)) { root.toggle(); event.accepted = true } }
        onClicked: root.toggle()
        PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: root.toolTipMainText }
        Kirigami.Icon { anchors.fill: parent; source: Plasmoid.icon; active: parent.containsMouse }
    }
}
