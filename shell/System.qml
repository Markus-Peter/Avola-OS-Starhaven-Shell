// Runs the helpers behind the "System" page.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    component Job: Process {
        id: job
        property string input: ""
        property var done
        stdinEnabled: true
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: wrong }
        // Passwords go in through the input, never on the command line.
        onStarted: {
            write(input);
            input = "";
            stdinEnabled = false;
        }
        onExited: code => {
            job.done(code, said.text.trim(), wrong.text.trim());
            job.destroy();
        }
    }
    Component { id: jobs; Job {} }

    function run(command, input, done) {
        jobs.createObject(root, { command: command, input: input, done: done, running: true });
    }
    // Ask system.py; the answer is JSON.
    function ask(args, done, failed) {
        run(["/usr/bin/python3", "-B", Quickshell.shellPath("system.py")].concat(args), "", (code, text, error) => {
            if (code === 0)
                done(JSON.parse(text));
            else if (failed)
                failed(error.split("\n").pop());
        });
    }
    // Change something. done(worked, what to tell).
    function act(command, input, done) {
        run(command, input, (code, text, error) => {
            // pkexec: 126 is a closed password window, 127 a wrong password.
            const refused = code === 126 || code === 127 || /not authorized|authentication is required|access denied/i.test(error);
            done(code === 0, code === 0 ? "" : refused ? L.t("Not changed: no password was given.") : L.said(error.split("\n").pop()) || L.t("That did not work."));
        });
    }
    // Through our own helper: timedatectl gives up after 25 seconds, while you still type.
    function admin(args, input, done) {
        act(["pkexec", "/usr/libexec/avola-admin"].concat(args), input, done);
    }

    function setZone(zone, done) {
        admin(["zone", zone], "", (ok, why) => {
            if (ok)
                Date.timeZoneUpdated();
            done(ok, why);
        });
    }
    function newUser(login, name, admins, password, done) {
        admin(["add", login, name, admins ? "admin" : "normal"], password + "\n", done);
    }
}
