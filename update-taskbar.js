// Brings an Ember taskbar from an older version up to date: battery ring, matching
// icon sizes and spacing, the Ember clock, and the start button beside the apps.
// The show desktop button goes away.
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
// Scripts cannot move widgets in Plasma 6, so the wanted order is written down here
// and order-taskbar.js saves it once Plasma has finished adding and removing.
function csv(x) { return typeof x === "string" ? x.split(/[;,]/) : x.map(String); }
var all = panels();
for (var i = 0; i < all.length; i++) {
    var ws = all[i].widgets(), by = {};
    for (var k = 0; k < ws.length; k++) by[ws[k].type] = ws[k];
    var start = by["org.ember.launcher"], apps = by["org.kde.plasma.icontasks"], qs = by["org.ember.quicksettings"];
    if (!start) continue;
    all[i].currentConfigGroup = ["General"];
    var order = csv(all[i].readConfig("AppletOrder", "")).filter(function (x) { return x !== ""; });
    for (k = 0; k < ws.length; k++) if (order.indexOf(String(ws[k].id)) < 0) order.push(String(ws[k].id));
    function swap(old, fresh) { order[order.indexOf(String(old.id))] = String(fresh.id); }

    if (by["org.kde.plasma.systemtray"]) emberTray(by["org.kde.plasma.systemtray"]);
    if (apps) {
        apps.currentConfigGroup = ["General"];
        // Closer together, unless you chose a spacing yourself.
        if (String(apps.readConfig("iconSpacing", 1)) === "1") { apps.writeConfig("iconSpacing", 0); apps.reloadConfig(); }
    }
    if (qs && !by["org.ember.battery"]) {
        var b = all[i].addWidget("org.ember.battery");
        order.splice(order.indexOf(String(qs.id)) + 1, 0, String(b.id));
    }
    // Each of these happens once. If you put the old one back, it stays.
    start.currentConfigGroup = ["General"];
    if (String(start.readConfig("centered", false)) !== "true") {
        var clock = by["org.kde.plasma.digitalclock"];
        if (clock) { swap(clock, all[i].addWidget("org.ember.clock")); clock.remove(); }
        ["org.kde.plasma.showdesktop", "org.ember.showdesktop"].forEach(function (x) {
            if (by[x]) { order.splice(order.indexOf(String(by[x].id)), 1); by[x].remove(); }
        });
        if (apps) {
            order.splice(order.indexOf(String(start.id)), 1);
            order.splice(order.indexOf(String(apps.id)), 0, String(start.id));
        }
        start.writeConfig("centered", true);
    }
    all[i].currentConfigGroup = ["Ember"];
    all[i].writeConfig("order", order.join(";"));
}
