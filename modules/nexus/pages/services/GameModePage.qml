import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.images
import qs.utils
import qs.services
import qs.modules.nexus.common
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Caelestia

PageBase {
    id: root

    title: qsTr("Game mode")
    isSubPage: true

    ColumnLayout {
        id: layout
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Auto-enable rules")
        }

        ToggleRow {
            first: true
            text: qsTr("Enable automatically")
            subtext: qsTr("Turn on game mode when a target window is focused or running")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "autoEnable"
            checked: GlobalConfig.utilities.gameMode.autoEnable
            onToggled: {
                GlobalConfig.utilities.gameMode.autoEnable = checked;
                GlobalConfig.save();
            }
        }

        NavRow {
            last: true
            icon: "ads_click"
            text: qsTr("Target windows")
            subtext: qsTr("Add or remove auto-enable targets")
            onClicked: root.nState.openSubPage(3)
        }

        SectionHeader {
            text: qsTr("Hyprland overrides")
        }

        ToggleRow {
            first: true
            text: qsTr("Disable animations")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableHyprlandAnimations"
            checked: GlobalConfig.utilities.gameMode.disableHyprlandAnimations
            onToggled: {
                GlobalConfig.utilities.gameMode.disableHyprlandAnimations = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable blur")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableHyprlandBlur"
            checked: GlobalConfig.utilities.gameMode.disableHyprlandBlur
            onToggled: {
                GlobalConfig.utilities.gameMode.disableHyprlandBlur = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable gaps and rounding")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableHyprlandGaps"
            checked: GlobalConfig.utilities.gameMode.disableHyprlandGaps
            onToggled: {
                GlobalConfig.utilities.gameMode.disableHyprlandGaps = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable shadows")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableHyprlandShadows"
            checked: GlobalConfig.utilities.gameMode.disableHyprlandShadows
            onToggled: {
                GlobalConfig.utilities.gameMode.disableHyprlandShadows = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable window transparency")
            last: true
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableWindowTransparency"
            checked: GlobalConfig.utilities.gameMode.disableWindowTransparency
            onToggled: {
                GlobalConfig.utilities.gameMode.disableWindowTransparency = checked;
                GlobalConfig.save();
            }
        }

        SectionHeader {
            text: qsTr("Nyxelia feature overrides")
        }

        ToggleRow {
            first: true
            text: qsTr("Disable shell transparency")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableShellTransparency"
            checked: GlobalConfig.utilities.gameMode.disableShellTransparency
            onToggled: {
                GlobalConfig.utilities.gameMode.disableShellTransparency = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable toast notifications transparency")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableToastTransparency"
            checked: GlobalConfig.utilities.gameMode.disableToastTransparency
            onToggled: {
                GlobalConfig.utilities.gameMode.disableToastTransparency = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable desktop lyrics")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableDesktopLyrics"
            checked: GlobalConfig.utilities.gameMode.disableDesktopLyrics
            onToggled: {
                GlobalConfig.utilities.gameMode.disableDesktopLyrics = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable visualizer")
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableVisualizer"
            checked: GlobalConfig.utilities.gameMode.disableVisualizer
            onToggled: {
                GlobalConfig.utilities.gameMode.disableVisualizer = checked;
                GlobalConfig.save();
            }
        }
        ToggleRow {
            text: qsTr("Disable shimeji pets")
            last: true
            configNode: GlobalConfig.utilities.gameMode
            propertyName: "disableShimeji"
            checked: GlobalConfig.utilities.gameMode.disableShimeji
            onToggled: {
                GlobalConfig.utilities.gameMode.disableShimeji = checked;
                GlobalConfig.save();
            }
        }
    }
}
