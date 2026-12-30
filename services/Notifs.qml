pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import Caelestia.State
import qs.components.misc
import qs.services

Singleton {
    id: root

    readonly property alias store: store
    readonly property alias list: store.notifs
    readonly property alias groups: store.groups

    function hasFullscreen(): bool {
        for (const monitor of Hypr.monitors.values) {
            if (monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1))
                return true;
        }
        return false;
    }

    function shouldShowPopup(): bool {
        return !PersistentState.doNotDisturb && !ShellState.anySidebarOpen();
    }

    function clear(): void {
        store.clear();
    }

    // Shell-made notification. The returned object can be updated (e.g. body) and dismissed.
    function addCustomNotification(appName: string, summary: string, body: string, actions: list<var>, expanded: bool): QtObject {
        const notif = customNotif.createObject(root, {
            appName,
            summary,
            body,
            hints: {
                "x-nyxelia-expanded": expanded
            }
        });
        notif.actions = actions.map((a, i) => customAction.createObject(notif, {
            identifier: `action-${i}`,
            text: a.text,
            callback: a.invoke
        }));
        store.add(notif, shouldShowPopup());
        return notif;
    }

    Connections {
        function onDoNotDisturbChanged(): void {
            if (!GlobalConfig.utilities.toasts.dndChanged)
                return;

            if (PersistentState.doNotDisturb)
                Toaster.toast(Tr.tr("Do not disturb enabled"), Tr.tr("Popup notifications are now disabled"), "do_not_disturb_on");
            else
                Toaster.toast(Tr.tr("Do not disturb disabled"), Tr.tr("Popup notifications are now enabled"), "do_not_disturb_off");
        }

        target: PersistentState
    }

    NotifStore {
        id: store
    }

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        extraHints: ["x-caelestia-actions"]

        onNotification: notif => {
            store.add(notif, root.shouldShowPopup());

            if (!PersistentState.doNotDisturb && notif.appName !== "caelestia-cli" && !GlobalConfig.audio.sounds.disabledNotifApps.includes(notif.appName))
                Audio.playNotification();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "clearNotifs"
        description: "Clear all notifications"
        onPressed: store.clear()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "toggleDnd"
        description: "Toggle do not disturb"
        onPressed: {
            PersistentState.doNotDisturb = !PersistentState.doNotDisturb;
        }
    }

    InternalIpc.Handler {
        function clear(): void {
            store.clear();
        }

        function isDndEnabled(): bool {
            return PersistentState.doNotDisturb;
        }

        function toggleDnd(): void {
            PersistentState.doNotDisturb = !PersistentState.doNotDisturb;
        }

        function enableDnd(): void {
            PersistentState.doNotDisturb = true;
        }

        function disableDnd(): void {
            PersistentState.doNotDisturb = false;
        }

        target: "notifs"
    }

    // Quacks like a Quickshell Notification, so the store treats it like one
    Component {
        id: customNotif

        QtObject {
            property string summary
            property string body
            property string appIcon
            property string appName
            property string image
            property var hints: ({})
            property real expireTimeout: 0
            property int urgency: 1
            property bool resident: true
            property bool hasActionIcons: false
            property list<QtObject> actions
            property bool tracked

            signal closed

            function dismiss(): void {
                closed();
                destroy();
            }
        }
    }

    Component {
        id: customAction

        QtObject {
            property string identifier
            property string text
            property var callback

            function invoke(): void {
                callback();
            }
        }
    }
}
