pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Caelestia
import Caelestia.Services

// Pairs and connects bluetooth devices, and reports when it doesn't work
Singleton {
    id: root

    // Number of visible pages that show pairing requests themselves
    property int viewers
    property BluetoothDevice pairingDevice
    property BluetoothDevice connectingDevice
    property bool connectStarted

    readonly property int request: BluetoothAgent.request
    readonly property string code: BluetoothAgent.code
    readonly property BluetoothDevice requestDevice: Bluetooth.devices.values.find(d => d.address === BluetoothAgent.address) ?? null
    readonly property string requestName: requestDevice?.name || BluetoothAgent.address

    function pair(device: BluetoothDevice): void {
        if (!device || device.paired || device.pairing)
            return;
        pairingDevice = device;
        device.pair();
    }

    function cancel(): void {
        BluetoothAgent.reject();
        if (pairingDevice?.pairing)
            pairingDevice.cancelPair();
    }

    function toggleConnected(device: BluetoothDevice): void {
        if (!device)
            return;
        if (device.connected)
            device.connected = false;
        else if (device.paired)
            connect(device);
        else
            pair(device);
    }

    function connect(device: BluetoothDevice): void {
        connectStarted = false;
        connectingDevice = device;
        connectTimeout.restart();
        device.connected = true;
    }

    function pairFinished(): void {
        const device = pairingDevice;
        pairingDevice = null;
        if (!device)
            return;
        if (device.paired) {
            // Without trust, the device can't reconnect by itself
            device.trusted = true;
            if (!device.connected || device.state !== BluetoothDeviceState.Connected)
                connect(device);
            else
                device.connect(); // Paired over an existing link, bring up its profiles
        } else {
            Toaster.toast(qsTr("Couldn't pair with %1").arg(device.name), qsTr("Make sure it is nearby and in pairing mode, then try again"), "bluetooth_disabled", Toast.Error);
        }
    }

    function notifyRequest(): void {
        notif.running = false;
        if (viewers > 0 || request === BluetoothAgent.None)
            return;

        let body = "";
        let actions = ["-A", "accept=" + qsTr("Pair"), "-A", "reject=" + qsTr("Decline")];
        if (request === BluetoothAgent.Confirm) {
            body = qsTr("Pair if it shows the code %1").arg(code);
        } else if (request === BluetoothAgent.Authorize) {
            body = qsTr("This device wants to pair with your computer");
        } else if (request === BluetoothAgent.ShowCode) {
            body = qsTr("Type %1 on the device, then press Enter").arg(code);
            actions = [];
        } else {
            body = qsTr("Open Bluetooth settings and choose Pair new device to enter its code");
            actions = [];
        }
        notif.command = ["notify-send", "-a", qsTr("Bluetooth"), "-i", "bluetooth", "-u", "critical", ...actions, "--", requestName, body];
        notif.running = true;
    }

    onRequestChanged: Qt.callLater(notifyRequest)
    onCodeChanged: Qt.callLater(notifyRequest)
    onViewersChanged: Qt.callLater(notifyRequest)

    Connections {
        function onPairingChanged(): void {
            if (!root.pairingDevice.pairing)
                pairSettled.restart();
        }

        target: root.pairingDevice
    }

    // The paired state can arrive just after pairing stops
    Timer {
        id: pairSettled

        interval: 500
        onTriggered: {
            if (!root.pairingDevice?.pairing)
                root.pairFinished();
        }
    }

    Connections {
        function onStateChanged(): void {
            const device = root.connectingDevice;
            if (device.state === BluetoothDeviceState.Connecting) {
                root.connectStarted = true;
            } else if (device.state === BluetoothDeviceState.Connected) {
                connectTimeout.stop();
                root.connectingDevice = null;
            } else if (device.state === BluetoothDeviceState.Disconnected && root.connectStarted) {
                connectTimeout.triggered();
            }
        }

        target: root.connectingDevice
    }

    Timer {
        id: connectTimeout

        interval: 40000
        onTriggered: {
            stop();
            const device = root.connectingDevice;
            root.connectingDevice = null;
            if (device && !device.connected)
                Toaster.toast(qsTr("Couldn't connect to %1").arg(device.name), qsTr("Make sure it is turned on, nearby and not connected to something else"), "bluetooth_disabled", Toast.Warning);
        }
    }

    Process {
        id: notif

        stdout: StdioCollector {
            onStreamFinished: {
                const action = text.trim();
                if (action === "accept")
                    BluetoothAgent.accept();
                else if (action === "reject")
                    BluetoothAgent.reject();
            }
        }
    }
}
