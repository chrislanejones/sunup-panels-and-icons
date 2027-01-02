// Ember taskbar: start button and apps centered, tray and clock right.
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
var pinned = [];
var wasThere = [];
var all = panels();
for (var i = 0; i < all.length; i++) {
    if (all[i].location !== "bottom") continue;
    var ws = all[i].widgets();
    for (var k = 0; k < ws.length; k++) {
        if (ws[k].type === "org.kde.plasma.icontasks" || ws[k].type === "org.kde.plasma.taskmanager") {
            ws[k].currentConfigGroup = ["General"];
            var l = ws[k].readConfig("launchers", []);
            if (typeof l === "string") l = l.length ? l.split(",") : [];
            if (l.length > pinned.length) pinned = l;
        }
    }
    wasThere.push(all[i]);
}
var p = new Panel();
p.location = "bottom";
p.height = 42;
p.alignment = "center";
p.floating = false;
p.hiding = "none";
p.lengthMode = "fill";
p.addWidget("org.ember.notice");
p.addWidget("org.kde.plasma.panelspacer");
var start = p.addWidget("org.ember.launcher");
start.currentConfigGroup = ["General"];
start.writeConfig("centered", true);
start.writeConfig("noticeAdded", true);
var tasks = p.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
if (pinned.length) tasks.writeConfig("launchers", pinned);
tasks.writeConfig("fill", false);
tasks.writeConfig("iconSpacing", 0);
p.addWidget("org.kde.plasma.panelspacer");
var tray = p.addWidget("org.kde.plasma.systemtray");
emberTray(tray);
p.addWidget("org.ember.quicksettings");
p.addWidget("org.ember.battery");
p.addWidget("org.ember.clock");
// Only replace the taskbar on this screen. One on another monitor stays.
for (var n = 0; n < wasThere.length; n++) { if (wasThere[n].screen === p.screen) wasThere[n].remove(); }
