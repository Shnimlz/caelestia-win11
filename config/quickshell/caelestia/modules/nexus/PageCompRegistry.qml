pragma Singleton

import QtQuick
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.pages
import qs.modules.nexus.pages.accessibility
import qs.modules.nexus.pages.accounts
import qs.modules.nexus.pages.apps
import qs.modules.nexus.pages.audio
import qs.modules.nexus.pages.bluetooth
import qs.modules.nexus.pages.devices
import qs.modules.nexus.pages.gaming
import qs.modules.nexus.pages.network
import qs.modules.nexus.pages.panels
import qs.modules.nexus.pages.panels.taskbar
import qs.modules.nexus.pages.personalization
import qs.modules.nexus.pages.privacy
import qs.modules.nexus.pages.services
import qs.modules.nexus.pages.system
import qs.modules.nexus.pages.time
import qs.modules.nexus.pages.updates
import qs.modules.nexus.pages.wallandstyle

// Qué componente pinta cada sección (`PageRegistry.pages`) y cada subpágina (`PageRegistry.subs`)
Singleton {
    id: root

    readonly property var roots: ({
            "home": c_root_home,
            "system": c_root_system,
            "devices": c_root_devices,
            "network": c_root_network,
            "wallpaper": c_root_wallpaper,
            "apps": c_root_apps,
            "accounts": c_root_accounts,
            "language": c_root_language,
            "gaming": c_root_gaming,
            "accessibility": c_root_accessibility,
            "privacy": c_root_privacy,
            "updates": c_root_updates
        })
    readonly property var subs: ({
            "pantalla": c_pantalla,
            "pantalla.noche": c_pantalla_noche,
            "sonido": c_sonido,
            "sonido.apps": c_sonido_apps,
            "notificaciones": c_notificaciones,
            "energia": c_energia,
            "almacenamiento": c_almacenamiento,
            "multitarea": c_multitarea,
            "activacion": c_activacion,
            "problemas": c_problemas,
            "recuperacion": c_recuperacion,
            "portapapeles": c_portapapeles,
            "servicios": c_servicios,
            "acerca": c_acerca,
            "eventos": c_eventos,
            "bt.info": c_bt_info,
            "bt.vincular": c_bt_vincular,
            "raton": c_raton,
            "dispositivos": c_dispositivos,
            "impresoras": c_impresoras,
            "red.wifi": c_red_wifi,
            "red.ethernet": c_red_ethernet,
            "red.agregar": c_red_agregar,
            "red.detalle": c_red_detalle,
            "red.todas": c_red_todas,
            "red.guardadas": c_red_guardadas,
            "red.vpn": c_red_vpn,
            "red.vpn.editar": c_red_vpn_editar,
            "red.estado": c_red_estado,
            "red.proxy": c_red_proxy,
            "red.conexiones": c_red_conexiones,
            "red.diagnostico": c_red_diagnostico,
            "fondo": c_fondo,
            "fondos": c_fondos,
            "fondos.categoria": c_fondos_categoria,
            "colores": c_colores,
            "temas": c_temas,
            "fuentes": c_fuentes,
            "fuentes.detalle": c_fuentes_detalle,
            "bloqueo": c_bloqueo,
            "panel.dashboard": c_panel_dashboard,
            "panel.barra": c_panel_barra,
            "panel.inicio": c_panel_inicio,
            "panel.lateral": c_panel_lateral,
            "panel.utilidades": c_panel_utilidades,
            "panel.osd": c_panel_osd,
            "barra.areas": c_barra_areas,
            "barra.ventana": c_barra_ventana,
            "barra.bandeja": c_barra_bandeja,
            "barra.iconos": c_barra_iconos,
            "barra.reloj": c_barra_reloj,
            "apps.instaladas": c_apps_instaladas,
            "apps.info": c_apps_info,
            "apps.predeterminadas": c_apps_predeterminadas,
            "apps.inicio": c_apps_inicio,
            "plugins": c_plugins,
            "plugins.detalle": c_plugins_detalle,
            "cuenta.info": c_cuenta_info,
            "cuenta.acceso": c_cuenta_acceso,
            "cuenta.usuarios": c_cuenta_usuarios,
            "hora.fecha": c_hora_fecha,
            "hora.region": c_hora_region,
            "hora.teclado": c_hora_teclado,
            "juego.modo": c_juego_modo,
            "juego.capturas": c_juego_capturas,
            "acc.texto": c_acc_texto,
            "acc.efectos": c_acc_efectos,
            "acc.puntero": c_acc_puntero,
            "acc.filtros": c_acc_filtros,
            "seg.linux": c_seg_linux,
            "seg.micro": c_seg_micro,
            "seg.camara": c_seg_camara,
            "act.historial": c_act_historial,
            "act.avanzadas": c_act_avanzadas,
            "act.firmware": c_act_firmware,
            "seg.cortafuegos": c_seg_cortafuegos,
            "juego.grafica": c_juego_grafica,
            "seg.ssh": c_seg_ssh,
            "act.pacnew": c_act_pacnew,
            "act.puntos": c_act_puntos,
            "act.versiones": c_act_versiones,
            "apps.windows": c_apps_windows,
            "apps.recomendadas": c_apps_recomendadas,
            "ext.0": c_ext_0,
            "ext.1": c_ext_1,
            "ext.2": c_ext_2,
            "ext.3": c_ext_3
        })

    readonly property Component c_root_home: Component {
        HomePage {}
    }
    readonly property Component c_root_system: Component {
        SystemPage {}
    }
    readonly property Component c_root_devices: Component {
        BluetoothPage {}
    }
    readonly property Component c_root_network: Component {
        NetworkPage {}
    }
    readonly property Component c_root_wallpaper: Component {
        PersonalizationPage {}
    }
    readonly property Component c_root_apps: Component {
        AppsPage {}
    }
    readonly property Component c_root_accounts: Component {
        AccountsPage {}
    }
    readonly property Component c_root_language: Component {
        TimePage {}
    }
    readonly property Component c_root_gaming: Component {
        GamingPage {}
    }
    readonly property Component c_root_accessibility: Component {
        AccessibilityPage {}
    }
    readonly property Component c_root_privacy: Component {
        PrivacyPage {}
    }
    readonly property Component c_root_updates: Component {
        UpdatesPage {}
    }
    readonly property Component c_pantalla: Component {
        DisplayPage {}
    }
    readonly property Component c_pantalla_noche: Component {
        NightLightPage {}
    }
    readonly property Component c_sonido: Component {
        SoundPage {}
    }
    readonly property Component c_sonido_apps: Component {
        AppVolumes {}
    }
    readonly property Component c_notificaciones: Component {
        NotificationsPage {}
    }
    readonly property Component c_energia: Component {
        PowerPage {}
    }
    readonly property Component c_almacenamiento: Component {
        StoragePage {}
    }
    readonly property Component c_multitarea: Component {
        MultitaskPage {}
    }
    readonly property Component c_activacion: Component {
        ActivationPage {}
    }
    readonly property Component c_problemas: Component {
        TroubleshootPage {}
    }
    readonly property Component c_recuperacion: Component {
        RecoveryPage {}
    }
    readonly property Component c_portapapeles: Component {
        ClipboardPage {}
    }
    readonly property Component c_servicios: Component {
        ServicesPage {}
    }
    readonly property Component c_acerca: Component {
        AboutPage {}
    }
    readonly property Component c_bt_info: Component {
        BtDeviceInfo {}
    }
    readonly property Component c_bt_vincular: Component {
        BluetoothPairing {}
    }
    readonly property Component c_raton: Component {
        MousePage {}
    }
    readonly property Component c_red_wifi: Component {
        WifiPage {}
    }
    readonly property Component c_red_ethernet: Component {
        EthernetDetailPage {}
    }
    readonly property Component c_red_agregar: Component {
        AddNetworkPage {}
    }
    readonly property Component c_red_detalle: Component {
        NetworkDetailPage {}
    }
    readonly property Component c_red_todas: Component {
        AllNetworksPage {}
    }
    readonly property Component c_red_guardadas: Component {
        SavedNetworksPage {}
    }
    readonly property Component c_red_vpn: Component {
        VpnPage {}
    }
    readonly property Component c_red_vpn_editar: Component {
        AddVpnPage {}
    }
    readonly property Component c_red_diagnostico: Component {
        DiagnosePage {}
    }
    readonly property Component c_red_conexiones: Component {
        ConnectionsPage {}
    }
    readonly property Component c_red_proxy: Component {
        ProxyPage {}
    }
    readonly property Component c_impresoras: Component {
        PrintersPage {}
    }
    readonly property Component c_dispositivos: Component {
        HardwarePage {}
    }
    readonly property Component c_fuentes_detalle: Component {
        FontPage {}
    }
    readonly property Component c_eventos: Component {
        EventsPage {}
    }
    readonly property Component c_red_estado: Component {
        NetStatusPage {}
    }
    readonly property Component c_fondo: Component {
        BackgroundPage {}
    }
    readonly property Component c_fondos: Component {
        WallpaperSelect {}
    }
    readonly property Component c_fondos_categoria: Component {
        WallpaperCategory {}
    }
    readonly property Component c_colores: Component {
        ColoursPage {}
    }
    readonly property Component c_temas: Component {
        ThemesPage {}
    }
    readonly property Component c_fuentes: Component {
        FontsPage {}
    }
    readonly property Component c_bloqueo: Component {
        LockPage {}
    }
    readonly property Component c_panel_dashboard: Component {
        DashboardPanel {}
    }
    readonly property Component c_panel_barra: Component {
        TaskbarPanel {}
    }
    readonly property Component c_panel_inicio: Component {
        LauncherPanel {}
    }
    readonly property Component c_panel_lateral: Component {
        SidebarPanel {}
    }
    readonly property Component c_panel_utilidades: Component {
        UtilitiesPanel {}
    }
    readonly property Component c_panel_osd: Component {
        OsdPanel {}
    }
    readonly property Component c_barra_areas: Component {
        BarWorkspaces {}
    }
    readonly property Component c_barra_ventana: Component {
        BarActiveWindow {}
    }
    readonly property Component c_barra_bandeja: Component {
        BarTray {}
    }
    readonly property Component c_barra_iconos: Component {
        BarStatusIcons {}
    }
    readonly property Component c_barra_reloj: Component {
        BarClock {}
    }
    readonly property Component c_apps_instaladas: Component {
        InstalledApps {}
    }
    readonly property Component c_apps_info: Component {
        AppInfo {}
    }
    readonly property Component c_apps_predeterminadas: Component {
        DefaultApps {}
    }
    readonly property Component c_apps_inicio: Component {
        StartupApps {}
    }
    readonly property Component c_plugins: Component {
        PluginsPage {}
    }
    readonly property Component c_plugins_detalle: Component {
        PluginDetailPage {}
    }
    readonly property Component c_cuenta_info: Component {
        InfoPage {}
    }
    readonly property Component c_cuenta_acceso: Component {
        SignInPage {}
    }
    readonly property Component c_cuenta_usuarios: Component {
        UsersPage {}
    }
    readonly property Component c_hora_fecha: Component {
        DatePage {}
    }
    readonly property Component c_hora_region: Component {
        RegionPage {}
    }
    readonly property Component c_hora_teclado: Component {
        TypingPage {}
    }
    readonly property Component c_juego_modo: Component {
        GameModePage {}
    }
    readonly property Component c_juego_capturas: Component {
        CapturesPage {}
    }
    readonly property Component c_acc_texto: Component {
        TextPage {}
    }
    readonly property Component c_acc_efectos: Component {
        EffectsPage {}
    }
    readonly property Component c_acc_puntero: Component {
        PointerPage {}
    }
    readonly property Component c_acc_filtros: Component {
        FiltersPage {}
    }
    readonly property Component c_seg_linux: Component {
        SecurityPage {}
    }
    readonly property Component c_seg_micro: Component {
        MicPage {}
    }
    readonly property Component c_seg_camara: Component {
        CameraPage {}
    }
    readonly property Component c_act_historial: Component {
        HistoryPage {}
    }
    readonly property Component c_act_avanzadas: Component {
        AdvancedPage {}
    }
    readonly property Component c_juego_grafica: Component {
        GpuPage {}
    }
    readonly property Component c_seg_cortafuegos: Component {
        FirewallPage {}
    }
    readonly property Component c_seg_ssh: Component {
        SshPage {}
    }
    readonly property Component c_act_firmware: Component {
        FirmwarePage {}
    }
    readonly property Component c_act_pacnew: Component {
        PacnewPage {}
    }
    readonly property Component c_act_puntos: Component {
        RestorePage {}
    }
    readonly property Component c_act_versiones: Component {
        VersionsPage {}
    }
    readonly property Component c_apps_windows: Component {
        WindowsPage {}
    }
    readonly property Component c_apps_recomendadas: Component {
        RecommendedPage {}
    }
    readonly property Component c_ext_0: Component {
        PluginSubPage {
            page: "wallpaper"
            slot: 0
        }
    }
    readonly property Component c_ext_1: Component {
        PluginSubPage {
            page: "wallpaper"
            slot: 1
        }
    }
    readonly property Component c_ext_2: Component {
        PluginSubPage {
            page: "wallpaper"
            slot: 2
        }
    }
    readonly property Component c_ext_3: Component {
        PluginSubPage {
            page: "wallpaper"
            slot: 3
        }
    }
}
