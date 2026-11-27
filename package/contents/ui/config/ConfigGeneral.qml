/*
 * SPDX-FileCopyrightText: 2026 Pomodoro Tracker Contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: root

    property alias cfg_focusDuration: focusSpin.value
    property alias cfg_breakDuration: breakSpin.value
    property alias cfg_autoStartBreaks: autoStartBreakCheck.checked
    property alias cfg_autoStartFocus: autoStartFocusCheck.checked
    property alias cfg_showPanelTimer: showPanelTimerCheck.checked
    property alias cfg_showProgressRingOnIcon: showProgressRingCheck.checked

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: focusSpin
            Kirigami.FormData.label: i18n("Focus duration (minutes):")
            from: 1
            to: 120
            editable: true
        }

        QQC2.SpinBox {
            id: breakSpin
            Kirigami.FormData.label: i18n("Break duration (minutes):")
            from: 1
            to: 60
            editable: true
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Automation")
        }

        QQC2.CheckBox {
            id: autoStartBreakCheck
            text: i18n("Automatically start break when focus ends")
        }

        QQC2.CheckBox {
            id: autoStartFocusCheck
            text: i18n("Automatically start focus when break ends")
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Panel Icon")
        }

        QQC2.CheckBox {
            id: showProgressRingCheck
            text: i18n("Show progress ring around panel icon")
        }

        QQC2.CheckBox {
            id: showPanelTimerCheck
            text: i18n("Show countdown text beside panel icon")
        }
    }
}
