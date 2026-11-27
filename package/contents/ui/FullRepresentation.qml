/*
 * SPDX-FileCopyrightText: 2026 Pomodoro Tracker Contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

PlasmaExtras.Representation {
    id: root

    required property var plasmoidItem

    Layout.minimumWidth: Kirigami.Units.gridUnit * 17
    Layout.minimumHeight: Kirigami.Units.gridUnit * 19
    Layout.preferredWidth: Kirigami.Units.gridUnit * 18
    Layout.preferredHeight: Kirigami.Units.gridUnit * 20

    collapseMarginsHint: true

    function formattedFocusedTotal(totalMins) {
        if (totalMins < 60) {
            return i18n("%1m", totalMins);
        }
        const h = Math.floor(totalMins / 60);
        const m = totalMins % 60;
        return m === 0 ? i18n("%1h", h) : i18n("%1h %2m", h, m);
    }

    header: PlasmaExtras.PlasmoidHeading {
        leftPadding: Kirigami.Units.largeSpacing
        rightPadding: Kirigami.Units.smallSpacing

        contentItem: RowLayout {
            spacing: Kirigami.Units.mediumSpacing

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Kirigami.Units.smallSpacing * 2
                Layout.preferredHeight: Kirigami.Units.smallSpacing * 2
                radius: 0
                color: root.plasmoidItem.phaseColor
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: root.plasmoidItem.phaseLabel
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            PlasmaComponents3.ToolButton {
                Layout.alignment: Qt.AlignVCenter
                icon.name: Plasmoid.configuration.soundEnabled
                    ? "audio-volume-high-symbolic"
                    : "audio-volume-muted-symbolic"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: Plasmoid.configuration.soundEnabled
                    ? i18n("Mute completion sound")
                    : i18n("Unmute completion sound")
                onClicked: {
                    Plasmoid.configuration.soundEnabled = !Plasmoid.configuration.soundEnabled;
                }
            }

            PlasmaComponents3.ToolButton {
                Layout.alignment: Qt.AlignVCenter
                icon.name: "configure-symbolic"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Configure Pomodoro Tracker")
                onClicked: {
                    const action = Plasmoid.internalAction("configure");
                    if (action) {
                        action.trigger();
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Kirigami.Units.gridUnit * 10

            readonly property real dialSize: Math.max(
                Kirigami.Units.gridUnit * 9,
                Math.min(width, height) - Kirigami.Units.smallSpacing
            )

            Canvas {
                id: dialCanvas
                anchors.centerIn: parent
                width: parent.dialSize
                height: parent.dialSize
                antialiasing: true

                readonly property real progress: root.plasmoidItem.remainingFraction
                readonly property color arcColor: root.plasmoidItem.phaseColor
                readonly property color trackColor: Qt.rgba(
                    Kirigami.Theme.textColor.r,
                    Kirigami.Theme.textColor.g,
                    Kirigami.Theme.textColor.b,
                    0.12
                )

                onProgressChanged: requestPaint()
                onArcColorChanged: requestPaint()
                onTrackColorChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = width;
                    const h = height;
                    const strokeWidth = Math.max(6, Math.round(Math.min(w, h) * 0.055));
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
                        ctx.strokeStyle = arcColor;
                        ctx.arc(cx, cy, radius, startAngle, startAngle + (Math.PI * 2 * progress), false);
                        ctx.stroke();
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: dialCanvas
                width: dialCanvas.width * 0.78
                spacing: Kirigami.Units.smallSpacing / 2

                PlasmaComponents3.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.plasmoidItem.statusLabel
                    font: Kirigami.Theme.smallFont
                    color: root.plasmoidItem.isRunning
                        ? root.plasmoidItem.phaseColor
                        : Kirigami.Theme.disabledTextColor
                }

                PlasmaComponents3.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.plasmoidItem.formattedTime
                    font.pixelSize: Math.max(24, Math.round(dialCanvas.width * 0.22))
                    font.weight: Font.Bold
                    font.features: ({ "tnum": 1 })
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.ToolButton {
                        text: i18n("-1m")
                        enabled: root.plasmoidItem.remainingSeconds > 60
                        font: Kirigami.Theme.smallFont
                        onClicked: root.plasmoidItem.adjustMinutes(-1)
                    }

                    PlasmaComponents3.ToolButton {
                        text: i18n("+1m")
                        font: Kirigami.Theme.smallFont
                        onClicked: root.plasmoidItem.adjustMinutes(1)
                    }
                }
            }
        }

        // Primary playback controls
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.mediumSpacing

            PlasmaComponents3.Button {
                icon.name: "view-refresh-symbolic"
                enabled: root.plasmoidItem.isRunning || root.plasmoidItem.isPaused
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Reset current timer")
                onClicked: root.plasmoidItem.resetTimer()
            }

            PlasmaComponents3.Button {
                Layout.minimumWidth: Kirigami.Units.gridUnit * 6.5
                highlighted: true
                icon.name: root.plasmoidItem.isRunning
                    ? "media-playback-pause-symbolic"
                    : "media-playback-start-symbolic"
                text: root.plasmoidItem.isRunning
                    ? i18n("Pause")
                    : (root.plasmoidItem.isPaused ? i18n("Resume") : i18n("Start"))
                onClicked: root.plasmoidItem.toggleTimer()
            }

            PlasmaComponents3.Button {
                icon.name: "media-skip-forward-symbolic"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Switch to next phase")
                onClicked: root.plasmoidItem.skipPhase()
            }
        }
    }

    footer: PlasmaExtras.PlasmoidHeading {
        leftPadding: Kirigami.Units.largeSpacing
        rightPadding: Kirigami.Units.largeSpacing

        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                source: "chronometer-symbolic"
                opacity: 0.7
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                font: Kirigami.Theme.smallFont
                opacity: 0.8
                elide: Text.ElideRight
                text: {
                    const count = Plasmoid.configuration.completedToday;
                    const mins = Plasmoid.configuration.focusedMinutesToday;
                    if (count === 0) {
                        return i18n("Today: No completed sessions yet");
                    }
                    return i18np("Today: %1 session (%2 focused)",
                                 "Today: %1 sessions (%2 focused)",
                                 count, root.formattedFocusedTotal(mins));
                }
            }
        }
    }
}
