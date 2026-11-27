/*
 * SPDX-FileCopyrightText: 2026 Pomodoro Tracker Contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: root

    required property var plasmoidItem

    readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool showText: Plasmoid.configuration.showPanelTimer && !verticalPanel
    readonly property bool showRing: Plasmoid.configuration.showProgressRingOnIcon
        && (plasmoidItem.isRunning || plasmoidItem.isPaused)

    Layout.minimumWidth: showText ? row.implicitWidth + Kirigami.Units.smallSpacing * 2 : Kirigami.Units.iconSizes.small
    Layout.minimumHeight: Kirigami.Units.iconSizes.small
    Layout.preferredWidth: showText ? row.implicitWidth + Kirigami.Units.smallSpacing * 2 : height
    Layout.preferredHeight: Kirigami.Units.iconSizes.medium

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: true

        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                root.plasmoidItem.toggleTimer();
            } else {
                root.plasmoidItem.expanded = !root.plasmoidItem.expanded;
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Item {
            id: iconContainer
            readonly property real boxSize: Math.max(
                Kirigami.Units.iconSizes.small,
                Math.min(root.width, root.height)
            )
            Layout.preferredWidth: boxSize
            Layout.preferredHeight: boxSize
            Layout.alignment: Qt.AlignVCenter

            Canvas {
                id: panelRing
                anchors.fill: parent
                visible: root.showRing
                antialiasing: true

                readonly property real progress: root.plasmoidItem.remainingFraction
                readonly property color ringColor: root.plasmoidItem.phaseColor
                readonly property color trackColor: Qt.rgba(
                    Kirigami.Theme.textColor.r,
                    Kirigami.Theme.textColor.g,
                    Kirigami.Theme.textColor.b,
                    0.18
                )

                onProgressChanged: requestPaint()
                onRingColorChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = width;
                    const h = height;
                    const strokeWidth = Math.max(2, Math.round(Math.min(w, h) * 0.09));
                    const radius = Math.min(w, h) / 2 - strokeWidth;
                    if (radius <= 0) {
                        return;
                    }
                    const cx = w / 2;
                    const cy = h / 2;
                    const startAngle = -Math.PI / 2;

                    ctx.lineWidth = strokeWidth;
                    ctx.lineCap = "round";

                    ctx.beginPath();
                    ctx.strokeStyle = trackColor;
                    ctx.arc(cx, cy, radius, 0, Math.PI * 2, false);
                    ctx.stroke();

                    if (progress > 0.001) {
                        ctx.beginPath();
                        ctx.strokeStyle = ringColor;
                        ctx.arc(cx, cy, radius, startAngle, startAngle + (Math.PI * 2 * progress), false);
                        ctx.stroke();
                    }
                }
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                readonly property real iconDim: root.showRing
                    ? Math.round(iconContainer.boxSize * 0.62)
                    : Math.round(iconContainer.boxSize * 0.85)
                width: iconDim
                height: iconDim
                source: Plasmoid.icon
                active: mouseArea.containsMouse
                opacity: root.plasmoidItem.isPaused ? 0.65 : 1.0
                color: (root.plasmoidItem.isRunning || root.plasmoidItem.isPaused)
                    ? root.plasmoidItem.phaseColor
                    : Kirigami.Theme.textColor
            }
        }

        PlasmaComponents3.Label {
            visible: root.showText
            Layout.alignment: Qt.AlignVCenter
            text: root.plasmoidItem.formattedTime
            font.features: ({ "tnum": 1 })
            font.weight: root.plasmoidItem.isRunning ? Font.DemiBold : Font.Normal
            color: root.plasmoidItem.isRunning
                ? root.plasmoidItem.phaseColor
                : Kirigami.Theme.textColor
        }
    }
}
