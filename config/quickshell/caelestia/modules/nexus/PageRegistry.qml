pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Secciones, subpáginas y buscador de Configuración
Singleton {
    id: root

    readonly property list<var> pages: [
        { id: "home", label: L10n.t("Inicio"), icon: "home" },
        { id: "system", label: L10n.t("Sistema"), icon: "system" },
        { id: "devices", label: L10n.t("Bluetooth y dispositivos"), icon: "devices" },
        { id: "network", label: L10n.t("Red e Internet"), icon: "network" },
        { id: "wallpaper", label: L10n.t("Personalización"), icon: "personalization" },
        { id: "apps", label: L10n.t("Aplicaciones"), icon: "apps" },
        { id: "accounts", label: L10n.t("Cuentas"), icon: "accounts" },
        { id: "language", label: L10n.t("Hora e idioma"), icon: "time" },
        { id: "gaming", label: L10n.t("Juegos"), icon: "gaming" },
        { id: "accessibility", label: L10n.t("Accesibilidad"), icon: "accessibility" },
        { id: "privacy", label: L10n.t("Privacidad y seguridad"), icon: "privacy" },
        { id: "updates", label: "Linux Update", icon: "updates" }
    ]

    // clave de subpágina → título de la miga
    readonly property var subs: ({
            "pantalla": L10n.t("Pantalla"),
            "pantalla.noche": L10n.t("Luz nocturna"),
            "sonido": L10n.t("Sonido"),
            "sonido.apps": L10n.t("Mezclador de volumen"),
            "notificaciones": L10n.t("Notificaciones"),
            "energia": L10n.t("Energía"),
            "almacenamiento": L10n.t("Almacenamiento"),
            "multitarea": L10n.t("Multitarea"),
            "activacion": L10n.t("Activación"),
            "problemas": L10n.t("Solucionar problemas"),
            "recuperacion": L10n.t("Recuperación"),
            "portapapeles": L10n.t("Portapapeles"),
            "servicios": L10n.t("Servicios del shell"),
            "acerca": L10n.t("Acerca de"),
            "eventos": L10n.t("Visor de eventos"),
            "bt.info": L10n.t("Dispositivo"),
            "bt.vincular": L10n.t("Agregar dispositivo"),
            "raton": L10n.t("Mouse"),
            "impresoras": L10n.t("Impresoras y escáneres"),
            "dispositivos": L10n.t("Administrador de dispositivos"),
            "red.wifi": "Wi-Fi",
            "red.ethernet": L10n.t("Ethernet"),
            "red.agregar": L10n.t("Agregar red"),
            "red.detalle": L10n.t("Propiedades"),
            "red.todas": L10n.t("Todas las redes"),
            "red.guardadas": L10n.t("Administrar redes conocidas"),
            "red.vpn": "VPN",
            "red.vpn.editar": L10n.t("Proveedor de VPN"),
            "red.estado": L10n.t("Configuración de red avanzada"),
            "red.diagnostico": L10n.t("Diagnóstico de red"),
            "red.conexiones": L10n.t("Conexiones activas"),
            "red.proxy": "Proxy",
            "fondo": L10n.t("Fondo"),
            "fondos": L10n.t("Elegir una foto"),
            "fondos.categoria": L10n.t("Categoría"),
            "colores": L10n.t("Colores"),
            "temas": L10n.t("Temas"),
            "fuentes": L10n.t("Fuentes"),
            "fuentes.detalle": L10n.t("Fuente"),
            "bloqueo": L10n.t("Pantalla de bloqueo"),
            "ext.0": L10n.t("Extensión"),
            "ext.1": L10n.t("Extensión"),
            "ext.2": L10n.t("Extensión"),
            "ext.3": L10n.t("Extensión"),
            "panel.dashboard": L10n.t("Panel superior"),
            "panel.barra": L10n.t("Barra de tareas"),
            "panel.inicio": L10n.t("Inicio"),
            "panel.lateral": L10n.t("Barra lateral"),
            "panel.utilidades": L10n.t("Configuración rápida"),
            "panel.osd": L10n.t("Indicadores en pantalla"),
            "barra.areas": L10n.t("Áreas de trabajo"),
            "barra.ventana": L10n.t("Ventana activa"),
            "barra.bandeja": L10n.t("Bandeja del sistema"),
            "barra.iconos": L10n.t("Iconos de estado"),
            "barra.reloj": L10n.t("Reloj"),
            "apps.instaladas": L10n.t("Aplicaciones instaladas"),
            "apps.info": L10n.t("Información de la aplicación"),
            "apps.predeterminadas": L10n.t("Aplicaciones predeterminadas"),
            "apps.inicio": L10n.t("Inicio de sesión"),
            "apps.windows": L10n.t("Programas de Windows"),
            "apps.recomendadas": L10n.t("Aplicaciones recomendadas"),
            "plugins": L10n.t("Extensiones del shell"),
            "plugins.detalle": L10n.t("Extensión"),
            "cuenta.info": L10n.t("Tu información"),
            "cuenta.acceso": L10n.t("Opciones de inicio de sesión"),
            "cuenta.usuarios": L10n.t("Otros usuarios"),
            "hora.fecha": L10n.t("Fecha y hora"),
            "hora.region": L10n.t("Idioma y región"),
            "hora.teclado": L10n.t("Escritura"),
            "juego.modo": L10n.t("Modo de juego"),
            "juego.grafica": L10n.t("Tarjeta gráfica"),
            "juego.capturas": L10n.t("Capturas"),
            "acc.texto": L10n.t("Tamaño del texto"),
            "acc.efectos": L10n.t("Efectos visuales"),
            "acc.puntero": L10n.t("Puntero del mouse"),
            "acc.filtros": L10n.t("Filtros de color"),
            "seg.linux": L10n.t("Seguridad de Linux"),
            "seg.cortafuegos": L10n.t("Cortafuegos"),
            "seg.ssh": L10n.t("Acceso remoto (SSH)"),
            "seg.micro": L10n.t("Micrófono"),
            "seg.camara": L10n.t("Cámara"),
            "act.historial": L10n.t("Historial de actualizaciones"),
            "act.avanzadas": L10n.t("Opciones avanzadas"),
            "act.firmware": L10n.t("Actualizaciones de firmware"),
            "act.pacnew": L10n.t("Archivos de configuración nuevos"),
            "act.puntos": L10n.t("Puntos de restauración"),
            "act.versiones": L10n.t("Revertir una actualización")
        })

    // Identificadores del Nexus original (los usan los atajos, el IPC y los plugins)
    readonly property var aliases: ({
            appearance: "wallpaper",
            bluetooth: "devices",
            audio: "system/sonido",
            services: "system/servicios",
            about: "system/acerca",
            panels: "wallpaper/panel.barra",
            plugins: "apps/plugins"
        })

    // Buscador: [ruta, título, palabras]
    readonly property var entries: [
        ["system/pantalla", L10n.t("Pantalla"), L10n.t("monitor resolucion escala frecuencia hz orientacion brillo")],
        ["system/pantalla/pantalla.noche", L10n.t("Luz nocturna"), L10n.t("azul calida gammastep vista")],
        ["system/sonido", L10n.t("Sonido"), L10n.t("audio volumen altavoces microfono salida entrada")],
        ["system/sonido/sonido.apps", L10n.t("Mezclador de volumen"), L10n.t("aplicaciones audio")],
        ["system/notificaciones", L10n.t("Notificaciones"), L10n.t("avisos toasts no molestar")],
        ["system/notificaciones", L10n.t("No molestar"), L10n.t("concentracion silencio")],
        ["system/energia", L10n.t("Energía"), L10n.t("suspender bateria ahorro rendimiento pantalla apagar")],
        ["system/almacenamiento", L10n.t("Almacenamiento"), L10n.t("disco espacio limpiar cache papelera")],
        ["system/multitarea", L10n.t("Multitarea"), L10n.t("alt tab flip 3d ventanas acoplar mosaico")],
        ["system/activacion", L10n.t("Activación"), L10n.t("licencia clave producto gpl")],
        ["system/problemas", L10n.t("Solucionar problemas"), L10n.t("errores systemd registro journal")],
        ["system/recuperacion", L10n.t("Recuperación"), L10n.t("restaurar snapshot uefi bios copia")],
        ["system/portapapeles", L10n.t("Portapapeles"), L10n.t("historial copiar cliphist")],
        ["system/servicios", L10n.t("Servicios del shell"), L10n.t("letras gpu reproductor sondeo")],
        ["system/eventos", L10n.t("Visor de eventos"), L10n.t("registro log errores journalctl")],
        ["system/acerca", L10n.t("Acerca de este equipo"), L10n.t("sistema informacion version kernel procesador ram especificaciones")],
        ["devices", L10n.t("Bluetooth"), L10n.t("emparejar auriculares mando dispositivos")],
        ["devices/bt.vincular", L10n.t("Agregar dispositivo"), L10n.t("bluetooth emparejar vincular")],
        ["devices/impresoras", L10n.t("Impresoras y escáneres"), L10n.t("imprimir cups cola papel")],
        ["devices/dispositivos", L10n.t("Administrador de dispositivos"), L10n.t("hardware controladores drivers usb pci")],
        ["devices/raton", L10n.t("Mouse"), L10n.t("raton puntero velocidad aceleracion scroll sensibilidad")],
        ["network/red.wifi", "Wi-Fi", L10n.t("red inalambrica internet")],
        ["network/red.wifi/red.guardadas", L10n.t("Administrar redes conocidas"), L10n.t("wifi guardadas olvidar")],
        ["network/red.vpn", "VPN", L10n.t("wireguard warp tailscale tunel")],
        ["network/red.ethernet", L10n.t("Ethernet"), L10n.t("cable ip dns red")],
        ["network/red.estado", L10n.t("Configuración de red avanzada"), L10n.t("adaptadores mac dns ip")],
        ["network/red.estado/red.diagnostico", L10n.t("Diagnóstico de red"), L10n.t("internet no funciona ping router problemas")],
        ["network/red.estado/red.conexiones", L10n.t("Conexiones activas"), L10n.t("puertos abiertos programas netstat")],
        ["network/red.estado/red.proxy", "Proxy", L10n.t("servidor intermediario pac")],
        ["network", L10n.t("Modo avión"), L10n.t("radio apagar")],
        ["wallpaper/fondo", L10n.t("Fondo"), L10n.t("fondo de pantalla imagen wallpaper waywallen")],
        ["wallpaper/colores", L10n.t("Colores"), L10n.t("modo oscuro claro enfasis transparencia")],
        ["wallpaper/temas", L10n.t("Temas"), L10n.t("esquema catppuccin gruvbox")],
        ["wallpaper/fuentes", L10n.t("Fuentes"), L10n.t("tipografia letra instalar ttf otf")],
        ["wallpaper/bloqueo", L10n.t("Pantalla de bloqueo"), L10n.t("salvapantallas tuberias lock")],
        ["wallpaper/panel.inicio", L10n.t("Inicio"), L10n.t("menu lanzador start aplicaciones ancladas")],
        ["wallpaper/panel.barra", L10n.t("Barra de tareas"), L10n.t("taskbar dock posicion ocultar")],
        ["wallpaper/panel.dashboard", L10n.t("Panel superior"), L10n.t("dashboard clima rendimiento")],
        ["wallpaper/panel.lateral", L10n.t("Barra lateral"), L10n.t("sidebar")],
        ["wallpaper/panel.utilidades", L10n.t("Configuración rápida"), L10n.t("utilidades botones toggles")],
        ["wallpaper/panel.osd", L10n.t("Indicadores en pantalla"), L10n.t("osd volumen brillo")],
        ["apps/apps.instaladas", L10n.t("Aplicaciones instaladas"), L10n.t("desinstalar programas tamaño quitar")],
        ["apps/apps.predeterminadas", L10n.t("Aplicaciones predeterminadas"), L10n.t("terminal explorador abrir con")],
        ["apps/apps.inicio", L10n.t("Inicio de sesión"), L10n.t("autostart arranque programas")],
        ["apps/apps.windows", L10n.t("Programas de Windows"), L10n.t("exe msi proton wine juegos")],
        ["apps/apps.recomendadas", L10n.t("Aplicaciones recomendadas"), L10n.t("arke helium artcraft waywallen instalar office adobe")],
        ["gaming/juego.modo/juego.grafica", L10n.t("Tarjeta gráfica"), L10n.t("gpu nvidia amd rebar vrr freesync sombreadores overclock")],
        ["privacy/seg.cortafuegos", L10n.t("Cortafuegos"), L10n.t("firewall ufw puertos bloquear reglas")],
        ["privacy/seg.ssh", L10n.t("Acceso remoto (SSH)"), L10n.t("servidor llaves conectarse otro equipo")],
        ["updates/act.avanzadas/act.puntos", L10n.t("Puntos de restauración"), L10n.t("restaurar snapshot snapper btrfs copia volver")],
        ["updates/act.avanzadas/act.versiones", L10n.t("Revertir una actualización"), L10n.t("downgrade version anterior paquete")],
        ["updates/act.avanzadas/act.firmware", L10n.t("Actualizaciones de firmware"), L10n.t("bios uefi fwupd")],
        ["updates/act.avanzadas/act.pacnew", L10n.t("Archivos de configuración nuevos"), L10n.t("pacnew pacsave pacdiff")],
        ["apps/plugins", L10n.t("Extensiones del shell"), L10n.t("plugins aero complementos")],
        ["accounts/cuenta.info", L10n.t("Tu información"), L10n.t("foto avatar perfil usuario")],
        ["accounts/cuenta.acceso", L10n.t("Opciones de inicio de sesión"), L10n.t("contraseña bloqueo huella")],
        ["accounts/cuenta.usuarios", L10n.t("Otros usuarios"), L10n.t("cuentas familia")],
        ["language/hora.fecha", L10n.t("Fecha y hora"), L10n.t("zona horaria ntp reloj")],
        ["language/hora.region", L10n.t("Idioma y región"), L10n.t("unidades clima temperatura formato")],
        ["language/hora.teclado", L10n.t("Escritura"), L10n.t("teclado distribucion latam repeticion bloq num")],
        ["gaming/juego.modo", L10n.t("Modo de juego"), L10n.t("gamemode fps rendimiento juegos")],
        ["gaming/juego.capturas", L10n.t("Capturas"), L10n.t("grabar pantalla video captura")],
        ["accessibility/acc.texto", L10n.t("Tamaño del texto"), L10n.t("letra grande fuente")],
        ["accessibility/acc.efectos", L10n.t("Efectos visuales"), L10n.t("animaciones transparencia movimiento")],
        ["accessibility/acc.puntero", L10n.t("Puntero del mouse"), L10n.t("cursor tamaño")],
        ["accessibility/acc.filtros", L10n.t("Filtros de color"), L10n.t("daltonismo gris invertir")],
        ["privacy/seg.linux", L10n.t("Seguridad de Linux"), L10n.t("firewall cortafuegos secure boot antivirus cifrado")],
        ["privacy/seg.micro", L10n.t("Micrófono"), L10n.t("permisos privacidad")],
        ["privacy/seg.camara", L10n.t("Cámara"), L10n.t("permisos privacidad webcam")],
        ["updates", "Linux Update", L10n.t("actualizar pacman aur paru version")],
        ["updates/act.historial", L10n.t("Historial de actualizaciones"), L10n.t("pacman registro")],
        ["updates/act.avanzadas", L10n.t("Opciones avanzadas"), L10n.t("plugins mirrors huerfanos")]
    ]

    function indexOf(id: string): int {
        return resolve(id)?.idx ?? -1;
    }

    // «system/sonido» → { idx, stack }
    function resolve(route: string): var {
        const parts = (aliases[route] ?? route).split("/");
        const idx = pages.findIndex(p => p.id === parts[0]);
        const stack = parts.slice(1);
        return idx < 0 || stack.some(k => !(k in subs)) ? null : { idx, stack };
    }

    function plain(text: string): string {
        return text.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }

    function search(query: string): var {
        const words = plain(query.trim()).split(/\s+/).filter(w => w);
        if (words.length === 0)
            return [];
        const hits = [];
        for (const [route, title, extra] of entries) {
            const t = plain(title);
            const all = `${t} ${extra}`.split(" ");
            if (!words.every(w => all.some(a => a.startsWith(w))))
                continue;
            const page = pages[resolve(route).idx];
            hits.push({ route, title, icon: page.icon, path: route.includes("/") ? page.label : L10n.t("Configuración"), rank: t.startsWith(words[0]) ? 0 : 1 });
        }
        return hits.sort((a, b) => a.rank - b.rank);
    }
}
