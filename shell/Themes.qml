// The list of themes, loading and removing them. The work is done by themes.py.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property var list: []
    property string busy: ""        // the theme that is being loaded
    property string trouble: ""

    function call(args, done) {
        System.run(["/usr/bin/python3", "-B", Quickshell.shellPath("themes.py")].concat(args), "", (code, text, error) => {
            if (code === 0) {
                const answer = JSON.parse(text);
                list = answer.themes;
                trouble = answer.trouble;
            } else {
                trouble = error.split("\n").pop();
            }
            if (done)
                done(code === 0);
        });
    }
    function refresh(online) { call(online ? ["list", "refresh"] : ["list"]); }
    function install(id) {
        if (busy !== "")
            return;
        busy = id;
        // The one in use is read again when it changes on the disk.
        const again = Settings.theme === id;
        call(["install", id], worked => {
            busy = "";
            if (worked && again)
                Theme.find();
        });
    }
    function remove(id) {
        const shipped = list.find(t => t.id === id)?.shipped;
        if (Settings.theme === id && !shipped)
            Theme.use("supernova");
        call(["remove", id], () => { if (Settings.theme === id) Theme.find(); });
    }
}
