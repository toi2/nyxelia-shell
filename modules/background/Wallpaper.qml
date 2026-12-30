pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.widgets
import qs.services

// The native wallpaper plus Nyxelia's shape reveal, recolouring and Wallpaper Engine detection.
Item {
    id: root

    property string source: Wallpapers.current
    property bool playing: true

    // Folder of the active Wallpaper Engine project, empty for normal wallpapers
    readonly property string weDir: {
        const dir = source.slice(0, source.lastIndexOf("/"));
        return dir && CUtils.fileExists(`${dir}/project.json`) ? dir : "";
    }
    readonly property bool weActive: weDir !== ""

    readonly property bool dynamicScheme: Colours.scheme.startsWith("dynamic")
    readonly property bool monochrome: dynamicScheme && Colours.flavour === "monochrome"
    readonly property bool recolour: Config.background.wallpaperRecolor && (!dynamicScheme || monochrome)
    readonly property bool shouldPlay: playing && !WallpaperPauser.paused

    Loader {
        id: content

        anchors.fill: parent
        opacity: root.weActive ? 0 : 1
        sourceComponent: Config.background.wallpaperTransition === WallpaperTransition.Shapes ? shapeWallpaper : shaderWallpaper

        layer.enabled: root.recolour
        layer.effect: MultiEffect {
            saturation: root.monochrome ? -1 : 0
            colorization: root.monochrome ? 0 : Config.background.wallpaperRecolorStrength
            colorizationColor: Colours.palette.primary
            contrast: Colours.flavour === "hard" ? 0.45 : 0

            Behavior on saturation {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
            Behavior on colorization {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
            Behavior on contrast {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
            Behavior on colorizationColor {
                CAnim {}
            }
        }
    }

    Component {
        id: shapeWallpaper

        ShapeWallpaper {
            source: root.source
            playing: root.shouldPlay
        }
    }

    Component {
        id: shaderWallpaper

        WallpaperImpl {
            source: root.source
            playing: root.shouldPlay
        }
    }
}
