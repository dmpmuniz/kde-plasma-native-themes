var panel = new Panel;
panel.location = "bottom";
panel.height = 34;
panel.floating = false;

var kicker = panel.addWidget("org.kde.plasma.kicker");
kicker.currentConfigGroup = ["Shortcuts"];
kicker.writeConfig("global", "Alt+F1");

panel.addWidget("org.kde.plasma.taskmanager");
panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = "org.kde.image";
}
