pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import Caelestia.Multimedia
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("Select wallpaper")
    isSubPage: true

    readonly property list<color> sortColors: ["#e53935", "#1e88e5", "#43a047", "#fdd835", "#8e24aa", "#fb8c00"]
    property color sortColor: "transparent"
    readonly property bool sortByColour: sortColor.a > 0
    property var dominantColours: ({})

    function colourDistance(path: string): real {
        const colour = dominantColours[path];
        if (!colour)
            return Infinity;
        return Math.hypot(colour.r - sortColor.r, colour.g - sortColor.g, colour.b - sortColor.b);
    }

    function matchesFilter(name: string): bool {
        const isGif = name.toLowerCase().endsWith(".gif");
        switch (nState?.wallpaperFilterType ?? "all") {
        case "video":
            return Images.isVideo(name);
        case "gif":
            return isGif;
        case "image":
            return Images.isValidImageByName(name) && !isGif;
        default:
            return true;
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.small

        // Analyse outside of the grid, so sorting the grid doesn't restart the analysis
        Instantiator {
            id: analysers

            property var results: ({})

            active: root.sortByColour
            model: root.sortByColour ? Wallpapers.model.entries.filter(w => w.parentDir === LibConfig.wallpapersDir).map(w => w.path) : []

            delegate: VisualAnalyser {
                required property string modelData

                source: modelData
                onDominantColourChanged: {
                    analysers.results[modelData] = dominantColour;
                    resortTimer.start();
                }
            }
        }

        Timer {
            id: resortTimer

            interval: 200
            onTriggered: root.dominantColours = Object.assign({}, analysers.results)
        }

        SectionHeader {
            first: true
            text: qsTr("General")
        }

        ButtonRow {
            Layout.bottomMargin: Tokens.spacing.medium
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "photo_library"
                text: Tr.tr("Browse")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: browseDialog.open()

                FileDialog {
                    id: browseDialog

                    title: Tr.tr("Select a wallpaper")
                    filters: FileSystemModel.Images | FileSystemModel.Videos
                    onAccepted: path => {
                        Wallpapers.setWallpaper(path);
                    }
                }
            }

            IconTextButton {
                icon: "image_search"
                text: qsTr("Wallhaven")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                type: IconTextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                onClicked: root.nState.openSubPage(4)
            }

            IconTextButton {
                icon: "view_in_ar"
                text: qsTr("Wallpaper Engine")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                type: IconTextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                onClicked: root.nState.openSubPage(5)
            }

            IconTextButton {
                icon: "shuffle"
                text: Tr.tr("Random")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                type: IconTextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                onClicked: {
                    Wallpapers.setRandom();
                    root.nState.closeSubPage();
                }
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.medium
            text: qsTr("Featured wallpapers")
            font: Tokens.font.title.small
        }

        GridLayout {
            property list<var> featuredList: [
                {
                    path: "assets/wallpaper.webp",
                    name: "Nyx",
                    author: "Nyxelia"
                },
                {
                    path: "assets/wallpapers/Gravitation.png",
                    name: "Gravitation",
                    author: "PixelKhaos"
                },
                {
                    path: "assets/wallpapers/CelestialTech.png",
                    name: "CelestialTech",
                    author: "DiM"
                },
                {
                    path: "assets/wallpapers/Material-Nebula.png",
                    name: "Material-Nebula",
                    author: "DiM"
                },
                {
                    path: "assets/wallpapers/Material-Wave.png",
                    name: "Material-Wave",
                    author: "Marv"
                },
                {
                    path: "assets/wallpapers/Minimal-Paper.png",
                    name: "Minimal-Paper",
                    author: "Forger"
                },
                {
                    path: "assets/wallpapers/silly-lestia.png",
                    name: "silly-lestia",
                    author: "DiM"
                }
            ]

            Layout.fillWidth: true

            columns: Config.nexus.wallpapersPerRow
            rowSpacing: Tokens.spacing.medium
            columnSpacing: Tokens.spacing.large

            Repeater {
                model: parent.featuredList

                WallItem {
                    required property var modelData

                    imgHeight: Math.round(width * 0.3)
                    radius: Tokens.rounding.extraLarge
                    source: Quickshell.shellPath(modelData.path)
                    text: modelData.name
                    fillLabel: false
                    onClicked: {
                        Wallpapers.setWallpaper(Quickshell.shellPath(modelData.path));
                    }
                }
            }
        }

        // Color sorting and type filtering
        RowLayout {
            Layout.topMargin: Tokens.spacing.medium
            Layout.fillWidth: true
            z: typeFilterBtn.expanded ? 1 : 0

            Item {
                Layout.fillWidth: true
            }

            Row {
                spacing: Tokens.spacing.medium

                Repeater {
                    model: root.sortColors

                    StyledRect {
                        id: colourButton

                        required property color modelData
                        readonly property bool selected: Qt.colorEqual(root.sortColor, modelData)

                        implicitWidth: 36
                        implicitHeight: 36
                        radius: Tokens.rounding.full
                        color: modelData
                        border.width: selected ? 3 : 0
                        border.color: Colours.palette.onSurface

                        StateLayer {
                            onClicked: root.sortColor = colourButton.selected ? "transparent" : colourButton.modelData
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            SplitButton {
                id: typeFilterBtn

                type: SplitButton.Tonal
                fallbackIcon: "collections"
                fallbackText: qsTr("All")
                minLeftWidth: 100

                menuItems: [
                    MenuItem {
                        property string filterValue: "all"
                        text: qsTr("All")
                        icon: "collections"
                        onClicked: {
                            if (root.nState) root.nState.wallpaperFilterType = "all"
                        }
                    },
                    MenuItem {
                        property string filterValue: "image"
                        text: qsTr("Images")
                        icon: "image"
                        onClicked: {
                            if (root.nState) root.nState.wallpaperFilterType = "image"
                        }
                    },
                    MenuItem {
                        property string filterValue: "gif"
                        text: qsTr("GIFs")
                        icon: "gif"
                        onClicked: {
                            if (root.nState) root.nState.wallpaperFilterType = "gif"
                        }
                    },
                    MenuItem {
                        property string filterValue: "video"
                        text: qsTr("Videos")
                        icon: "movie"
                        onClicked: {
                            if (root.nState) root.nState.wallpaperFilterType = "video"
                        }
                    }
                ]

                active: {
                    const f = root.nState ? root.nState.wallpaperFilterType : "all";
                    return menuItems.find(m => m.filterValue === f) ?? menuItems[0];
                }
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.large
            text: Tr.tr("Local wallpapers")
            font: Tokens.font.title.small
        }

        GridLayout {
            Layout.fillWidth: true
            visible: localWalls.count > 0

            columns: Config.nexus.wallpapersPerRow
            rowSpacing: Tokens.spacing.medium
            columnSpacing: Tokens.spacing.large

            Repeater {
                id: localWalls

                model: {
                    const walls = Wallpapers.model.entries;
                    const baseDir = LibConfig.wallpapersDir;
                    const categories = {};
                    const list = [];

                    for (const w of walls) {
                        if (!root.matchesFilter(w.name))
                            continue;

                        if (w.parentDir !== baseDir) {
                            const category = Wallpapers.categoryFor(w);
                            if (category && (!(category in categories) || categories[category].name.localeCompare(w.name) > 0))
                                categories[category] = w;
                        } else {
                            list.push(w);
                        }
                    }

                    for (const cat in categories) {
                        list.push(categories[cat]);
                    }

                    list.sort((a, b) => (root.sortByColour && root.colourDistance(a.path) - root.colourDistance(b.path)) || a.name.localeCompare(b.name));

                    while (list.length < Config.nexus.wallpapersPerRow)
                        list.push(null);
                    return list;
                }

                WallItem {
                    id: wallItem

                    required property FileSystemEntry modelData

                    // Empty placeholders for sizing
                    opacity: modelData ? 1 : 0
                    enabled: modelData

                    source: modelData ? modelData.path : ""
                    text: {
                        if (!modelData)
                            return "";

                        if (modelData.parentDir !== LibConfig.wallpapersDir) {
                            const category = Wallpapers.categoryFor(modelData);
                            return category.slice(0, 1).toUpperCase() + category.slice(1);
                        }
                        return modelData.name;
                    }
                    onClicked: {
                        if (modelData.parentDir !== LibConfig.wallpapersDir) {
                            root.nState.selectedWallpaperCategory = Wallpapers.categoryFor(modelData);
                            root.nState.openSubPage(2); // Category page
                        } else {
                            Wallpapers.setWallpaper(modelData.path);
                        }
                    }
                }
            }
        }

        Loader {
            Layout.fillWidth: true

            asynchronous: true
            active: localWalls.count === 0
            visible: active

            sourceComponent: StyledRect {
                color: Colours.tPalette.surfaceContainer
                radius: Tokens.rounding.extraLarge
                implicitHeight: noWallsLayout.implicitHeight + Tokens.padding.extraExtraLarge * 2

                ColumnLayout {
                    id: noWallsLayout

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.outline
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("No local wallpapers found")
                        color: Colours.palette.outline
                        font: Tokens.font.title.small
                    }
                }
            }
        }
    }
}
