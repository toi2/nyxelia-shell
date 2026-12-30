pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property var currentScheme: Colours.schemes.find(s => s.name === Colours.scheme)

    function prettify(name: string): string {
        return name.split(/[-_ ]/).map(w => w.slice(0, 1).toUpperCase() + w.slice(1)).join(" ");
    }

    title: Tr.tr("Colours")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Variants {
            id: schemeItems

            model: Colours.schemes.map(s => s.name)

            MenuItem {
                required property string modelData

                text: root.prettify(modelData)
                onClicked: {
                    const flavours = Colours.schemes.find(s => s.name === modelData).flavours;
                    const flavour = flavours.find(f => f.flavour === Colours.flavour) ?? flavours[0];
                    Colours.setScheme(modelData, flavour.flavour);
                }
            }
        }

        Variants {
            id: flavourItems

            model: root.currentScheme?.flavours.map(f => f.flavour) ?? []

            MenuItem {
                required property string modelData

                text: root.prettify(modelData)
                onClicked: Colours.setFlavour(modelData)
            }
        }

        SectionHeader {
            first: true
            text: qsTr("Scheme")
        }

        SelectRow {
            first: true
            label: qsTr("Colour scheme")
            subtext: qsTr("Dynamic schemes take their colours from the wallpaper")
            menuItems: schemeItems.instances
            active: menuItems.find(i => i.modelData === Colours.scheme) ?? null
            fallbackText: root.prettify(Colours.scheme)
        }

        SelectRow {
            label: qsTr("Flavour")
            menuItems: flavourItems.instances
            active: menuItems.find(i => i.modelData === Colours.flavour) ?? null
            fallbackText: root.prettify(Colours.flavour)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Dark theme")
            checked: Colours.mode === ColoursImpl.Dark
            onToggled: Colours.setMode(checked ? ColoursImpl.Dark : ColoursImpl.Light)
        }

        SectionHeader {
            text: qsTr("Automatic")
        }

        ToggleRow {
            first: true
            text: qsTr("Smart theme mode")
            subtext: qsTr("Pick light or dark from the wallpaper")
            checked: LibConfig.smartMode
            onToggled: LibConfig.smartMode = checked
        }

        ToggleRow {
            last: true
            text: qsTr("Smart flavour")
            subtext: qsTr("Pick the flavour of dynamic schemes from the wallpaper")
            checked: LibConfig.smartFlavour
            onToggled: LibConfig.smartFlavour = checked
        }
    }
}
