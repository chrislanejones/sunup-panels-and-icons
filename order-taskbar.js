// Second half of update-taskbar.js: saves the order of the widgets. It shows up when
// the desktop restarts at the end of install.sh.
var all = panels();
for (var i = 0; i < all.length; i++) {
    all[i].currentConfigGroup = ["Ember"];
    var order = all[i].readConfig("order", "");
    if (typeof order !== "string") order = order.join(";");
    if (!order) continue;
    all[i].writeConfig("order", "");
    all[i].currentConfigGroup = ["General"];
    all[i].writeConfig("AppletOrder", order);
}
