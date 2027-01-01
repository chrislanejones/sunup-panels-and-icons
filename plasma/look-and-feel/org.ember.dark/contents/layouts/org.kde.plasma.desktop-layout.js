// Ember taskbar: start button left, apps centered, tray and clock right.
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
        var l = where[h].readConfig("hiddenItems", []);
        if (typeof l === "string") l = l.length ? l.split(",") : [];
        if (l.indexOf("org.kde.plasma.battery") < 0) { l.push("org.kde.plasma.battery"); where[h].writeConfig("hiddenItems", l); }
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
p.height = 48;
p.alignment = "center";
p.floating = false;
p.hiding = "none";
p.lengthMode = "fill";
p.addWidget("org.ember.launcher");
p.addWidget("org.kde.plasma.panelspacer");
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
var clock = p.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", 2);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "M/d/yy");
p.addWidget("org.ember.showdesktop");
// Only replace the taskbar on this screen. One on another monitor stays.
for (var n = 0; n < wasThere.length; n++) { if (wasThere[n].screen === p.screen) wasThere[n].remove(); }

var ds = desktopsForActivity(currentActivity());
for (var j = 0; j < ds.length; j++) { ds[j].wallpaperPlugin = 'org.kde.image'; }
