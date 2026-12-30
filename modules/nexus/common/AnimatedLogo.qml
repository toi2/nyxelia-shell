pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Caelestia.Scheme
import qs.components

Item {
    id: root

    property real blurAmount: skipIntroAnimation ? 0.0 : 1.0
    property bool skipIntroAnimation: false

    property real star1Opacity: skipIntroAnimation ? 1.0 : 0.0
    property real star2Opacity: skipIntroAnimation ? 1.0 : 0.0
    property real star3Opacity: skipIntroAnimation ? 1.0 : 0.0

    property real star1Scale: skipIntroAnimation ? 1.0 : 0.0
    property real star2Scale: skipIntroAnimation ? 1.0 : 0.0
    property real star3Scale: skipIntroAnimation ? 1.0 : 0.0

    readonly property alias topShape: topShape
    readonly property alias bottomShape: bottomShape
    readonly property alias star1: star1
    readonly property alias star2: star2
    readonly property alias star3: star3

    signal animationCompleted

    implicitWidth: 128
    implicitHeight: 104

    Item {
        id: logo

        readonly property real designWidth: 128
        readonly property real designHeight: 104

        property color topColour: Colours.palette.primary
        property color bottomColour: Qt.alpha(topColour, 0.65)
        property color starColour: Colours.palette.tertiary

        implicitWidth: designWidth
        implicitHeight: designHeight

        transformOrigin: Item.Center
        scale: root.skipIntroAnimation ? 1.0 : 0.0
        opacity: root.skipIntroAnimation ? 1.0 : 0.0
        rotation: 0.0

        layer.enabled: root.blurAmount > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: root.blurAmount
            blurMax: 60
        }

        Component.onCompleted: {
            root.star1.opacity = Qt.binding(() => root.star1Opacity);
            root.star1.scale = Qt.binding(() => root.star1Scale);
            root.star2.opacity = Qt.binding(() => root.star2Opacity);
            root.star2.scale = Qt.binding(() => root.star2Scale);
            root.star3.opacity = Qt.binding(() => root.star3Opacity);
            root.star3.scale = Qt.binding(() => root.star3Scale);
        }

        Behavior on topColour {
            CAnim {}
        }

        Behavior on bottomColour {
            CAnim {}
        }

        Behavior on starColour {
            CAnim {}
        }

        Shape {
            id: topShape

            anchors.centerIn: parent
            width: logo.designWidth
            height: logo.designHeight
            scale: Math.min(logo.width / width, logo.height / height)
            transformOrigin: Item.Center
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: logo.topColour
                strokeColor: "transparent"

                PathSvg {
                    path: "M14.70 60.14A48 48 0 0 1 52.39 4.97A39 39 0 0 0 41.65 50.52C41.11 50.54 39.50 50.57 38.42 50.65C37.34 50.74 36.26 50.87 35.19 51.04C34.11 51.21 33.04 51.42 31.99 51.67C30.93 51.93 29.88 52.23 28.85 52.56C27.82 52.90 26.80 53.27 25.80 53.68C24.80 54.10 23.82 54.55 22.85 55.03C21.89 55.51 20.95 56.02 20.02 56.57C19.10 57.11 18.19 57.68 17.30 58.28C16.42 58.87 15.13 59.83 14.70 60.14ZM21.51 77.78C22.34 77.48 24.92 76.46 26.49 75.99C28.05 75.53 29.52 75.21 30.90 75.00C32.29 74.78 33.54 74.71 34.77 74.71C36.00 74.71 37.11 74.82 38.27 74.98C39.43 75.15 40.54 75.39 41.74 75.70C42.94 76.01 44.15 76.40 45.47 76.86C46.79 77.32 48.17 77.87 49.65 78.48C51.13 79.08 52.69 79.78 54.34 80.50C55.98 81.21 57.72 82.01 59.53 82.78C61.35 83.55 63.25 84.37 65.24 85.11C67.23 85.84 69.30 86.60 71.46 87.21C73.61 87.82 75.87 88.40 78.17 88.78C80.47 89.15 82.88 89.43 85.29 89.47C87.69 89.51 91.36 89.08 92.58 89.00A48 48 0 0 1 21.51 77.78Z"
                }
            }
        }

        Shape {
            id: bottomShape

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: logo.bottomColour
                strokeColor: "transparent"

                PathSvg {
                    path: "M0.00 83.00C1.10 81.60 4.26 77.22 6.57 74.60C8.88 71.97 11.30 69.48 13.84 67.26C16.38 65.04 19.02 62.94 21.83 61.27C24.64 59.59 27.64 58.14 30.72 57.19C33.80 56.23 37.10 55.68 40.30 55.54C43.50 55.39 46.80 55.76 49.92 56.31C53.04 56.87 56.11 57.86 59.02 58.84C61.93 59.83 64.72 61.09 67.39 62.21C70.06 63.32 72.59 64.54 75.02 65.54C77.44 66.54 79.71 67.49 81.92 68.20C84.14 68.91 86.17 69.48 88.30 69.81C90.43 70.14 92.46 70.32 94.72 70.19C96.97 70.06 99.31 69.71 101.83 69.04C104.35 68.36 107.05 67.35 109.84 66.14C112.63 64.94 115.55 63.32 118.57 61.80C121.60 60.27 126.43 57.80 128.00 57.00C126.90 58.40 123.74 62.78 121.43 65.40C119.12 68.03 116.70 70.52 114.16 72.74C111.62 74.96 108.98 77.06 106.17 78.73C103.36 80.41 100.36 81.86 97.28 82.81C94.20 83.77 90.90 84.32 87.70 84.46C84.50 84.61 81.20 84.24 78.08 83.69C74.96 83.13 71.89 82.14 68.98 81.16C66.07 80.17 63.28 78.91 60.61 77.79C57.94 76.68 55.41 75.46 52.98 74.46C50.56 73.46 48.29 72.51 46.08 71.80C43.86 71.09 41.83 70.52 39.70 70.19C37.57 69.86 35.54 69.68 33.28 69.81C31.03 69.94 28.69 70.29 26.17 70.96C23.65 71.64 20.95 72.65 18.16 73.86C15.37 75.06 12.45 76.68 9.43 78.20C6.40 79.73 1.57 82.20 0.00 83.00Z"
                }
            }
        }

        Shape {
            id: star1

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.0

            ShapePath {
                fillColor: logo.starColour
                strokeColor: "transparent"

                PathSvg {
                    path: "M80.00 12.00Q82.49 31.51 102.00 34.00Q82.49 36.49 80.00 56.00Q77.51 36.49 58.00 34.00Q77.51 31.51 80.00 12.00Z"
                }
            }
        }

        Shape {
            id: star2

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.0

            ShapePath {
                fillColor: logo.starColour
                strokeColor: "transparent"

                PathSvg {
                    path: "M112.00 11.00Q112.79 17.21 119.00 18.00Q112.79 18.79 112.00 25.00Q111.21 18.79 105.00 18.00Q111.21 17.21 112.00 11.00Z"
                }
            }
        }

        Shape {
            id: star3

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.0

            ShapePath {
                fillColor: logo.starColour
                strokeColor: "transparent"

                PathSvg {
                    path: "M108.00 45.00Q108.57 49.43 113.00 50.00Q108.57 50.57 108.00 55.00Q107.43 50.57 103.00 50.00Q107.43 49.43 108.00 45.00Z"
                }
            }
        }
    }

    SequentialAnimation {
        running: !root.skipIntroAnimation
        onFinished: root.animationCompleted()

        ParallelAnimation {
            SequentialAnimation {
                NumberAnimation {
                    target: logo
                    property: "rotation"
                    from: 0
                    to: 750
                    duration: 1000
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    target: logo
                    property: "rotation"
                    from: 750
                    to: 710
                    duration: 300
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: logo
                    property: "rotation"
                    from: 710
                    to: 725
                    duration: 350
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: logo
                    property: "rotation"
                    from: 725
                    to: 720
                    duration: 250
                    easing.type: Easing.OutQuad
                }

                ScriptAction {
                    script: logo.rotation = 0
                }
            }

            SequentialAnimation {
                NumberAnimation {
                    target: logo
                    property: "scale"
                    from: 0.0
                    to: 1.08
                    duration: 1000
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    target: logo
                    property: "scale"
                    from: 1.08
                    to: 0.96
                    duration: 200
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: logo
                    property: "scale"
                    from: 0.96
                    to: 1.0
                    duration: 250
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.05
                }
            }

            NumberAnimation {
                target: logo
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: 600
                easing.type: Easing.InOutQuad
            }

            NumberAnimation {
                target: root
                property: "blurAmount"
                from: 1.0
                to: 0.0
                duration: 900
                easing.type: Easing.OutCubic
            }

            SequentialAnimation {
                PauseAnimation {
                    duration: 1100
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: root
                        property: "star1Opacity"
                        from: 0.0
                        to: 1.0
                        duration: 700
                        easing.type: Easing.InOutQuad
                    }

                    SequentialAnimation {
                        NumberAnimation {
                            target: root
                            property: "star1Scale"
                            from: 0.0
                            to: 1.08
                            duration: 500
                            easing.type: Easing.OutQuad
                        }

                        NumberAnimation {
                            target: root
                            property: "star1Scale"
                            from: 1.08
                            to: 1.0
                            duration: 400
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }

            SequentialAnimation {
                PauseAnimation {
                    duration: 1250
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: root
                        property: "star2Opacity"
                        from: 0.0
                        to: 1.0
                        duration: 700
                        easing.type: Easing.InOutQuad
                    }

                    SequentialAnimation {
                        NumberAnimation {
                            target: root
                            property: "star2Scale"
                            from: 0.0
                            to: 1.08
                            duration: 500
                            easing.type: Easing.OutQuad
                        }

                        NumberAnimation {
                            target: root
                            property: "star2Scale"
                            from: 1.08
                            to: 1.0
                            duration: 400
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }

            SequentialAnimation {
                PauseAnimation {
                    duration: 1400
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: root
                        property: "star3Opacity"
                        from: 0.0
                        to: 1.0
                        duration: 700
                        easing.type: Easing.InOutQuad
                    }

                    SequentialAnimation {
                        NumberAnimation {
                            target: root
                            property: "star3Scale"
                            from: 0.0
                            to: 1.08
                            duration: 500
                            easing.type: Easing.OutQuad
                        }

                        NumberAnimation {
                            target: root
                            property: "star3Scale"
                            from: 1.08
                            to: 1.0
                            duration: 400
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }
        }
    }

    SequentialAnimation {
        running: true
        loops: Animation.Infinite

        PauseAnimation {
            duration: 2500
        }

        ParallelAnimation {
            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star1
                    property: "y"
                    from: root.star1.y
                    to: root.star1.y - 5
                    duration: 2500
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star1
                    property: "y"
                    from: root.star1.y - 5
                    to: root.star1.y
                    duration: 2500
                    easing.type: Easing.InOutQuad
                }
            }

            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star2
                    property: "y"
                    from: root.star2.y
                    to: root.star2.y + 5
                    duration: 3000
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star2
                    property: "y"
                    from: root.star2.y + 5
                    to: root.star2.y
                    duration: 3000
                    easing.type: Easing.InOutQuad
                }
            }

            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star3
                    property: "y"
                    from: root.star3.y
                    to: root.star3.y - 5
                    duration: 2800
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star3
                    property: "y"
                    from: root.star3.y - 5
                    to: root.star3.y
                    duration: 2800
                    easing.type: Easing.InOutQuad
                }
            }

            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star1
                    property: "scale"
                    from: 1.0
                    to: 1.08
                    duration: 2500
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star1
                    property: "scale"
                    from: 1.08
                    to: 1.0
                    duration: 2500
                    easing.type: Easing.InOutQuad
                }
            }

            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star2
                    property: "scale"
                    from: 1.0
                    to: 1.12
                    duration: 3000
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star2
                    property: "scale"
                    from: 1.12
                    to: 1.0
                    duration: 3000
                    easing.type: Easing.InOutQuad
                }
            }

            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: root.star3
                    property: "scale"
                    from: 1.0
                    to: 1.08
                    duration: 2800
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: root.star3
                    property: "scale"
                    from: 1.08
                    to: 1.0
                    duration: 2800
                    easing.type: Easing.InOutQuad
                }
            }
        }
    }
}
