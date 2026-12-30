import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

// Shown while a device needs an answer to pair
ConnectedRect {
    id: root

    readonly property bool needsCode: BtPairing.request === BluetoothAgent.EnterPin || BtPairing.request === BluetoothAgent.EnterCode
    readonly property bool showsOnly: BtPairing.request === BluetoothAgent.ShowCode

    function submit(): void {
        BluetoothAgent.accept(needsCode ? codeField.text.trim() : "");
    }

    visible: BtPairing.request !== BluetoothAgent.None
    onVisibleChanged: {
        codeField.text = "";
        if (visible && needsCode)
            codeField.forceActiveFocus();
    }

    first: true
    last: true
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        StyledText {
            Layout.fillWidth: true
            text: qsTr("Pair with %1").arg(BtPairing.requestName)
            font: Tokens.font.title.medium
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            text: {
                switch (BtPairing.request) {
                case BluetoothAgent.Confirm:
                    return qsTr("Pair only if the device shows this same code.");
                case BluetoothAgent.Authorize:
                    return qsTr("This device wants to pair with your computer.");
                case BluetoothAgent.EnterPin:
                    return qsTr("Enter the device's PIN. It is often 0000 or 1234.");
                case BluetoothAgent.EnterCode:
                    return qsTr("Enter the code shown on the device.");
                case BluetoothAgent.ShowCode:
                    return qsTr("Type this code on the device, then press Enter.");
                default:
                    return "";
                }
            }
            color: Colours.palette.onSurfaceVariant
            font: Tokens.font.body.small
            wrapMode: Text.WordWrap
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: BtPairing.code !== ""
            text: BtPairing.code
            color: Colours.palette.primary
            font: Tokens.font.headline.large
        }

        StyledTextField {
            id: codeField

            Layout.fillWidth: true
            visible: root.needsCode
            placeholderText: qsTr("Code")
            leadingIcon: "key"
            onAccepted: root.submit()
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Tokens.spacing.small

            TextButton {
                isRound: true
                horizontalPadding: Tokens.padding.extraLarge
                type: TextButton.Tonal
                text: qsTr("Cancel")
                onClicked: BtPairing.cancel()
            }

            TextButton {
                visible: !root.showsOnly
                isRound: true
                horizontalPadding: Tokens.padding.extraLarge
                text: qsTr("Pair")
                onClicked: root.submit()
            }
        }
    }
}
