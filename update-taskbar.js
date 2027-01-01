// Brings an Ember taskbar from an older version up to date: battery ring, matching
// icon sizes and spacing, and the Ember show desktop button.
// The ring replaces KDE's battery icon, which moves behind the tray's arrow.
// Tray icons grow with the taskbar, so they match the buttons beside them.
function emberTray(tray) {
    var where = [tray];
    tray.currentConfigGroup = [];
    var id = tray.readConfig("SystrayContainmentId", "");
    if (id) { var c = desktopById(Number(id)); if (c) where.push(c); }
    for (var h = 0; h < where.length; h++) {
        where[h].currentConfigGroup = ["General"];
        where[h].writeConfig("scaleIconsToFit", true);
        where[h].writeConfig("iconSpacing", 0);
        where[h].reloadConfig();
        var l = where[h].readConfig("hiddenItems", []);
        if (typeof l === "string") l = l.length ? l.split(",") : [];
        if (l.indexOf("org.kde.plasma.battery") < 0) { l.push("org.kde.plasma.battery"); where[h].writeConfig("hiddenItems", l); }
    }
}
var all = panels();
for (var i = 0; i < all.length; i++) {
    var ws = all[i].widgets(), qs = null, has = false, peek = null;
    if (!ws.some(function (w) { return w.type === "org.ember.launcher"; })) continue;
    for (var k = 0; k < ws.length; k++) {
        if (ws[k].type === "org.ember.quicksettings") qs = ws[k];
        if (ws[k].type === "org.ember.battery") has = true;
        if (ws[k].type === "org.kde.plasma.systemtray") emberTray(ws[k]);
        if (ws[k].type === "org.kde.plasma.icontasks") {
            ws[k].currentConfigGroup = ["General"];
            // Closer together, unless you chose a spacing yourself.
            if (String(ws[k].readConfig("iconSpacing", 1)) === "1") { ws[k].writeConfig("iconSpacing", 0); ws[k].reloadConfig(); }
        }
        if (ws[k].type === "org.kde.plasma.showdesktop") peek = ws[k];
    }
    if (qs && !has) { var b = all[i].addWidget("org.ember.battery"); b.index = qs.index + 1; }
    if (peek) { var at = peek.index; peek.remove(); all[i].addWidget("org.ember.showdesktop").index = at; }
}
