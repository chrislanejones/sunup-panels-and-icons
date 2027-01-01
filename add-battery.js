// Adds the battery ring to an Ember taskbar that was set up before the ring existed.
// The ring replaces KDE's battery icon, which moves behind the tray's arrow.
function emberHideTrayBattery(tray) {
    var where = [tray];
    tray.currentConfigGroup = [];
    var id = tray.readConfig("SystrayContainmentId", "");
    if (id) { var c = desktopById(Number(id)); if (c) where.push(c); }
    for (var h = 0; h < where.length; h++) {
        where[h].currentConfigGroup = ["General"];
        var l = where[h].readConfig("hiddenItems", []);
        if (typeof l === "string") l = l.length ? l.split(",") : [];
        if (l.indexOf("org.kde.plasma.battery") < 0) { l.push("org.kde.plasma.battery"); where[h].writeConfig("hiddenItems", l); }
    }
}
var all = panels();
for (var i = 0; i < all.length; i++) {
    var ws = all[i].widgets(), qs = null, has = false;
    for (var k = 0; k < ws.length; k++) {
        if (ws[k].type === "org.ember.quicksettings") qs = ws[k];
        if (ws[k].type === "org.ember.battery") has = true;
        if (ws[k].type === "org.kde.plasma.systemtray") emberHideTrayBattery(ws[k]);
    }
    if (qs && !has) { var b = all[i].addWidget("org.ember.battery"); b.index = qs.index + 1; }
}
