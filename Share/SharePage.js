// Läuft in Safari, bevor die Teilen-Ansicht erscheint, und reicht weiter, was die Seite über sich selbst sagt:
// Titel, markierter Text, Kurzbeschreibung und maschinenlesbare Veranstaltungsdaten (schema.org).
// Es wird nichts verändert, gespeichert oder verschickt.
var RestzeitPage = function () {};

RestzeitPage.prototype = {
    run: function (arguments) {
        function meta(names) {
            for (var i = 0; i < names.length; i++) {
                var tag = document.querySelector('meta[property="' + names[i] + '"], meta[name="' + names[i] + '"]');
                if (tag && tag.content) { return String(tag.content).slice(0, 2000); }
            }
            return "";
        }
        var data = [];
        var blocks = document.querySelectorAll('script[type="application/ld+json"]');
        for (var i = 0; i < blocks.length && i < 20; i++) {
            data.push(String(blocks[i].textContent).slice(0, 60000));
        }
        arguments.completionFunction({
            "title": meta(["og:title"]) || document.title || "",
            "url": document.URL || "",
            "selection": window.getSelection ? String(window.getSelection()).slice(0, 12000) : "",
            "description": meta(["og:description", "description"]),
            "data": data
        });
    }
};

var ExtensionPreprocessingJS = new RestzeitPage();
