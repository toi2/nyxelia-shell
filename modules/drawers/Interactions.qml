import QtQuick
import QtQuick.Controls
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.bar as Bar
import qs.modules.bar.popouts as BarPopouts

CustomMouseArea {
    id: root

    required property ShellScreen screen
    Config.screen: screen.name
    required property BarPopouts.Wrapper popouts
    required property ScreenState screenState
    required property Panels panels
    required property Bar.BarWrapper bar
    required property real borderThickness
    required property bool fullscreen

    property point dragStart
    property bool dashboardShortcutActive
    property bool osdShortcutActive
    property bool utilitiesShortcutActive
    // Only a sidebar opened by hovering closes when the cursor leaves it. Opened any other way, it stays.
    property bool sidebarOpenedByHover
    // The cursor has been over the OSD, so going past it to the screen edge opens the sidebar
    property bool sidebarArmed

    readonly property bool isBarHorizontal: Config.bar.position === "top" || Config.bar.position === "bottom"

    readonly property bool inTraySubmenu: popouts.currentName.startsWith("traymenu") && ((popouts.current as StackView)?.depth ?? 0) > 1
    property point lastPos

    function closePopout(): void {
        popouts.hasCurrent = false;
        bar.closeTray();
    }

    // Keep popouts open for a moment after the cursor leaves, so slightly missing them doesn't close them
    function closePopoutLater(): void {
        popoutSwitchTimer.stop();
        if (!popouts.hasCurrent)
            closePopout();
        else if (!popoutCloseTimer.running)
            popoutCloseTimer.start();
    }

    function checkBarPopout(x: real, y: real): void {
        popoutCloseTimer.stop();

        const pos = isBarHorizontal ? x : y;
        if (!popouts.hasCurrent) {
            popoutSwitchTimer.stop();
            bar.checkPopout(pos);
            return;
        }

        // A popout is already open: don't switch to another one while the cursor is heading towards it
        const dx = x - lastPos.x;
        const dy = y - lastPos.y;
        const towards = ({ left: dx, right: -dx, top: dy, bottom: -dy })[Config.bar.position] ?? 0;
        const along = Math.abs(isBarHorizontal ? dx : dy);

        popoutSwitchTimer.pos = pos;
        if (towards > 0 && towards >= along * 0.5)
            popoutSwitchTimer.restart();
        else if (!popoutSwitchTimer.running)
            popoutSwitchTimer.start();
    }

    function inBarArea(x: real, y: real): bool {
        if (Config.bar.position === "left")
            return x < bar.x + bar.implicitWidth;
        if (Config.bar.position === "right")
            return x > bar.x;
        if (Config.bar.position === "top")
            return y < bar.y + bar.implicitHeight;
        if (Config.bar.position === "bottom")
            return y > bar.y;
        return false;
    }

    function withinPanelHeight(panel: Item, x: real, y: real): bool {
        const panelY = panels.topMargin + panel.y;
        const panelHeight = panel.content ? panel.content.nonAnimHeight : panel.height;
        return y >= panelY - Config.border.rounding && y <= panelY + panelHeight + Config.border.rounding;
    }

    function withinPanelWidth(panel: Item, x: real, y: real): bool {
        const panelX = panels.leftMargin + panel.x;
        const panelWidth = panel.content ? panel.content.nonAnimWidth : panel.width;
        return x >= panelX - Config.border.rounding && x <= panelX + panelWidth + Config.border.rounding;
    }

    function inLeftPanel(panel: Item, x: real, y: real): bool {
        const panelWidth = panel.content ? panel.content.nonAnimWidth : panel.width;
        const panelHeight = panel.content ? panel.content.nonAnimHeight : panel.height;

        if (Config.bar.position === "left")
            return x < panels.leftMargin + panel.x + panelWidth && withinPanelHeight(panel, x, y);
        if (Config.bar.position === "right")
            return x > screen.width - panels.rightMargin - panelWidth && withinPanelHeight(panel, x, y);
        if (Config.bar.position === "top")
            return y < panels.topMargin + panel.y + panelHeight && withinPanelWidth(panel, x, y);
        if (Config.bar.position === "bottom")
            return y > screen.height - panels.bottomMargin - panelHeight && withinPanelWidth(panel, x, y);
        return false;
    }

    function inRightPanel(panel: Item, x: real, y: real): bool {
        if (Config.bar.position === "right")
            return x < Math.max(Config.border.minThickness, panels.leftMargin + panel.x + panel.width) && withinPanelHeight(panel, x, y);
        return x > Math.min(screen.width - Config.border.minThickness, panels.leftMargin + panel.x) && withinPanelHeight(panel, x, y);
    }

    function inTopPanel(panel: Item, x: real, y: real): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        return y < Math.max(Config.border.minThickness, Config.border.thickness + panelHeight) && withinPanelWidth(panel, x, y);
    }

    function inBottomPanel(panel: Item, x: real, y: real, isCorner = false): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        return y > screen.height - Math.max(Config.border.minThickness, Config.border.thickness + panelHeight) - (isCorner ? Config.border.rounding : 0) && withinPanelWidth(panel, x, y);
    }

    function inScreenEdge(x: real): bool {
        const edge = Math.max(Config.border.minThickness, borderThickness);
        return Config.bar.position === "right" ? x < edge : x >= screen.width - edge;
    }

    // While closed, the OSD opens from a fixed zone around the middle of the edge
    function inOsdZone(x: real, y: real): bool {
        if (screenState.osd && inRightPanel(panels.osdWrapper, x, y))
            return true;
        const centre = panels.topMargin + panels.osdWrapper.y + panels.osdWrapper.height / 2;
        return inScreenEdge(x) && Math.abs(y - centre) <= Tokens.sizes.osd.sliderHeight;
    }

    function inSidebarArea(x: real, y: real): bool {
        return inRightPanel(panels.sidebar, x, y) || inRightPanel(panels.sessionWrapper, x, y) || inRightPanel(panels.utilities, x, y);
    }

    // The edge opens the sidebar, except for its middle, which takes two steps: it opens the OSD first,
    // then going past the OSD to the edge opens the sidebar
    function updateSidebarHover(x: real, y: real): void {
        if (!Config.sidebar.showOnHover || !Config.sidebar.enabled || pressed)
            return;

        if (screenState.sidebar) {
            sidebarArmed = false;
            if (sidebarOpenedByHover && !inScreenEdge(x) && !inSidebarArea(x, y))
                screenState.sidebar = false;
            return;
        }

        const inZone = inOsdZone(x, y);
        if (!inScreenEdge(x)) {
            sidebarArmed = inZone && screenState.osd;
        } else if (inBarArea(x, y)) {
            sidebarArmed = false;
        } else if (!inZone || sidebarArmed || !Config.osd.enabled || !Config.osd.showOnHover) {
            sidebarArmed = false;
            sidebarOpenedByHover = true;
            screenState.sidebar = true;
        }
    }

    function onWheel(event: WheelEvent): void {
        if (fullscreen)
            return;
        if (inBarArea(event.x, event.y)) {
            bar.handleWheel(isBarHorizontal ? event.x : event.y, event.angleDelta);
        }
    }

    anchors.fill: parent
    acceptedButtons: fullscreen ? Qt.NoButton : Qt.AllButtons
    hoverEnabled: true

    onPressed: event => dragStart = Qt.point(event.x, event.y)
    onContainsMouseChanged: {
        if (!containsMouse) {
            // Only hide if not activated by shortcut
            if (!osdShortcutActive) {
                screenState.osd = false;
                root.panels.osd.hovered = false;
            }

            if (!dashboardShortcutActive)
                screenState.dashboard = false;

            if (!utilitiesShortcutActive)
                screenState.utilities = false;

            if (!inTraySubmenu)
                closePopoutLater();

            if (Config.bar.showOnHover && !popoutCloseTimer.running)
                bar.isHovered = false;

            sidebarArmed = false;
            if (sidebarOpenedByHover)
                screenState.sidebar = false;
        }
    }

    onPositionChanged: event => {
        if (popouts.isDetached)
            return;

        const x = event.x;
        const y = event.y;
        const dragX = x - dragStart.x;
        const dragY = y - dragStart.y;

        if (fullscreen) {
            root.panels.osd.hovered = inRightPanel(panels.osdWrapper, x, y);
            return;
        }

        // Show bar in non-exclusive mode on hover
        if (!screenState.bar && Config.bar.showOnHover && inBarArea(x, y))
            bar.isHovered = true;

        // Show/hide bar on drag
        if (pressed && inBarArea(dragStart.x, dragStart.y)) {
            if (Config.bar.position === "left") {
                if (dragX > Config.bar.dragThreshold)
                    screenState.bar = true;
                else if (dragX < -Config.bar.dragThreshold)
                    screenState.bar = false;
            } else if (Config.bar.position === "right") {
                if (dragX < -Config.bar.dragThreshold)
                    screenState.bar = true;
                else if (dragX > Config.bar.dragThreshold)
                    screenState.bar = false;
            } else if (Config.bar.position === "top") {
                if (dragY > Config.bar.dragThreshold)
                    screenState.bar = true;
                else if (dragY < -Config.bar.dragThreshold)
                    screenState.bar = false;
            } else if (Config.bar.position === "bottom") {
                if (dragY < -Config.bar.dragThreshold)
                    screenState.bar = true;
                else if (dragY > Config.bar.dragThreshold)
                    screenState.bar = false;
            }
        }

        if (panels.sidebar.offsetScale === 1) {
            // Show osd on hover
            const inOsdArea = inOsdZone(x, y);
            const showOsd = inOsdArea && (Config.osd.showOnHover || screenState.osd);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (inOsdArea) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            const showSidebar = Config.bar.position === "right" ? pressed && dragStart.x < Math.max(Config.border.minThickness, panels.leftMargin + panels.sidebar.x + panels.sidebar.width) : pressed && dragStart.x > Math.min(screen.width - Config.border.minThickness, panels.leftMargin + panels.sidebar.x);

            // Show/hide session on drag
            if (pressed && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                const showThreshold = Config.bar.position === "right" ? Config.session.dragThreshold : -Config.session.dragThreshold;
                const hideThreshold = Config.bar.position === "right" ? -Config.session.dragThreshold : Config.session.dragThreshold;

                if (Config.bar.position === "right" ? dragX > showThreshold : dragX < showThreshold)
                    screenState.session = true;
                else if (Config.bar.position === "right" ? dragX < hideThreshold : dragX > hideThreshold)
                    screenState.session = false;

                // Show sidebar on drag if in session area and session is nearly fully visible
                const showSidebarThreshold = Config.bar.position === "right" ? Config.sidebar.dragThreshold : -Config.sidebar.dragThreshold;
                if (showSidebar && panels.session.offsetScale <= 0 && (Config.bar.position === "right" ? dragX > showSidebarThreshold : dragX < showSidebarThreshold))
                    screenState.sidebar = true;
            } else if (showSidebar && (Config.bar.position === "right" ? dragX > Config.sidebar.dragThreshold : dragX < -Config.sidebar.dragThreshold)) {
                // Show sidebar on drag if not in session area
                screenState.sidebar = true;
            }
        } else {
            const outOfSidebar = Config.bar.position === "right" ? x > panels.leftMargin + panels.sidebar.width * (1 - panels.sidebar.offsetScale) : x < screen.width - panels.sidebar.width * (1 - panels.sidebar.offsetScale);
            // Show osd on hover
            const inOsdArea = outOfSidebar && inRightPanel(panels.osdWrapper, x, y);
            const showOsd = inOsdArea && (Config.osd.showOnHover || screenState.osd);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (inOsdArea) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            // Show/hide session on drag
            if (pressed && outOfSidebar && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                const showThreshold = Config.bar.position === "right" ? Config.session.dragThreshold : -Config.session.dragThreshold;
                const hideThreshold = Config.bar.position === "right" ? -Config.session.dragThreshold : Config.session.dragThreshold;

                if (Config.bar.position === "right" ? dragX > showThreshold : dragX < showThreshold)
                    screenState.session = true;
                else if (Config.bar.position === "right" ? dragX < hideThreshold : dragX > hideThreshold)
                    screenState.session = false;
            }

            // Hide sidebar on drag
            if (pressed && inRightPanel(panels.sidebar, dragStart.x, 0) && (Config.bar.position === "right" ? dragX < -Config.sidebar.dragThreshold : dragX > Config.sidebar.dragThreshold))
                screenState.sidebar = false;
        }

        updateSidebarHover(x, y);

        // Show launcher on hover, or show/hide on drag if hover is disabled
        if (Config.launcher.showOnHover) {
            if (!screenState.launcher && inBottomPanel(panels.launcher, x, y))
                screenState.launcher = true;
        } else if (pressed && inBottomPanel(panels.launcher, dragStart.x, dragStart.y) && withinPanelWidth(panels.launcher, x, y)) {
            if (dragY < -Config.launcher.dragThreshold)
                screenState.launcher = true;
            else if (dragY > Config.launcher.dragThreshold)
                screenState.launcher = false;
        }

        // Show dashboard on hover
        const showDashboard = Config.dashboard.showOnHover && inTopPanel(panels.dashboard, x, y);

        // Always update visibility based on hover if not in shortcut mode
        if (!dashboardShortcutActive) {
            screenState.dashboard = showDashboard;
        } else if (showDashboard) {
            // If hovering over dashboard area while in shortcut mode, transition to hover control
            dashboardShortcutActive = false;
        }

        // Show/hide dashboard on drag (for touchscreen devices)
        if (pressed && inTopPanel(panels.dashboard, dragStart.x, dragStart.y) && withinPanelWidth(panels.dashboard, x, y)) {
            if (dragY > Config.dashboard.dragThreshold)
                screenState.dashboard = true;
            else if (dragY < -Config.dashboard.dragThreshold)
                screenState.dashboard = false;
        }

        // Show popouts on hover
        if (inBarArea(x, y)) {
            checkBarPopout(x, y);
        } else if (inLeftPanel(panels.popoutsWrapper, x, y)) {
            popoutCloseTimer.stop();
            popoutSwitchTimer.stop();
        } else if (!inTraySubmenu) {
            closePopoutLater();
        }
        lastPos = Qt.point(x, y);

        // Show utilities on hover
        const showUtilities = Config.utilities.showOnHover && !popouts.hasCurrent && panels.popoutsWrapper.offsetScale > 0.99 && (Config.bar.position === "bottom" ? inTopPanel(panels.utilities, x, y) : inBottomPanel(panels.utilities, x, y, true));

        // Always update visibility based on hover if not in shortcut mode
        if (!utilitiesShortcutActive) {
            screenState.utilities = showUtilities;
        } else if (showUtilities) {
            // If hovering over utilities area while in shortcut mode, transition to hover control
            utilitiesShortcutActive = false;
        }

        // If in shortcut mode, we only check if cursor is STILL in the area, but we DON'T update visibility
        // Instead, if it leaves the area, we exit shortcut mode
        if (utilitiesShortcutActive) {
            if (!(Config.bar.position === "bottom" ? inTopPanel(panels.utilities, x, y) : inBottomPanel(panels.utilities, x, y, true))) {
                utilitiesShortcutActive = false;
            }
        }
    }

    Timer {
        id: popoutCloseTimer

        interval: Config.bar.popouts.closeDelay
        onTriggered: {
            // The popout may have grown under a cursor that isn't moving
            const hovered = root.containsMouse && (root.inBarArea(root.mouseX, root.mouseY) || root.inLeftPanel(root.panels.popoutsWrapper, root.mouseX, root.mouseY));
            if (!hovered && !root.inTraySubmenu)
                root.closePopout();
            if (!root.containsMouse && root.Config.bar.showOnHover)
                root.bar.isHovered = false;
        }
    }

    Timer {
        id: popoutSwitchTimer

        property real pos

        interval: 120
        onTriggered: {
            if (root.containsMouse && !root.popouts.isDetached && root.inBarArea(root.mouseX, root.mouseY))
                root.bar.checkPopout(pos);
        }
    }

    // Monitor individual visibility changes
    Connections {
        function onLauncherChanged() {
            // If launcher is hidden, clear shortcut flags for dashboard and OSD
            if (!root.screenState.launcher) {
                root.dashboardShortcutActive = false;
                root.osdShortcutActive = false;
                root.utilitiesShortcutActive = false;

                // Also hide dashboard and OSD if they're not being hovered
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);

                if (!inDashboardArea) {
                    root.screenState.dashboard = false;
                }
                if (!inOsdArea) {
                    root.screenState.osd = false;
                    root.panels.osd.hovered = false;
                }
            }
        }

        function onDashboardChanged() {
            if (root.screenState.dashboard) {
                // Dashboard became visible, immediately check if this should be shortcut mode
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                if (!inDashboardArea) {
                    root.dashboardShortcutActive = true;
                }
            } else {
                // Dashboard hidden, clear shortcut flag
                root.dashboardShortcutActive = false;
            }
        }

        function onOsdChanged() {
            if (root.screenState.osd) {
                // OSD became visible, immediately check if this should be shortcut mode
                // If showOnHover is disabled, the OSD was opened by a non-hover trigger
                if (!root.Config.osd.showOnHover) {
                    root.osdShortcutActive = true;
                } else {
                    const inOsdArea = root.containsMouse && root.inOsdZone(root.mouseX, root.mouseY);
                    if (!inOsdArea) {
                        root.osdShortcutActive = true;
                    }
                }
            } else {
                // OSD hidden, clear shortcut flag
                root.osdShortcutActive = false;
            }
        }

        function onUtilitiesChanged() {
            if (root.screenState.utilities) {
                // Utilities became visible, immediately check if this should be shortcut mode
                const inUtilitiesArea = Config.bar.position === "bottom" ? root.inTopPanel(root.panels.utilities, root.mouseX, root.mouseY) : root.inBottomPanel(root.panels.utilities, root.mouseX, root.mouseY, true);
                if (!root.Config.utilities.showOnHover || !inUtilitiesArea) {
                    root.utilitiesShortcutActive = true;
                }
            } else {
                // Utilities hidden, clear shortcut flag
                root.utilitiesShortcutActive = false;
            }
        }

        function onSidebarChanged() {
            if (!root.screenState.sidebar)
                root.sidebarOpenedByHover = false;
        }

        target: root.screenState
    }
}
