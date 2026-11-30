// SPDX-License-Identifier: GPL-3.0-or-later
// Control Center (Liquid Glass): a panel button whose popup gathers the everyday switches and sliders -
// network, Bluetooth, Do Not Disturb, dark mode, the playing media, screen brightness and volume.
// Pure QML on the modules Plasma's own widgets use, so nothing is compiled; the glass is the popup background
// of the Plasma theme.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as PlasmaSupport
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.private.battery as Battery
import org.kde.plasma.private.batterymonitor as Power
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root

    Plasmoid.icon: Plasmoid.configuration.icon.length > 0 ? Plasmoid.configuration.icon : "configure"
    toolTipMainText: "Centro de control"

    // the button: the widget's own two-switches icon unless the config names another one
    compactRepresentation: MouseArea {
        id: button
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        implicitWidth: vertical ? -1 : height
        implicitHeight: vertical ? width : -1
        Layout.minimumWidth: vertical ? -1 : height
        Layout.minimumHeight: vertical ? width : -1
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: "Centro de control"
        onClicked: root.toggle()
        Keys.onReturnPressed: root.toggle()
        Keys.onSpacePressed: root.toggle()

        readonly property bool own: Plasmoid.configuration.icon.length === 0
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height, Kirigami.Units.iconSizes.smallMedium)
            height: width
            source: button.own ? Qt.resolvedUrl("../icons/control-center.svg") : Plasmoid.configuration.icon
            isMask: button.own
            color: Kirigami.Theme.textColor
            active: button.containsMouse
            opacity: button.containsMouse || root.shown ? 1 : 0.9
        }
    }
    toolTipSubText: "Red, sonido, pantalla y energía"

    // one grid unit of the tile layout, and the gap between tiles
    readonly property int unit: Kirigami.Units.gridUnit * 4.4
    readonly property int gap: Kirigami.Units.largeSpacing

    function openSettings(module: string) {
        KCMUtils.KCMLauncher.openSystemSettings(module);
        root.hide();
    }

    property string appearanceError: ""
    PlasmaSupport.DataSource {
        id: appearance
        engine: "executable"
        property bool busy: false
        onNewData: (source, data) => {
            disconnectSource(source);
            busy = false;
            root.appearanceError = data["exit code"] === 0 ? "" : "No se pudo aplicar la apariencia";
        }
        function setDark(dark) {
            if (busy) {
                return;
            }
            busy = true;
            root.appearanceError = "";
            connectSource(dark ? "/usr/bin/plasma-apply-colorscheme MacTahoeLiquidKdeDark; /usr/bin/plasma-apply-desktoptheme MacTahoeLiquidKde-Dark" : "/usr/bin/plasma-apply-colorscheme MacTahoeLiquidKdeLight; /usr/bin/plasma-apply-desktoptheme MacTahoeLiquidKde-Light");
        }
    }

    readonly property bool shown: expanded
    function hide() {
        root.expanded = false;
    }
    function toggle() {
        root.expanded = !root.expanded;
    }

    PlasmaNM.AvailableDevices {
        id: netDevices
    }
    PlasmaNM.EnabledConnections {
        id: netEnabled
    }
    PlasmaNM.NetworkStatus {
        id: netStatus
    }
    PlasmaNM.Handler {
        id: netHandler
    }
    NotificationManager.Settings {
        id: notifications
    }
    Brightness.ScreenBrightnessControl {
        id: screens
    }
    Mpris.Mpris2Model {
        id: players
    }
    NotificationManager.Notifications {
        id: history
        limit: 40
        showExpired: true
        showDismissed: true
        showNotifications: true
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
    }

    // "" = the tiles, otherwise the name of the detail page on show
    property string page: ""
    onShownChanged: {
        if (root.shown) {
            root.now = new Date();
        } else {
            root.page = "";
        }
    }

    property date now: new Date()
    Timer {
        interval: Math.max(1, Math.min(2147483647, notifications.notificationsInhibitedUntil - root.now))
        running: root.shown && notifications.notificationsInhibitedUntil > root.now
        onTriggered: root.now = new Date()
    }

    fullRepresentation: contentComponent
    Component {
        id: contentComponent
        Item {
            id: full
            readonly property var sink: Volume.PreferredDevice.sink
            readonly property var player: players.currentPlayer
            readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
            // tiles are sized from the width the popup really gives, so they always fit it
            readonly property real unit: Math.floor((width - root.gap * 3) / 4)
            readonly property bool dnd: notifications.notificationsInhibitedUntil > root.now || notifications.notificationsInhibitedByApplication

            Layout.preferredWidth: root.unit * 4 + root.gap * 3
            Layout.preferredHeight: column.implicitHeight
            Layout.minimumWidth: Layout.preferredWidth
            Layout.minimumHeight: Layout.preferredHeight
            Layout.maximumWidth: Layout.preferredWidth
            Layout.maximumHeight: Layout.preferredHeight

            Battery.BatteryControlModel {
                id: battery
            }
            Power.PowerProfilesControl {
                id: power
            }
            DBus.Properties {
                id: night
                busType: DBus.BusType.Session
                service: "org.kde.KWin.NightLight"
                path: "/org/kde/KWin/NightLight"
                iface: "org.kde.KWin.NightLight"
            }

            function profileName(profile) {
                switch (profile) {
                case "power-saver":
                    return "Ahorro";
                case "balanced":
                    return "Equilibrado";
                case "performance":
                    return "Rendimiento";
                default:
                    return profile;
                }
            }

            BluetoothPage {
                anchors.fill: parent
                visible: root.page === "bluetooth"
                onBack: root.page = ""
                onSettingsRequested: root.openSettings("kcm_bluetooth")
            }
            NotificationsPage {
                anchors.fill: parent
                visible: root.page === "notifications"
                history: history
                onVisibleChanged: if (visible) {
                    history.lastRead = new Date();
                }
                onBack: root.page = ""
                onSettingsRequested: root.openSettings("kcm_notifications")
            }

            ColumnLayout {
                id: column
                anchors.fill: parent
                spacing: root.gap
                visible: root.page === ""

                // ---- switches on the left, the playing media on the right ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.gap

                    ColumnLayout {
                        spacing: root.gap

                        // Wi-Fi where there is a wireless card; otherwise the state of the wired network, which
                        // is shown, not switched: turning networking off from a tile is too easy to do by accident
                        ToggleTile {
                            Layout.preferredWidth: full.unit * 2 + root.gap
                            Layout.preferredHeight: full.unit
                            objectName: "wifi"
                            readonly property bool wifi: netDevices.wirelessDeviceAvailable
                            iconName: wifi ? (netEnabled.wirelessEnabled ? "network-wireless-symbolic" : "network-wireless-disconnected-symbolic") : "network-wired-symbolic"
                            title: wifi ? i18n("Wi-Fi") : i18n("Red")
                            on: wifi ? netEnabled.wirelessEnabled : netStatus.activeConnections.length > 0
                            status: {
                                if (wifi && !netEnabled.wirelessEnabled) {
                                    return i18n("Desactivado");
                                }
                                const active = netStatus.activeConnections;
                                return active.length > 0 ? active : i18n("Sin conexión");
                            }
                            enabled: !wifi || (netEnabled.wirelessHwEnabled && !PlasmaNM.Configuration.airplaneModeEnabled)
                            onClicked: wifi ? netHandler.enableWireless(!netEnabled.wirelessEnabled) : root.openSettings("kcm_networkmanagement")
                        }

                        RowLayout {
                            spacing: root.gap

                            ToggleTile {
                                Layout.preferredWidth: full.unit
                                Layout.preferredHeight: full.unit
                                objectName: "bluetooth"
                                iconName: on ? "network-bluetooth-activated-symbolic" : "network-bluetooth-symbolic"
                                title: i18n("Bluetooth")
                                on: BluezQt.Manager.bluetoothOperational && !BluezQt.Manager.bluetoothBlocked
                                status: !enabled ? i18n("Sin adaptador") : (on ? i18np("%1 device connected", "%1 devices connected", BluezQt.Manager.connectedDevices.length) : i18n("Desactivado"))
                                // the knob switches Bluetooth; the rest of the tile opens the switch and paired devices
                                splitKnob: BluezQt.Manager.adapters.length > 0
                                enabled: !PlasmaNM.Configuration.airplaneModeEnabled
                                onKnobClicked: BluezQt.Manager.bluetoothBlocked = !BluezQt.Manager.bluetoothBlocked
                                onClicked: root.page = "bluetooth"
                            }

                            ToggleTile {
                                Layout.preferredWidth: full.unit
                                Layout.preferredHeight: full.unit
                                objectName: "dark"
                                iconName: "weather-clear-night-symbolic"
                                title: i18n("Modo oscuro")
                                on: Kirigami.Theme.textColor.hslLightness > 0.5
                                status: root.appearanceError || (on ? "Activado" : "Desactivado")
                                enabled: !appearance.busy
                                onClicked: appearance.setDark(!on)
                            }
                        }
                    }

                    Tile {
                        id: media
                        Layout.preferredWidth: full.unit * 2 + root.gap
                        Layout.preferredHeight: full.unit * 2 + root.gap
                        radius: Kirigami.Units.gridUnit * 1.4

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Kirigami.Units.largeSpacing * 1.5
                            spacing: Kirigami.Units.smallSpacing

                            Rectangle {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 3
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                                radius: Kirigami.Units.gridUnit * 0.6
                                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10)
                                clip: true
                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: Kirigami.Units.iconSizes.smallMedium
                                    height: width
                                    source: "folder-music-symbolic"
                                    isMask: true
                                    color: Kirigami.Theme.textColor
                                    visible: cover.status !== Image.Ready
                                }
                                Image {
                                    id: cover
                                    anchors.fill: parent
                                    source: full.player?.artUrl ?? ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize: Qt.size(128, 128)
                                }
                            }
                            Item {
                                Layout.fillHeight: true
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: full.player ? (full.player.track || full.player.identity) : i18n("Sin reproducción")
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: full.player?.artist ?? ""
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                MediaButton {
                                    objectName: "media-back"
                                    iconName: "media-skip-backward-symbolic"
                                    text: i18n("Pista anterior")
                                    enabled: !!full.player && full.player.canGoPrevious
                                    onClicked: full.player.Previous()
                                }
                                MediaButton {
                                    objectName: "media-play"
                                    iconName: full.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                                    text: full.playing ? i18n("Pause") : i18n("Reproducir")
                                    enabled: !!full.player && (full.playing ? full.player.canPause : full.player.canPlay)
                                    onClicked: full.player.PlayPause()
                                }
                                MediaButton {
                                    iconName: "media-skip-forward-symbolic"
                                    text: i18n("Pista siguiente")
                                    enabled: !!full.player && full.player.canGoNext
                                    onClicked: full.player.Next()
                                }
                            }
                        }
                    }
                }

                // ---- Do Not Disturb, and the way into the full settings ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.gap

                    ToggleTile {
                        Layout.preferredWidth: full.unit * 2 + root.gap
                        Layout.preferredHeight: full.unit
                        objectName: "dnd"
                        iconName: "notifications-disabled-symbolic"
                        title: i18n("No molestar")
                        on: full.dnd
                        status: notifications.notificationsInhibitedByApplication ? i18n("Definido por una aplicación") : on ? i18n("Hasta %1", Qt.formatTime(notifications.notificationsInhibitedUntil, Qt.locale().timeFormat(Locale.ShortFormat))) : i18n("Desactivado")
                        enabled: !notifications.notificationsInhibitedByApplication
                        onClicked: {
                            // one hour, like the button of Plasma's own notifications widget
                            notifications.notificationsInhibitedUntil = on ? new Date(0) : new Date(Date.now() + 3600000);
                            notifications.save();
                            root.now = new Date();
                        }
                    }
                    ToggleTile {
                        Layout.preferredWidth: full.unit
                        Layout.preferredHeight: full.unit
                        iconName: "notifications-symbolic"
                        title: i18n("Notificaciones")
                        on: history.unreadNotificationsCount > 0
                        status: history.count === 0 ? i18n("Ninguna") : i18np("%1 notification", "%1 notifications", history.count)
                        onClicked: root.page = "notifications"
                    }
                    ToggleTile {
                        Layout.preferredWidth: full.unit
                        Layout.preferredHeight: full.unit
                        iconName: "configure-symbolic"
                        title: i18n("Preferencias")
                        onClicked: root.openSettings("")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.gap

                    ToggleTile {
                        objectName: "airplane"
                        Layout.preferredWidth: full.unit * 2 + root.gap
                        Layout.preferredHeight: full.unit
                        iconName: "network-flightmode-symbolic"
                        title: "Modo avión"
                        on: PlasmaNM.Configuration.airplaneModeEnabled
                        status: on ? "Activado" : "Desactivado"
                        enabled: netDevices.wirelessDeviceAvailable || netDevices.modemDeviceAvailable
                        onClicked: {
                            const requested = !on;
                            netHandler.enableAirplaneMode(requested);
                            PlasmaNM.Configuration.airplaneModeEnabled = requested;
                        }
                    }

                    ToggleTile {
                        objectName: "night"
                        Layout.preferredWidth: full.unit * 2 + root.gap
                        Layout.preferredHeight: full.unit
                        iconName: "redshift-status-on-symbolic"
                        title: "Luz nocturna"
                        on: Boolean(night.properties.enabled && !night.properties.inhibited)
                        status: !night.properties.enabled ? "Configurar" : night.properties.inhibited ? "En pausa" : "Según horario"
                        enabled: Boolean(night.properties.available) && (!night.properties.inhibited || Brightness.NightLightInhibitor.inhibited)
                        onClicked: {
                            if (night.properties.enabled) {
                                Brightness.NightLightInhibitor.toggleInhibition();
                            } else {
                                root.openSettings("kcm_nightlight");
                            }
                        }
                    }
                }

                Tile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: energy.implicitHeight + Kirigami.Units.largeSpacing * 3
                    visible: battery.hasCumulative || power.profiles.length > 0
                    ColumnLayout {
                        id: energy
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing * 1.5
                        PlasmaComponents.Label {
                            objectName: "battery"
                            visible: battery.hasCumulative
                            text: "Batería · %1 % · %2".arg(battery.percent).arg(battery.pluggedIn ? "Con corriente" : "En batería")
                            font.weight: Font.DemiBold
                        }
                        RowLayout {
                            visible: power.profiles.length > 0
                            Repeater {
                                model: power.profiles
                                PlasmaComponents.Button {
                                    id: profile
                                    required property string modelData
                                    objectName: "profile-" + modelData
                                    text: full.profileName(modelData)
                                    highlighted: power.activeProfile === modelData
                                    Accessible.description: highlighted ? "Perfil activo" : ""
                                    enabled: modelData !== "performance" || power.inhibitionReason.length === 0
                                    onClicked: power.setProfile(modelData)
                                }
                            }
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: power.profileError
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                    }
                }

                // ---- display brightness, one bar per screen that can be dimmed ----
                Tile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: displayColumn.implicitHeight + Kirigami.Units.largeSpacing * 3
                    visible: screens.isBrightnessAvailable
                    radius: Kirigami.Units.gridUnit * 1.4

                    ColumnLayout {
                        id: displayColumn
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing * 1.5
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents.Label {
                            text: i18n("Pantalla")
                            font.weight: Font.DemiBold
                        }
                        Repeater {
                            id: displayRepeater
                            model: screens.displays
                            ColumnLayout {
                                id: display
                                required property var model
                                Layout.fillWidth: true
                                spacing: 2
                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    visible: displayRepeater.count > 1
                                    text: display.model.label || display.model.displayName
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }
                                SlideBar {
                                    Layout.fillWidth: true
                                    objectName: "brightness"
                                    iconName: "brightness-high-symbolic"
                                    from: 0
                                    to: display.model.maxBrightness
                                    value: display.model.brightness
                                    Accessible.name: i18n("Brillo de %1", display.model.label || display.model.displayName)
                                    onMoved: value => screens.setBrightness(display.model.displayName, Math.round(value))
                                }
                            }
                        }
                    }
                }

                // ---- volume of the output in use ----
                Tile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: soundColumn.implicitHeight + Kirigami.Units.largeSpacing * 3
                    radius: Kirigami.Units.gridUnit * 1.4

                    ColumnLayout {
                        id: soundColumn
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing * 1.5
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents.Label {
                            text: i18n("Sonido")
                            font.weight: Font.DemiBold
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing
                            SlideBar {
                                Layout.fillWidth: true
                                objectName: "volume"
                                enabled: !!full.sink
                                iconName: !full.sink || full.sink.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                                from: 0
                                to: Volume.PulseAudio.NormalVolume
                                value: full.sink && !full.sink.muted ? full.sink.volume : 0
                                Accessible.name: i18n("Volumen")
                                onMoved: value => {
                                    full.sink.volume = Math.round(value);
                                    full.sink.muted = value <= 0;
                                }
                            }
                            Knob {
                                id: micKnob
                                readonly property var source: Volume.PreferredDevice.source
                                width: Kirigami.Units.gridUnit * 1.5
                                visible: !!source
                                iconName: on ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"
                                on: !!source && source.muted
                                pressed: micArea.pressed
                                Accessible.role: Accessible.Button
                                Accessible.name: i18n("Silenciar micrófono")
                                MouseArea {
                                    id: micArea
                                    anchors.fill: parent
                                    onClicked: micKnob.source.muted = !micKnob.source.muted
                                }
                            }
                            Knob {
                                width: Kirigami.Units.gridUnit * 1.5
                                iconName: "audio-volume-muted-symbolic"
                                on: !!full.sink && full.sink.muted
                                pressed: muteArea.pressed
                                opacity: full.sink ? 1 : 0.45
                                Accessible.role: Accessible.Button
                                Accessible.name: i18n("Silenciar")
                                MouseArea {
                                    id: muteArea
                                    anchors.fill: parent
                                    enabled: !!full.sink
                                    onClicked: full.sink.muted = !full.sink.muted
                                }
                            }
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: full.sink ? full.sink.description : i18n("Sin salida de audio")
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }
    }

    component MediaButton: Item {
        id: mediaButton
        property string iconName
        property string text
        signal clicked
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.8
        opacity: enabled ? 1 : 0.35
        Accessible.role: Accessible.Button
        Accessible.name: text
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: mediaButton.iconName
            isMask: true
            color: Kirigami.Theme.textColor
            scale: mediaArea.pressed ? 0.85 : 1
            Behavior on scale {
                NumberAnimation {
                    duration: Kirigami.Units.shortDuration
                }
            }
        }
        MouseArea {
            id: mediaArea
            anchors.fill: parent
            onClicked: mediaButton.clicked()
        }
    }
}
