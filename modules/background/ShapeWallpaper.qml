pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia.Config
import Caelestia.Multimedia
import M3Shapes
import qs.components

// Wallpaper that reveals each new image through a growing Material shape.
Item {
    id: root

    property string source
    property bool playing: true

    readonly property list<int> shapes: [MaterialShape.Circle, MaterialShape.Square, MaterialShape.Diamond, MaterialShape.ClamShell, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Cookie6Sided]
    property int shape: MaterialShape.Circle
    property Layer current: one
    readonly property Layer previous: current === one ? two : one
    property real reveal: 1
    readonly property bool revealing: reveal < 1

    onSourceChanged: {
        if (current.source === source)
            return;

        // First image: just show it
        if (!current.source) {
            current.source = source;
            return;
        }

        revealAnim.stop();
        const next = previous;
        current = next;
        reveal = 0;
        shape = shapes[Math.floor(Math.random() * shapes.length)];
        next.source = source;
        startReveal();
    }

    function startReveal(): void {
        if (reveal === 0 && !revealAnim.running && current.ready && current.source === source)
            revealAnim.start();
    }

    Component.onCompleted: current.source = source

    Anim on reveal {
        id: revealAnim

        running: false
        type: Anim.Emphasized
        duration: 2500 * Tokens.anim.durations.scale
        from: 0
        to: 1
        onFinished: root.previous.source = "" // Free the old wallpaper
    }

    Item {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: root.revealing

        MaterialShape {
            readonly property real size: Math.sqrt(root.width * root.width + root.height * root.height) * 2

            anchors.centerIn: parent
            width: size
            height: size
            shape: root.shape
            color: "white"
            scale: root.reveal
        }
    }

    Layer {
        id: one
    }

    Layer {
        id: two
    }

    component Layer: Item {
        id: layer

        property alias source: visual.source
        readonly property alias ready: visual.ready
        readonly property bool isCurrent: root.current === this

        anchors.fill: parent
        z: isCurrent ? 1 : 0
        visible: isCurrent ? !root.revealing || revealAnim.running : root.revealing

        onReadyChanged: {
            if (isCurrent)
                root.startReveal();
        }

        layer.enabled: isCurrent && root.revealing
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            shadowEnabled: true
            shadowColor: "black"
            shadowBlur: 1
            shadowVerticalOffset: 15
            shadowHorizontalOffset: 5
        }

        Visual {
            id: visual

            anchors.fill: parent
            animate: false
            playing: root.playing
            unloadDelay: 10000
        }
    }
}
