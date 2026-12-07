/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window

import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Window {
    id: overlayWindow

    required property Item tasksRoot
    required property Item taskListItem
    required property var backendRef
    required property bool overflowEnabled

    property bool ready: false
    property int originX: 0
    property int originY: 0

    property int marginLeft: 0
    property int marginTop: 0
    property int marginRight: 0
    property int marginBottom: 0
    property int targetAnchors: LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft

    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint

    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false
    LayerShell.Window.scope: "wavetask-overlay"
    LayerShell.Window.anchors: targetAnchors
    LayerShell.Window.margins.left: marginLeft
    LayerShell.Window.margins.top: marginTop
    LayerShell.Window.margins.right: marginRight
    LayerShell.Window.margins.bottom: marginBottom

    readonly property int iconSize: Plasmoid.configuration.iconSize
    readonly property real maxZoom: taskListItem ? taskListItem.maxZoom : 1.9
    readonly property int maxIconDim: Math.ceil(iconSize * maxZoom)
    readonly property int maxJump: Math.ceil(maxIconDim * 0.6)
    readonly property int overflowExtent: maxIconDim + maxJump + 36
    readonly property int sidePad: Math.ceil(iconSize * 0.6)

    function syncGeometry(): void {
        if (!tasksRoot || !taskListItem || !backendRef || !tasksRoot.Window || !tasksRoot.Window.window) {
            return;
        }

        const panelWin = tasksRoot.Window.window;
        backendRef.configureOverlayWindow(overlayWindow, panelWin);

        const rect = backendRef.itemScreenRelativeRect(taskListItem);
        const scrGeom = Plasmoid.containment.screenGeometry;
        const scrW = scrGeom && scrGeom.width > 0 ? scrGeom.width : (panelWin.screen ? panelWin.screen.geometry.width : 1920);
        const scrH = scrGeom && scrGeom.height > 0 ? scrGeom.height : (panelWin.screen ? panelWin.screen.geometry.height : 1080);

        switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge: {
            const leftPad = Math.max(0, Math.min(sidePad, rect.x));
            const rightPad = Math.max(0, Math.min(sidePad, scrW - (rect.x + rect.width)));
            targetAnchors = LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft;
            marginLeft = Math.max(0, rect.x - leftPad);
            marginTop = Math.max(0, rect.y);
            marginRight = 0;
            marginBottom = 0;
            width = Math.max(1, rect.width + leftPad + rightPad);
            height = Math.max(1, rect.height + overflowExtent);
            originX = leftPad;
            originY = 0;
            break;
        }
        case PlasmaCore.Types.LeftEdge: {
            const topPad = Math.max(0, Math.min(sidePad, rect.y));
            const bottomPad = Math.max(0, Math.min(sidePad, scrH - (rect.y + rect.height)));
            targetAnchors = LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorTop;
            marginLeft = Math.max(0, rect.x);
            marginTop = Math.max(0, rect.y - topPad);
            marginRight = 0;
            marginBottom = 0;
            width = Math.max(1, rect.width + overflowExtent);
            height = Math.max(1, rect.height + topPad + bottomPad);
            originX = 0;
            originY = topPad;
            break;
        }
        case PlasmaCore.Types.RightEdge: {
            const topPad = Math.max(0, Math.min(sidePad, rect.y));
            const bottomPad = Math.max(0, Math.min(sidePad, scrH - (rect.y + rect.height)));
            targetAnchors = LayerShell.Window.AnchorRight | LayerShell.Window.AnchorTop;
            marginLeft = 0;
            marginTop = Math.max(0, rect.y - topPad);
            marginRight = Math.max(0, scrW - (rect.x + rect.width));
            marginBottom = 0;
            width = Math.max(1, rect.width + overflowExtent);
            height = Math.max(1, rect.height + topPad + bottomPad);
            originX = overflowExtent;
            originY = topPad;
            break;
        }
        case PlasmaCore.Types.BottomEdge:
        default: {
            const leftPad = Math.max(0, Math.min(sidePad, rect.x));
            const rightPad = Math.max(0, Math.min(sidePad, scrW - (rect.x + rect.width)));
            targetAnchors = LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft;
            marginLeft = Math.max(0, rect.x - leftPad);
            marginTop = 0;
            marginRight = 0;
            marginBottom = Math.max(0, scrH - (rect.y + rect.height));
            width = Math.max(1, rect.width + leftPad + rightPad);
            height = Math.max(1, rect.height + overflowExtent);
            originX = leftPad;
            originY = overflowExtent;
            break;
        }
        }
    }

    onOverflowEnabledChanged: {
        if (overflowEnabled) {
            syncGeometry();
            if (backendRef) {
                backendRef.configureOverlayWindow(overlayWindow, tasksRoot && tasksRoot.Window ? tasksRoot.Window.window : null);
            }
            visible = true;
        } else {
            ready = false;
            visible = false;
        }
    }

    onFrameSwapped: {
        if (visible && overflowEnabled && !ready) {
            ready = true;
        }
    }

    Component.onCompleted: {
        if (backendRef) {
            backendRef.configureOverlayWindow(overlayWindow, tasksRoot && tasksRoot.Window ? tasksRoot.Window.window : null);
        }
        if (overflowEnabled && !visible) {
            syncGeometry();
            visible = true;
        }
    }

    Connections {
        target: overlayWindow.taskListItem ? overlayWindow.taskListItem.parent : null
        enabled: overlayWindow.visible
        function onXChanged(): void { overlayWindow.syncGeometry(); }
        function onYChanged(): void { overlayWindow.syncGeometry(); }
    }

    Connections {
        target: overlayWindow.taskListItem
        enabled: overlayWindow.visible
        function onXChanged(): void { overlayWindow.syncGeometry(); }
        function onYChanged(): void { overlayWindow.syncGeometry(); }
        function onWidthChanged(): void { overlayWindow.syncGeometry(); }
        function onHeightChanged(): void { overlayWindow.syncGeometry(); }
        function onScreenChanged(): void { overlayWindow.syncGeometry(); }
    }

    Connections {
        target: overlayWindow.tasksRoot.Window ? overlayWindow.tasksRoot.Window.window : null
        enabled: overlayWindow.visible
        function onXChanged(): void { overlayWindow.syncGeometry(); }
        function onYChanged(): void { overlayWindow.syncGeometry(); }
        function onWidthChanged(): void { overlayWindow.syncGeometry(); }
        function onHeightChanged(): void { overlayWindow.syncGeometry(); }
        function onScreenChanged(): void { overlayWindow.syncGeometry(); }
    }

    Connections {
        target: Plasmoid
        enabled: overlayWindow.visible
        function onLocationChanged(): void { overlayWindow.syncGeometry(); }
    }

    Repeater {
        model: overlayWindow.visible ? overlayWindow.tasksRoot.taskRepeater.count : 0

        delegate: Item {
            id: mirrorDelegate
            required property int index

            readonly property Item sourceTask: {
                void(overlayWindow.taskListItem ? overlayWindow.taskListItem.modelRevision : 0);
                return overlayWindow.tasksRoot.taskRepeater.itemAt(index);
            }
            readonly property Item sourceIconBox: sourceTask ? sourceTask.iconBoxItem : null

            visible: sourceTask !== null && sourceIconBox !== null && sourceTask.visible

            x: sourceTask && sourceIconBox ? (overlayWindow.originX + sourceTask.x + sourceIconBox.x) : 0
            y: sourceTask && sourceIconBox ? (overlayWindow.originY + sourceTask.y + sourceIconBox.y) : 0
            width: sourceIconBox ? sourceIconBox.width : 0
            height: sourceIconBox ? sourceIconBox.height : 0

            Item {
                id: mirrorIconBox
                anchors.fill: parent

                scale: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.zoomFactor : 1.0
                transformOrigin: mirrorDelegate.sourceIconBox ? mirrorDelegate.sourceIconBox.transformOrigin : Item.Bottom

                transform: Translate {
                    x: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.bounceXValue : 0
                    y: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.bounceYValue : 0
                }

                Kirigami.Icon {
                    id: mirrorIcon
                    width: Plasmoid.configuration.iconSize * 2
                    height: Plasmoid.configuration.iconSize * 2
                    source: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.model.decoration : ""
                    anchors.centerIn: parent
                    transformOrigin: Item.Center
                    scale: mirrorIconBox.width > 0 ? (mirrorIconBox.width / width) : 0.5
                    smooth: true
                    antialiasing: true
                }

                Kirigami.Icon {
                    visible: mirrorDelegate.sourceTask !== null
                             && mirrorDelegate.sourceTask.hasAudioStream
                             && Plasmoid.configuration.indicateAudioStreams
                             && (mirrorDelegate.sourceTask.playingAudio || mirrorDelegate.sourceTask.muted)
                    source: (mirrorDelegate.sourceTask && mirrorDelegate.sourceTask.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic")
                            + (Application.layoutDirection === Qt.RightToLeft ? "-rtl" : "")
                    width: Math.round(Math.min(Math.min(mirrorIconBox.width, mirrorIconBox.height) * 0.4, Kirigami.Units.iconSizes.smallMedium))
                    height: width
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: Kirigami.Units.smallSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing
                }

                Kirigami.Badge {
                    visible: mirrorDelegate.sourceTask !== null
                             && mirrorDelegate.sourceTask.smartLauncherItem !== null
                             && mirrorDelegate.sourceTask.smartLauncherItem.countVisible
                    anchors.right: parent.right
                    anchors.top: parent.top
                    padding: Math.max(2, Math.floor(mirrorIconBox.height / 24))
                    font.pointSize: Math.max(6, Math.floor(Kirigami.Theme.smallFont.pointSize * Math.max(0.75, mirrorIconBox.height / Kirigami.Units.iconSizes.large) * 0.8))
                    text: {
                        const unreadCount = mirrorDelegate.sourceTask?.smartLauncherItem?.count ?? 0;
                        if (unreadCount > 9999) {
                            return "9k+";
                        }
                        if (unreadCount > 999) {
                            return Math.floor(unreadCount / 1000) + "k";
                        }
                        return unreadCount.toLocaleString(Qt.locale(), 'f', 0);
                    }
                }

                Item {
                    visible: Plasmoid.configuration.showReflection
                    opacity: 0.4
                    clip: true
                    z: -5

                    width: overlayWindow.tasksRoot.vertical ? mirrorIconBox.width / 2 : mirrorIconBox.width
                    height: overlayWindow.tasksRoot.vertical ? mirrorIconBox.height : mirrorIconBox.height / 2

                    readonly property real bounceComp: mirrorDelegate.sourceTask
                        ? (mirrorDelegate.sourceTask.bounceOffsetValue * 2 / Math.max(0.01, mirrorDelegate.sourceTask.zoomFactor))
                        : 0

                    x: {
                        switch (Plasmoid.location) {
                        case PlasmaCore.Types.LeftEdge:
                            return -width - Kirigami.Units.smallSpacing * 2.5 - bounceComp;
                        case PlasmaCore.Types.RightEdge:
                            return mirrorIconBox.width + Kirigami.Units.smallSpacing * 2.5 + bounceComp;
                        default:
                            return 0;
                        }
                    }

                    y: {
                        switch (Plasmoid.location) {
                        case PlasmaCore.Types.TopEdge:
                            return -height - Kirigami.Units.smallSpacing * 2 - bounceComp;
                        case PlasmaCore.Types.BottomEdge:
                            return mirrorIconBox.height + Kirigami.Units.smallSpacing * 2 + bounceComp;
                        default:
                            return 0;
                        }
                    }

                    Kirigami.Icon {
                        id: reflectionMirrorIcon
                        width: mirrorIcon.width
                        height: mirrorIcon.height
                        source: mirrorIcon.source
                        smooth: true
                        antialiasing: true
                        anchors.centerIn: parent
                        scale: mirrorIcon.scale

                        transform: Scale {
                            origin.x: reflectionMirrorIcon.width / 2
                            origin.y: reflectionMirrorIcon.height / 2
                            xScale: overlayWindow.tasksRoot.vertical ? -1 : 1
                            yScale: overlayWindow.tasksRoot.vertical ? 1 : -1
                        }
                    }
                }
            }

            Item {
                visible: overlayWindow.tasksRoot.metaShowActive && Plasmoid.configuration.showTaskNumbersOnMeta
                width: 20
                height: 20
                z: 10

                readonly property real zoomDelta: mirrorDelegate.sourceTask ? Math.max(0, (mirrorDelegate.sourceTask.zoomFactor - 1) * mirrorIconBox.height) : 0

                x: {
                    if (!overlayWindow.tasksRoot.vertical) {
                        return mirrorIconBox.x + (mirrorIconBox.width - width) / 2;
                    }
                    if (overlayWindow.tasksRoot.isLeftPanel) {
                        return mirrorIconBox.x + mirrorIconBox.width + 4 + zoomDelta;
                    }
                    return mirrorIconBox.x - width - 4 - zoomDelta;
                }

                y: {
                    if (overlayWindow.tasksRoot.vertical) {
                        return mirrorIconBox.y + (mirrorIconBox.height - height) / 2;
                    }
                    if (overlayWindow.tasksRoot.isTopPanel) {
                        return mirrorIconBox.y + mirrorIconBox.height + 4 + zoomDelta;
                    }
                    return mirrorIconBox.y - height - 4 - zoomDelta;
                }

                transform: Translate {
                    x: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.bounceXValue : 0
                    y: mirrorDelegate.sourceTask ? mirrorDelegate.sourceTask.bounceYValue : 0
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.rgba(0, 0, 0, 0.7)
                    border.color: Qt.rgba(1, 1, 1, 0.5)
                    border.width: 1
                    antialiasing: true
                }

                PlasmaComponents3.Label {
                    anchors.centerIn: parent
                    text: (mirrorDelegate.index + 1).toString()
                    font.pixelSize: 11
                    font.bold: true
                    color: "#ffffff"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
