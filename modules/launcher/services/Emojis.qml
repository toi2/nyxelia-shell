pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.utils

QtObject {
    id: root

    property var items: []
    property var frequencies: ({})
    property bool _loaded: false

    property Process reader: Process {
        running: false
        command: ["caelestia", "emoji", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const result = [];
                const lines = text.trim().split("\n");

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line)
                        continue;

                    const spaceIdx = line.indexOf(" ");
                    if (spaceIdx < 0)
                        continue;

                    // Single flag letters have no glyph of their own
                    const name = line.substring(spaceIdx + 1).trim();
                    if (name.startsWith("regional indicator "))
                        continue;

                    result.push({
                        char: line.substring(0, spaceIdx),
                        name: name
                    });
                }

                // The list starts with symbols and arrows, put them between the emojis and the Nerd Font icons
                const firstEmoji = result.findIndex(item => item.char === "😀");
                const firstIcon = result.findIndex(item => item.name.startsWith("nf-"));
                if (firstEmoji > 0 && firstIcon > firstEmoji)
                    result.splice(firstIcon - firstEmoji, 0, ...result.splice(0, firstEmoji));
                result.forEach((item, i) => item.index = i);

                root.items = result;
                root._loaded = true;
            }
        }
    }

    property FileView freqStore: FileView {
        path: `${Paths.state}/emoji-frequencies.json`
        printErrors: false
        onLoaded: {
            try {
                root.frequencies = JSON.parse(text()) || {};
            } catch (e) {
                root.frequencies = {};
            }
        }
    }

    function reload(): void {
        if (_loaded)
            return;
        reader.running = true;
    }

    function recordUsage(char: string): void {
        frequencies = Object.assign({}, frequencies, {
            [char]: (frequencies[char] || 0) + 1
        });
        freqStore.setText(JSON.stringify(frequencies));
    }

    function getSortedItems(): var {
        if (!items.length)
            return [];
        const favEmojis = GlobalConfig.launcher.favouriteEmojis || [];
        const favSet = new Set(favEmojis);
        return [...items].sort((a, b) => {
            const aIsFav = favSet.has(a.char);
            const bIsFav = favSet.has(b.char);
            if (aIsFav !== bIsFav)
                return aIsFav ? -1 : 1;
            const freqA = frequencies[a.char] || 0;
            const freqB = frequencies[b.char] || 0;
            if (freqA !== freqB)
                return freqB - freqA;
            // The engine's sort isn't stable
            return a.index - b.index;
        });
    }
}