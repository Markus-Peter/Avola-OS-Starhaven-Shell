// The desktop's texts in the person's language. They are written in English in the code;
// lang/<language>.json holds the others. Without a translation the English text stays.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var known: ["de", "it", "fr", "es", "pt_BR", "hi", "zh_CN", "ru"]
    readonly property string lang: {
        const wanted = ["AVOLA_LANG", "LC_ALL", "LANGUAGE", "LC_MESSAGES", "LANG"].map(n => Quickshell.env(n) ?? "").find(v => v !== "") ?? "";
        const code = wanted.split(":")[0].split(".")[0];
        return known.find(k => k === code) ?? known.find(k => k.split("_")[0] === code.split("_")[0]) ?? "en";
    }
    FileView {
        id: file
        path: root.lang === "en" ? "" : Quickshell.shellPath("lang/" + root.lang + ".json")
        blockLoading: true
        printErrors: false
    }
    readonly property var words: {
        try {
            return lang === "en" ? {} : JSON.parse(file.text());
        } catch (e) {
            return {};
        }
    }
    function fill(text, values) { return text.replace(/%([1-9])/g, (all, n) => values[n - 1] ?? all); }

    // t("Password for %1", name)
    function t(text, ...values) { return fill(words[text] || text, values); }

    // What a helper program said: a whole text, or one with names and numbers in it.
    // The one with the most words of its own comes first.
    readonly property var patterns: Object.keys(words).filter(k => k.includes("%1")).sort((a, b) => b.length - a.length).map(k => [k,
        new RegExp("^" + k.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/%[1-9]/g, "(.+?)") + "$")])
    function said(text) {
        if (!text || words[text])
            return words[text] || text || "";
        for (const [key, pattern] of patterns) {
            const found = text.match(pattern);
            if (found) {
                const order = key.match(/%[1-9]/g), values = [];
                order.forEach((gap, i) => values[gap[1] - 1] = words[found[i + 1]] || found[i + 1]);
                return fill(words[key], values);
            }
        }
        return text;
    }
}
