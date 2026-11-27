/*
 * SPDX-FileCopyrightText: 2026 Pomodoro Tracker Contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia

import org.kde.kirigami as Kirigami
import org.kde.notification
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property bool inPanel: [
        PlasmaCore.Types.TopEdge,
        PlasmaCore.Types.RightEdge,
        PlasmaCore.Types.BottomEdge,
        PlasmaCore.Types.LeftEdge,
    ].includes(Plasmoid.location)

    // Phase values: "focus", "break"
    property string phase: "focus"
    property bool isRunning: false
    property int remainingSeconds: Math.max(1, Plasmoid.configuration.focusDuration) * 60
    property double targetEndMs: 0

    readonly property int totalSeconds: durationForPhase(phase) * 60
    readonly property bool isPaused: !isRunning && remainingSeconds < totalSeconds && remainingSeconds > 0
    readonly property real remainingFraction: totalSeconds > 0 ? Math.max(0, Math.min(1, remainingSeconds / totalSeconds)) : 0

    readonly property string formattedTime: formatSeconds(remainingSeconds)

    readonly property string phaseLabel: phase === "break" ? i18n("Break") : i18n("Focus")

    readonly property string statusLabel: {
        if (isRunning) {
            return phase === "break" ? i18n("On Break") : i18n("Focusing");
        }
        if (isPaused) {
            return i18n("Paused");
        }
        return i18n("Ready");
    }

    readonly property color phaseColor: phase === "break"
        ? Kirigami.Theme.positiveTextColor
        : Kirigami.Theme.highlightColor

    Plasmoid.icon: inPanel ? "chronometer-symbolic" : "chronometer"
    Plasmoid.status: (isRunning || isPaused) ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus

    toolTipMainText: (isRunning || isPaused)
        ? i18nc("Phase and remaining time", "%1 — %2", phaseLabel, formattedTime)
        : i18n("Pomodoro Tracker")
    toolTipSubText: {
        const completed = Plasmoid.configuration.completedToday;
        return i18np("%1 session today\nClick to open · Middle-click to start/pause",
                     "%1 sessions today\nClick to open · Middle-click to start/pause",
                     completed);
    }

    function durationForPhase(targetPhase) {
        if (targetPhase === "break") {
            return Math.max(1, Plasmoid.configuration.breakDuration);
        }
        return Math.max(1, Plasmoid.configuration.focusDuration);
    }

    function formatSeconds(secs) {
        const clamped = Math.max(0, Math.floor(secs));
        const minutes = Math.floor(clamped / 60);
        const seconds = clamped % 60;
        const mm = minutes < 10 ? "0" + minutes : String(minutes);
        const ss = seconds < 10 ? "0" + seconds : String(seconds);
        return mm + ":" + ss;
    }

    function todayDateString() {
        const now = new Date();
        const y = now.getFullYear();
        const m = String(now.getMonth() + 1).padStart(2, "0");
        const d = String(now.getDate()).padStart(2, "0");
        return y + "-" + m + "-" + d;
    }

    function syncDailyStats() {
        const today = todayDateString();
        if (Plasmoid.configuration.lastSessionDate !== today) {
            Plasmoid.configuration.completedToday = 0;
            Plasmoid.configuration.focusedMinutesToday = 0;
            Plasmoid.configuration.lastSessionDate = today;
        }
    }

    function startTimer() {
        syncDailyStats();
        if (remainingSeconds <= 0) {
            remainingSeconds = totalSeconds;
        }
        targetEndMs = Date.now() + (remainingSeconds * 1000);
        isRunning = true;
    }

    function pauseTimer() {
        if (!isRunning) {
            return;
        }
        const now = Date.now();
        remainingSeconds = Math.max(1, Math.ceil((targetEndMs - now) / 1000));
        isRunning = false;
    }

    function toggleTimer() {
        if (isRunning) {
            pauseTimer();
        } else {
            startTimer();
        }
    }

    function resetTimer() {
        isRunning = false;
        remainingSeconds = totalSeconds;
    }

    function selectPhase(newPhase) {
        isRunning = false;
        phase = newPhase;
        remainingSeconds = durationForPhase(newPhase) * 60;
    }

    function skipPhase() {
        selectPhase(phase === "focus" ? "break" : "focus");
    }

    function adjustMinutes(deltaMinutes) {
        const updated = Math.max(60, remainingSeconds + deltaMinutes * 60);
        remainingSeconds = updated;
        if (isRunning) {
            targetEndMs = Date.now() + (updated * 1000);
        }
    }

    function playSoundFile(soundPath) {
        if (!Plasmoid.configuration.soundEnabled) {
            return;
        }
        let sourcePath = (soundPath || "").trim();
        if (sourcePath.length === 0) {
            sourcePath = "/usr/share/sounds/freedesktop/stereo/complete.oga";
        }
        const url = (sourcePath.startsWith("file://") || sourcePath.startsWith("qrc:/"))
            ? sourcePath
            : ("file://" + sourcePath);
        soundPlayer.playUrl(url);
    }

    function sendCompletionNotification(finishedPhase, upcomingPhase, autoStarted) {
        if (!Plasmoid.configuration.notificationsEnabled) {
            return;
        }

        const nextDur = durationForPhase(upcomingPhase);
        let titleText = "";
        let bodyText = "";
        let actionLabel = "";

        if (finishedPhase === "focus") {
            const count = Plasmoid.configuration.completedToday;
            titleText = i18n("Focus session complete!");
            bodyText = autoStarted
                ? i18np("Completed %1 session today. Break started (%2 min).",
                        "Completed %1 sessions today. Break started (%2 min).",
                        count, nextDur)
                : i18np("Completed %1 session today. Take a %2 min break.",
                        "Completed %1 sessions today. Take a %2 min break.",
                        count, nextDur);
            actionLabel = autoStarted ? i18n("Pause Break") : i18n("Start Break");
        } else {
            titleText = i18n("Break finished!");
            bodyText = autoStarted
                ? i18n("Focus session started (%1 min).", nextDur)
                : i18n("Ready for a %1 min focus session.", nextDur);
            actionLabel = autoStarted ? i18n("Pause Focus") : i18n("Start Focus");
        }

        const notif = notificationComponent.createObject(root, {
            title: titleText,
            text: bodyText,
            actionText: actionLabel
        }) as Notification;
        if (notif) {
            notif.sendEvent();
        }
    }

    function completePhase() {
        syncDailyStats();

        const finishedPhase = phase;
        const upcomingPhase = finishedPhase === "focus" ? "break" : "focus";
        const shouldAutoStart = finishedPhase === "focus"
            ? Plasmoid.configuration.autoStartBreaks
            : Plasmoid.configuration.autoStartFocus;

        if (finishedPhase === "focus") {
            Plasmoid.configuration.completedToday += 1;
            Plasmoid.configuration.focusedMinutesToday += durationForPhase("focus");
            playSoundFile(Plasmoid.configuration.focusSound);
        } else {
            playSoundFile(Plasmoid.configuration.breakSound);
        }

        phase = upcomingPhase;
        remainingSeconds = durationForPhase(upcomingPhase) * 60;

        if (shouldAutoStart) {
            targetEndMs = Date.now() + (remainingSeconds * 1000);
            isRunning = true;
        } else {
            isRunning = false;
        }

        sendCompletionNotification(finishedPhase, upcomingPhase, shouldAutoStart);
    }

    Timer {
        id: countdownTimer
        interval: 250
        repeat: true
        running: root.isRunning
        onTriggered: {
            const diffMs = root.targetEndMs - Date.now();
            if (diffMs <= 0) {
                root.remainingSeconds = 0;
                root.completePhase();
            } else {
                const secs = Math.ceil(diffMs / 1000);
                if (secs !== root.remainingSeconds) {
                    root.remainingSeconds = secs;
                }
            }
        }
    }

    MediaDevices {
        id: mediaDevices
    }

    AudioOutput {
        id: audioOutput
        device: mediaDevices.defaultAudioOutput
        volume: Math.max(0, Math.min(1, Plasmoid.configuration.soundVolume / 100.0))
        muted: !Plasmoid.configuration.soundEnabled
    }

    MediaPlayer {
        id: soundPlayer
        audioOutput: audioOutput
        property bool pendingPlay: false

        function playUrl(url) {
            stop();
            if (source.toString() === url) {
                if (mediaStatus === MediaPlayer.LoadedMedia
                        || mediaStatus === MediaPlayer.BufferedMedia
                        || mediaStatus === MediaPlayer.EndOfMedia) {
                    position = 0;
                    pendingPlay = false;
                    play();
                } else if (mediaStatus === MediaPlayer.InvalidMedia || mediaStatus === MediaPlayer.NoMedia) {
                    pendingPlay = true;
                    source = "";
                    source = url;
                } else {
                    pendingPlay = true;
                }
            } else {
                pendingPlay = true;
                source = url;
            }
        }

        onMediaStatusChanged: {
            if (pendingPlay && (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia)) {
                pendingPlay = false;
                position = 0;
                play();
            }
        }

        onErrorOccurred: (error, errorString) => {
            pendingPlay = false;
            console.warn("Pomodoro sound playback error:", errorString);
            const fallback = "file:///usr/share/sounds/freedesktop/stereo/complete.oga";
            if (source.toString() !== fallback) {
                playUrl(fallback);
            }
        }
    }

    Component {
        id: notificationComponent

        Notification {
            id: notifObj
            property string actionText: i18n("Toggle")

            componentName: "plasma_workspace"
            eventId: "notification"
            iconName: "chronometer"
            urgency: Notification.NormalUrgency
            autoDelete: true

            defaultAction: NotificationAction {
                label: i18n("Open Pomodoro")
                onActivated: root.expanded = true
            }

            actions: [
                NotificationAction {
                    label: notifObj.actionText
                    onActivated: root.toggleTimer()
                }
            ]
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onFocusDurationChanged() {
            if (!root.isRunning && root.phase === "focus" && !root.isPaused) {
                root.remainingSeconds = root.durationForPhase("focus") * 60;
            }
        }
        function onBreakDurationChanged() {
            if (!root.isRunning && root.phase === "break" && !root.isPaused) {
                root.remainingSeconds = root.durationForPhase("break") * 60;
            }
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.isRunning ? i18n("Pause Timer") : i18n("Start Timer")
            icon.name: root.isRunning ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
            onTriggered: root.toggleTimer()
        },
        PlasmaCore.Action {
            text: i18n("Reset Timer")
            icon.name: "view-refresh-symbolic"
            enabled: root.isRunning || root.isPaused
            onTriggered: root.resetTimer()
        },
        PlasmaCore.Action {
            text: i18n("Switch Phase")
            icon.name: "media-skip-forward-symbolic"
            onTriggered: root.skipPhase()
        }
    ]

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
        Plasmoid.backgroundHints: root.inPanel ? PlasmaCore.Types.NoBackground : PlasmaCore.Types.DefaultBackground
    }

    Component.onCompleted: {
        syncDailyStats();
    }
}
