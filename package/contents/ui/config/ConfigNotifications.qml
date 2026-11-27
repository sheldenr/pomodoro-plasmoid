/*
 * SPDX-FileCopyrightText: 2026 Pomodoro Tracker Contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import QtMultimedia

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.notification

KCM.SimpleKCM {
    id: root

    property alias cfg_notificationsEnabled: notificationsCheck.checked
    property alias cfg_soundEnabled: soundCheck.checked
    property int cfg_soundVolume: 80
    onCfg_soundVolumeChanged: {
        if (Math.round(volumeSlider.value) !== cfg_soundVolume) {
            volumeSlider.value = cfg_soundVolume;
        }
    }
    property string cfg_focusSound: "/usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga"
    property string cfg_breakSound: "/usr/share/sounds/ocean/stereo/completion-success.oga"

    readonly property var presetSounds: [
        { label: i18n("Alarm Clock (Ocean)"), path: "/usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga" },
        { label: i18n("Completion Success (Ocean)"), path: "/usr/share/sounds/ocean/stereo/completion-success.oga" },
        { label: i18n("Bell (Ocean)"), path: "/usr/share/sounds/ocean/stereo/bell.oga" },
        { label: i18n("Message Highlight (Ocean)"), path: "/usr/share/sounds/ocean/stereo/message-highlight.oga" },
        { label: i18n("Alarm Clock (Freedesktop)"), path: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga" },
        { label: i18n("Complete Chime (Freedesktop)"), path: "/usr/share/sounds/freedesktop/stereo/complete.oga" },
        { label: i18n("Bell (Freedesktop)"), path: "/usr/share/sounds/freedesktop/stereo/bell.oga" }
    ]

    function previewSound(path) {
        const clean = (path || "").trim();
        if (!clean) {
            return;
        }
        const url = (clean.startsWith("file://") || clean.startsWith("qrc:/"))
            ? clean
            : ("file://" + clean);
        previewPlayer.playUrl(url);
    }

    function sendTestNotification() {
        const notif = testNotifComponent.createObject(root, {
            title: i18n("Pomodoro Tracker"),
            text: i18n("Test notification — alerts are working!")
        }) as Notification;
        if (notif) {
            notif.sendEvent();
        }
        if (soundCheck.checked) {
            previewSound(root.cfg_focusSound);
        }
    }

    function presetIndexForPath(path) {
        for (let i = 0; i < presetSounds.length; i++) {
            if (presetSounds[i].path === path) {
                return i;
            }
        }
        return presetSounds.length; // "Custom..."
    }

    MediaDevices {
        id: mediaDevices
    }

    AudioOutput {
        id: previewOutput
        device: mediaDevices.defaultAudioOutput
        volume: Math.max(0, Math.min(1, root.cfg_soundVolume / 100.0))
    }

    MediaPlayer {
        id: previewPlayer
        audioOutput: previewOutput
        property bool pendingPlay: false

        function playUrl(url) {
            stop();
            if (source.toString() === url && (mediaStatus === MediaPlayer.LoadedMedia
                    || mediaStatus === MediaPlayer.BufferedMedia
                    || mediaStatus === MediaPlayer.EndOfMedia)) {
                position = 0;
                pendingPlay = false;
                play();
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
            console.warn("Pomodoro sound preview error:", errorString);
        }
    }

    Component {
        id: testNotifComponent
        Notification {
            componentName: "plasma_workspace"
            eventId: "notification"
            iconName: "chronometer"
            urgency: Notification.NormalUrgency
            autoDelete: true
        }
    }

    FileDialog {
        id: focusFileDialog
        title: i18n("Choose Focus Finish Sound")
        nameFilters: [i18n("Audio files (*.oga *.ogg *.wav *.mp3 *.flac *.opus)"), i18n("All files (*)")]
        onAccepted: {
            const localPath = selectedFile.toString().replace(/^file:\/\//, "");
            root.cfg_focusSound = localPath;
        }
    }

    FileDialog {
        id: breakFileDialog
        title: i18n("Choose Break Finish Sound")
        nameFilters: [i18n("Audio files (*.oga *.ogg *.wav *.mp3 *.flac *.opus)"), i18n("All files (*)")]
        onAccepted: {
            const localPath = selectedFile.toString().replace(/^file:\/\//, "");
            root.cfg_breakSound = localPath;
        }
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Desktop notifications:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.CheckBox {
                id: notificationsCheck
                text: i18n("Show notification when focus or break finishes")
            }

            QQC2.Button {
                text: i18n("Test")
                icon.name: "notifications-symbolic"
                enabled: notificationsCheck.checked
                onClicked: root.sendTestNotification()
            }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Sound Alerts")
        }

        QQC2.CheckBox {
            id: soundCheck
            Kirigami.FormData.label: i18n("Completion sound:")
            text: i18n("Play sound when a timer finishes")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Volume:")
            enabled: soundCheck.checked
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: volumeSlider
                Layout.fillWidth: true
                Layout.minimumWidth: Kirigami.Units.gridUnit * 10
                from: 0
                to: 100
                stepSize: 5
                value: root.cfg_soundVolume
                onMoved: root.cfg_soundVolume = Math.round(value)
            }

            QQC2.Label {
                Layout.minimumWidth: Kirigami.Units.gridUnit * 3
                text: i18n("%1%", root.cfg_soundVolume)
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Focus complete sound:")
            enabled: soundCheck.checked
            spacing: Kirigami.Units.smallSpacing

            QQC2.ComboBox {
                id: focusSoundCombo
                Layout.fillWidth: true
                model: {
                    const items = root.presetSounds.map(s => s.label);
                    items.push(i18n("Custom file…"));
                    return items;
                }
                currentIndex: root.presetIndexForPath(root.cfg_focusSound)
                onActivated: index => {
                    if (index < root.presetSounds.length) {
                        root.cfg_focusSound = root.presetSounds[index].path;
                    } else {
                        focusFileDialog.open();
                    }
                }
            }

            QQC2.Button {
                icon.name: "document-open-symbolic"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Browse custom sound file")
                onClicked: focusFileDialog.open()
            }

            QQC2.Button {
                icon.name: "media-playback-start-symbolic"
                text: i18n("Test")
                onClicked: root.previewSound(root.cfg_focusSound)
            }
        }

        QQC2.Label {
            visible: soundCheck.checked && root.presetIndexForPath(root.cfg_focusSound) === root.presetSounds.length
            text: root.cfg_focusSound
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            elide: Text.ElideMiddle
            Layout.fillWidth: true
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Break complete sound:")
            enabled: soundCheck.checked
            spacing: Kirigami.Units.smallSpacing

            QQC2.ComboBox {
                id: breakSoundCombo
                Layout.fillWidth: true
                model: {
                    const items = root.presetSounds.map(s => s.label);
                    items.push(i18n("Custom file…"));
                    return items;
                }
                currentIndex: root.presetIndexForPath(root.cfg_breakSound)
                onActivated: index => {
                    if (index < root.presetSounds.length) {
                        root.cfg_breakSound = root.presetSounds[index].path;
                    } else {
                        breakFileDialog.open();
                    }
                }
            }

            QQC2.Button {
                icon.name: "document-open-symbolic"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Browse custom sound file")
                onClicked: breakFileDialog.open()
            }

            QQC2.Button {
                icon.name: "media-playback-start-symbolic"
                text: i18n("Test")
                onClicked: root.previewSound(root.cfg_breakSound)
            }
        }

        QQC2.Label {
            visible: soundCheck.checked && root.presetIndexForPath(root.cfg_breakSound) === root.presetSounds.length
            text: root.cfg_breakSound
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            elide: Text.ElideMiddle
            Layout.fillWidth: true
        }
    }
}
