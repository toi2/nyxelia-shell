import QtQuick
import QtQuick.Shapes
import Caelestia.Scheme

// The Nyxelia logo: a veil sweeping across a crescent moon and a star
Item {
    id: root

    readonly property real designWidth: 128
    readonly property real designHeight: 104

    property color topColour: Colours.palette.primary
    property color bottomColour: Qt.alpha(topColour, 0.65)
    property color starColour: Colours.palette.tertiary

    implicitWidth: designWidth
    implicitHeight: designHeight

    Shape {
        anchors.centerIn: parent
        width: root.designWidth
        height: root.designHeight
        scale: Math.min(root.width / width, root.height / height)
        transformOrigin: Item.Center
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.topColour
            strokeColor: "transparent"

            PathSvg {
                path: "M14.70 60.14A48 48 0 0 1 52.39 4.97A39 39 0 0 0 41.65 50.52C41.11 50.54 39.50 50.57 38.42 50.65C37.34 50.74 36.26 50.87 35.19 51.04C34.11 51.21 33.04 51.42 31.99 51.67C30.93 51.93 29.88 52.23 28.85 52.56C27.82 52.90 26.80 53.27 25.80 53.68C24.80 54.10 23.82 54.55 22.85 55.03C21.89 55.51 20.95 56.02 20.02 56.57C19.10 57.11 18.19 57.68 17.30 58.28C16.42 58.87 15.13 59.83 14.70 60.14Z"
            }
        }

        ShapePath {
            fillColor: root.topColour
            strokeColor: "transparent"

            PathSvg {
                path: "M21.51 77.78C22.34 77.48 24.92 76.46 26.49 75.99C28.05 75.53 29.52 75.21 30.90 75.00C32.29 74.78 33.54 74.71 34.77 74.71C36.00 74.71 37.11 74.82 38.27 74.98C39.43 75.15 40.54 75.39 41.74 75.70C42.94 76.01 44.15 76.40 45.47 76.86C46.79 77.32 48.17 77.87 49.65 78.48C51.13 79.08 52.69 79.78 54.34 80.50C55.98 81.21 57.72 82.01 59.53 82.78C61.35 83.55 63.25 84.37 65.24 85.11C67.23 85.84 69.30 86.60 71.46 87.21C73.61 87.82 75.87 88.40 78.17 88.78C80.47 89.15 82.88 89.43 85.29 89.47C87.69 89.51 91.36 89.08 92.58 89.00A48 48 0 0 1 21.51 77.78Z"
            }
        }

        ShapePath {
            fillColor: root.bottomColour
            strokeColor: "transparent"

            PathSvg {
                path: "M0.00 83.00C1.10 81.60 4.26 77.22 6.57 74.60C8.88 71.97 11.30 69.48 13.84 67.26C16.38 65.04 19.02 62.94 21.83 61.27C24.64 59.59 27.64 58.14 30.72 57.19C33.80 56.23 37.10 55.68 40.30 55.54C43.50 55.39 46.80 55.76 49.92 56.31C53.04 56.87 56.11 57.86 59.02 58.84C61.93 59.83 64.72 61.09 67.39 62.21C70.06 63.32 72.59 64.54 75.02 65.54C77.44 66.54 79.71 67.49 81.92 68.20C84.14 68.91 86.17 69.48 88.30 69.81C90.43 70.14 92.46 70.32 94.72 70.19C96.97 70.06 99.31 69.71 101.83 69.04C104.35 68.36 107.05 67.35 109.84 66.14C112.63 64.94 115.55 63.32 118.57 61.80C121.60 60.27 126.43 57.80 128.00 57.00C126.90 58.40 123.74 62.78 121.43 65.40C119.12 68.03 116.70 70.52 114.16 72.74C111.62 74.96 108.98 77.06 106.17 78.73C103.36 80.41 100.36 81.86 97.28 82.81C94.20 83.77 90.90 84.32 87.70 84.46C84.50 84.61 81.20 84.24 78.08 83.69C74.96 83.13 71.89 82.14 68.98 81.16C66.07 80.17 63.28 78.91 60.61 77.79C57.94 76.68 55.41 75.46 52.98 74.46C50.56 73.46 48.29 72.51 46.08 71.80C43.86 71.09 41.83 70.52 39.70 70.19C37.57 69.86 35.54 69.68 33.28 69.81C31.03 69.94 28.69 70.29 26.17 70.96C23.65 71.64 20.95 72.65 18.16 73.86C15.37 75.06 12.45 76.68 9.43 78.20C6.40 79.73 1.57 82.20 0.00 83.00Z"
            }
        }

        ShapePath {
            fillColor: root.starColour
            strokeColor: "transparent"

            PathSvg {
                path: "M80.00 12.00Q82.49 31.51 102.00 34.00Q82.49 36.49 80.00 56.00Q77.51 36.49 58.00 34.00Q77.51 31.51 80.00 12.00Z"
            }
        }
    }
}
