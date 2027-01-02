// Turns off KDE's corner popups while the slot is on the taskbar, except urgent
// ones such as a battery about to run out. History and sounds stay as they were.
// Removing the widget, or choosing pop-ups, puts them back.
import QtQuick
import org.kde.notificationmanager as NM
import plasma.applet.org.kde.plasma.notifications as Stock

Item {
    id: quiet
    property bool active: true
    Component.onDestruction: active = false
    Binding {
        when: quiet.active
        target: Stock.Globals.popupNotificationsModel
        property: "urgencies"
        value: NM.Notifications.CriticalUrgency
    }
}
