pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.Models
import Caelestia.Scheme
import qs.utils

// Nyxelia additions on top of the native Wallpapers singleton: launcher categories and Wallpaper Engine support.
Singleton {
    id: root

    readonly property string weCategory: "Wallpaper Engine"
    readonly property string weDir: `${Quickshell.env("HOME")}/.local/share/Steam/steamapps/workshop/content/431960`

    readonly property list<var> list: [...Wallpapers.model.entries, ...weModel.entries]
    readonly property list<string> categories: ["Main", ...Object.keys(grouped).filter(c => c !== "Main").sort()]
    readonly property var grouped: {
        const groups = {
            Main: []
        };
        for (const w of list) {
            const category = categoryFor(w);
            if (!groups[category])
                groups[category] = [];
            groups[category].push(w);
        }
        return groups;
    }

    property bool firstStart

    property alias weVolume: weAdapter.volume
    property alias weSilent: weAdapter.silent

    function isWallpaperEngine(path: string): bool {
        return path.startsWith(`${weDir}/`);
    }

    function categoryFor(w: FileSystemEntry): string {
        return isWallpaperEngine(w.path) ? weCategory : (Wallpapers.categoryFor(w) || "Main");
    }

    function readProject(path: string): var {
        try {
            return JSON.parse(CUtils.readFile(path));
        } catch (e) {
            console.warn("Failed to parse Wallpaper Engine project:", path, e);
            return {};
        }
    }

    // The image that stands for a wallpaper: itself, or the preview of a Wallpaper Engine project
    function imageFor(path: string): string {
        if (!path.endsWith("/project.json"))
            return path;

        const preview = readProject(path).preview;
        return preview ? `${path.slice(0, path.lastIndexOf("/"))}/${preview}` : "";
    }

    function nameFor(w: FileSystemEntry): string {
        if (w.name !== "project.json")
            return w.name;
        return readProject(w.path).title || w.parentDir.split("/").pop();
    }

    function isCurrent(w: FileSystemEntry): bool {
        const current = Wallpapers.currentCommitted;
        return w.path === current || (w.name === "project.json" && current.startsWith(`${w.parentDir}/`));
    }

    function setWallpaper(path: string, commit = true): void {
        const image = imageFor(path);
        if (image)
            Wallpapers.setWallpaper(image, commit);
    }

    onWeVolumeChanged: saveTimer.restart()
    onWeSilentChanged: saveTimer.restart()

    Component.onCompleted: {
        CUtils.mkdirp(`${Paths.state}/wallpaper`);

        // First start: greet with Nyx rather than the library's default
        if (!CUtils.fileExists(`${Paths.state}/wallpaper/path.txt`)) {
            firstStart = !CUtils.fileExists(`${Paths.state}/scheme.json`);
            Wallpapers.setWallpaper(Quickshell.shellPath("assets/wallpaper.webp"));
        }
    }

    // ...and take the colours from it
    Connections {
        function onAnalysisDone(): void {
            if (Wallpapers.current !== Quickshell.shellPath("assets/wallpaper.webp"))
                return;
            root.firstStart = false;
            Colours.setScheme("dynamic", "tonalspot");
        }

        target: Wallpapers
        enabled: root.firstStart
    }

    Timer {
        id: saveTimer

        interval: 300
        onTriggered: weStore.writeAdapter()
    }

    FileView {
        id: weStore

        path: `${Paths.state}/wallpaper/wallpaper-engine.json`
        printErrors: false

        JsonAdapter {
            id: weAdapter

            property real volume: 0.15
            property bool silent: false
        }
    }

    FileSystemModel {
        id: weModel

        recursive: true
        path: root.weDir
        filter: FileSystemModel.Files
        nameFilters: ["project.json"]
    }
}
