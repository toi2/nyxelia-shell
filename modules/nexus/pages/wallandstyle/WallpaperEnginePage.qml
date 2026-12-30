pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Models
import qs.services
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("Wallpaper Engine")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall / 2

            SliderRow {
                first: true
                icon: "volume_up"
                label: qsTr("Volume")
                valueLabel: Math.round(WallpaperExtras.weVolume * 100) + "%"
                value: WallpaperExtras.weVolume
                onMoved: v => WallpaperExtras.weVolume = v
            }

            ToggleRow {
                last: true
                text: qsTr("Mute")
                checked: WallpaperExtras.weSilent
                onToggled: WallpaperExtras.weSilent = checked
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Config.nexus.wallpapersPerRow
            rowSpacing: Tokens.spacing.medium
            columnSpacing: Tokens.spacing.large

            Repeater {
                model: {
                    let walls = [...(WallpaperExtras.grouped[WallpaperExtras.weCategory] ?? [])];
                    
                    walls.sort((a, b) => a.name.localeCompare(b.name));
                    while (walls.length < Config.nexus.wallpapersPerRow)
                        walls.push(null);
                    return walls;
                }

                WallItem {
                    required property FileSystemEntry modelData

                    opacity: modelData ? 1 : 0
                    enabled: modelData

                    source: modelData ? WallpaperExtras.imageFor(modelData.path) : ""
                    text: modelData ? WallpaperExtras.nameFor(modelData) : ""
                    onClicked: {
                        WallpaperExtras.setWallpaper(modelData.path);
                    }
                }
            }
        }
    }
}
