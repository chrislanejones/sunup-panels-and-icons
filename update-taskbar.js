// Brings an Ember taskbar from an older version up to date: battery ring, matching
// icon sizes and spacing, the Ember clock, and the start button beside the apps.
// The show desktop button goes away.
// The bar keeps the arrow, Quick Settings, the battery ring and the clock. Every other
// icon goes behind the arrow. This happens once. If you bring one back, it stays.
var running = [];   // install.sh fills in the apps that have a tray icon right now
var tucked = ["volume", "networkmanagement", "bluetooth", "battery", "brightness", "notifications", "clipboard", "devicenotifier",
    "keyboardlayout", "keyboardindicator", "mediacontroller", "printmanager", "manage-inputmethod", "cameraindicator", "vault", "weather",
    "trash", "diskquota", "addons.katesessions", "nightcolorcontrol", "webbrowser"].map(function (x) { return "org.kde.plasma." + x; })
    .concat(["org.kde.kscreen", "org.kde.kdeconnect", "org.kde.merkuro.contact", "cachy-update", "arch-update", "tray-icon tray app"], running);
// Not needed on this taskbar: Trash is in every file window, and disk quota and
// KDE's weather report are extras (the weather is in the bell's sidebar). The
// system controls stay in the tray, where people expect to find them.
var gone = ["org.kde.plasma.trash", "org.kde.plasma.diskquota", "org.kde.plasma.weather"];
// An earlier version took these out too; they go back.
var back = ["org.kde.plasma.bluetooth", "org.kde.kscreen", "org.kde.plasma.brightness"];
function emberTray(tray) {
    var where = [tray];
    tray.currentConfigGroup = [];
    var id = tray.readConfig("SystrayContainmentId", "");
    if (id) { var c = desktopById(Number(id)); if (c) where.push(c); }
    function list(h, key) { var l = where[h].readConfig(key, []); return typeof l === "string" ? (l.length ? l.split(",") : []) : l.map(String); }
    for (var h = 0; h < where.length; h++) {
        where[h].currentConfigGroup = ["General"];
        // KDE measures the icon size from the tray itself, so the arrow alone would be tiny
        where[h].writeConfig("scaleIconsToFit", false);
        where[h].writeConfig("iconSpacing", 0);
        if (String(where[h].readConfig("emberTucked", false)) !== "true") {
            var l = list(h, "hiddenItems");
            tucked.concat(list(h, "knownItems"), list(h, "extraItems"), list(h, "shownItems")).forEach(function (x) { if (l.indexOf(x) < 0) l.push(x); });
            where[h].writeConfig("hiddenItems", l);
            where[h].writeConfig("shownItems", []);
            where[h].writeConfig("emberTucked", true);
        }
        var trimmed = String(where[h].readConfig("emberTrimmed", ""));
        if (trimmed !== "3") {
            var extra = list(h, "extraItems").filter(function (x) { return gone.indexOf(x) < 0; });
            if (trimmed !== "") back.forEach(function (x) { if (extra.indexOf(x) < 0) extra.push(x); });
            where[h].writeConfig("extraItems", extra);
            var known = list(h, "knownItems");
            gone.forEach(function (x) { if (known.indexOf(x) < 0) known.push(x); });
            where[h].writeConfig("knownItems", known);
            where[h].writeConfig("emberTrimmed", "3");
        }
        where[h].reloadConfig();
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
    // The notification slot, at the far left. Also once.
    if (String(start.readConfig("noticeAdded", false)) !== "true") {
        if (!by["org.ember.notice"]) order.unshift(String(all[i].addWidget("org.ember.notice").id));
        start.writeConfig("noticeAdded", true);
    }
    all[i].currentConfigGroup = ["Ember"];
    all[i].writeConfig("order", order.join(";"));
}
