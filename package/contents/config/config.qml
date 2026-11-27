import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "chronometer"
        source: "config/ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Notifications & Sounds")
        icon: "notifications"
        source: "config/ConfigNotifications.qml"
    }
}
