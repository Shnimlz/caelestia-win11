pragma Singleton

import QtQuick
import Quickshell

// Secciones, subpáginas y buscador de Configuración
Singleton {
    id: root

    readonly property list<var> pages: [
        { id: "home", label: "Inicio", icon: "home" },
        { id: "system", label: "Sistema", icon: "system" },
        { id: "devices", label: "Bluetooth y dispositivos", icon: "devices" },
        { id: "network", label: "Red e Internet", icon: "network" },
        { id: "wallpaper", label: "Personalización", icon: "personalization" },
        { id: "apps", label: "Aplicaciones", icon: "apps" },
        { id: "accounts", label: "Cuentas", icon: "accounts" },
        { id: "language", label: "Hora e idioma", icon: "time" },
        { id: "gaming", label: "Juegos", icon: "gaming" },
        { id: "accessibility", label: "Accesibilidad", icon: "accessibility" },
        { id: "privacy", label: "Privacidad y seguridad", icon: "privacy" },
        { id: "updates", label: "Linux Update", icon: "updates" }
    ]

    // clave de subpágina → título de la miga
    readonly property var subs: ({
            "pantalla": "Pantalla",
            "pantalla.noche": "Luz nocturna",
            "sonido": "Sonido",
            "sonido.apps": "Mezclador de volumen",
            "notificaciones": "Notificaciones",
            "energia": "Energía",
            "almacenamiento": "Almacenamiento",
            "multitarea": "Multitarea",
            "activacion": "Activación",
            "problemas": "Solucionar problemas",
            "recuperacion": "Recuperación",
            "portapapeles": "Portapapeles",
            "servicios": "Servicios del shell",
            "acerca": "Acerca de",
            "bt.info": "Dispositivo",
            "bt.vincular": "Agregar dispositivo",
            "raton": "Mouse",
            "red.wifi": "Wi-Fi",
            "red.ethernet": "Ethernet",
            "red.agregar": "Agregar red",
            "red.detalle": "Propiedades",
            "red.todas": "Todas las redes",
            "red.guardadas": "Administrar redes conocidas",
            "red.vpn": "VPN",
            "red.vpn.editar": "Proveedor de VPN",
            "red.estado": "Configuración de red avanzada",
            "fondo": "Fondo",
            "fondos": "Elegir una foto",
            "fondos.categoria": "Categoría",
            "colores": "Colores",
            "temas": "Temas",
            "fuentes": "Fuentes",
            "bloqueo": "Pantalla de bloqueo",
            "ext.0": "Extensión",
            "ext.1": "Extensión",
            "ext.2": "Extensión",
            "ext.3": "Extensión",
            "panel.dashboard": "Panel superior",
            "panel.barra": "Barra de tareas",
            "panel.inicio": "Inicio",
            "panel.lateral": "Barra lateral",
            "panel.utilidades": "Configuración rápida",
            "panel.osd": "Indicadores en pantalla",
            "barra.areas": "Áreas de trabajo",
            "barra.ventana": "Ventana activa",
            "barra.bandeja": "Bandeja del sistema",
            "barra.iconos": "Iconos de estado",
            "barra.reloj": "Reloj",
            "apps.instaladas": "Aplicaciones instaladas",
            "apps.info": "Información de la aplicación",
            "apps.predeterminadas": "Aplicaciones predeterminadas",
            "apps.inicio": "Inicio de sesión",
            "plugins": "Extensiones del shell",
            "plugins.detalle": "Extensión",
            "cuenta.info": "Tu información",
            "cuenta.acceso": "Opciones de inicio de sesión",
            "cuenta.usuarios": "Otros usuarios",
            "hora.fecha": "Fecha y hora",
            "hora.region": "Idioma y región",
            "hora.teclado": "Escritura",
            "juego.modo": "Modo de juego",
            "juego.capturas": "Capturas",
            "acc.texto": "Tamaño del texto",
            "acc.efectos": "Efectos visuales",
            "acc.puntero": "Puntero del mouse",
            "acc.filtros": "Filtros de color",
            "seg.linux": "Seguridad de Linux",
            "seg.micro": "Micrófono",
            "seg.camara": "Cámara",
            "act.historial": "Historial de actualizaciones",
            "act.avanzadas": "Opciones avanzadas"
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
        ["system/pantalla", "Pantalla", "monitor resolucion escala frecuencia hz orientacion brillo"],
        ["system/pantalla/pantalla.noche", "Luz nocturna", "azul calida gammastep vista"],
        ["system/sonido", "Sonido", "audio volumen altavoces microfono salida entrada"],
        ["system/sonido/sonido.apps", "Mezclador de volumen", "aplicaciones audio"],
        ["system/notificaciones", "Notificaciones", "avisos toasts no molestar"],
        ["system/notificaciones", "No molestar", "concentracion silencio"],
        ["system/energia", "Energía", "suspender bateria ahorro rendimiento pantalla apagar"],
        ["system/almacenamiento", "Almacenamiento", "disco espacio limpiar cache papelera"],
        ["system/multitarea", "Multitarea", "alt tab flip 3d ventanas acoplar mosaico"],
        ["system/activacion", "Activación", "licencia clave producto gpl"],
        ["system/problemas", "Solucionar problemas", "errores systemd registro journal"],
        ["system/recuperacion", "Recuperación", "restaurar snapshot uefi bios copia"],
        ["system/portapapeles", "Portapapeles", "historial copiar cliphist"],
        ["system/servicios", "Servicios del shell", "letras gpu reproductor sondeo"],
        ["system/acerca", "Acerca de este equipo", "sistema informacion version kernel procesador ram especificaciones"],
        ["devices", "Bluetooth", "emparejar auriculares mando dispositivos"],
        ["devices/bt.vincular", "Agregar dispositivo", "bluetooth emparejar vincular"],
        ["devices/raton", "Mouse", "raton puntero velocidad aceleracion scroll sensibilidad"],
        ["network/red.wifi", "Wi-Fi", "red inalambrica internet"],
        ["network/red.wifi/red.guardadas", "Administrar redes conocidas", "wifi guardadas olvidar"],
        ["network/red.vpn", "VPN", "wireguard warp tailscale tunel"],
        ["network/red.ethernet", "Ethernet", "cable ip dns red"],
        ["network/red.estado", "Configuración de red avanzada", "adaptadores mac dns ip"],
        ["network", "Modo avión", "radio apagar"],
        ["wallpaper/fondo", "Fondo", "fondo de pantalla imagen wallpaper waywallen"],
        ["wallpaper/colores", "Colores", "modo oscuro claro enfasis transparencia"],
        ["wallpaper/temas", "Temas", "esquema catppuccin gruvbox"],
        ["wallpaper/fuentes", "Fuentes", "tipografia letra"],
        ["wallpaper/bloqueo", "Pantalla de bloqueo", "salvapantallas tuberias lock"],
        ["wallpaper/panel.inicio", "Inicio", "menu lanzador start aplicaciones ancladas"],
        ["wallpaper/panel.barra", "Barra de tareas", "taskbar dock posicion ocultar"],
        ["wallpaper/panel.dashboard", "Panel superior", "dashboard clima rendimiento"],
        ["wallpaper/panel.lateral", "Barra lateral", "sidebar"],
        ["wallpaper/panel.utilidades", "Configuración rápida", "utilidades botones toggles"],
        ["wallpaper/panel.osd", "Indicadores en pantalla", "osd volumen brillo"],
        ["apps/apps.instaladas", "Aplicaciones instaladas", "desinstalar programas tamaño quitar"],
        ["apps/apps.predeterminadas", "Aplicaciones predeterminadas", "terminal explorador abrir con"],
        ["apps/apps.inicio", "Inicio de sesión", "autostart arranque programas"],
        ["apps/plugins", "Extensiones del shell", "plugins aero complementos"],
        ["accounts/cuenta.info", "Tu información", "foto avatar perfil usuario"],
        ["accounts/cuenta.acceso", "Opciones de inicio de sesión", "contraseña bloqueo huella"],
        ["accounts/cuenta.usuarios", "Otros usuarios", "cuentas familia"],
        ["language/hora.fecha", "Fecha y hora", "zona horaria ntp reloj"],
        ["language/hora.region", "Idioma y región", "unidades clima temperatura formato"],
        ["language/hora.teclado", "Escritura", "teclado distribucion latam repeticion bloq num"],
        ["gaming/juego.modo", "Modo de juego", "gamemode fps rendimiento juegos"],
        ["gaming/juego.capturas", "Capturas", "grabar pantalla video captura"],
        ["accessibility/acc.texto", "Tamaño del texto", "letra grande fuente"],
        ["accessibility/acc.efectos", "Efectos visuales", "animaciones transparencia movimiento"],
        ["accessibility/acc.puntero", "Puntero del mouse", "cursor tamaño"],
        ["accessibility/acc.filtros", "Filtros de color", "daltonismo gris invertir"],
        ["privacy/seg.linux", "Seguridad de Linux", "firewall cortafuegos secure boot antivirus cifrado"],
        ["privacy/seg.micro", "Micrófono", "permisos privacidad"],
        ["privacy/seg.camara", "Cámara", "permisos privacidad webcam"],
        ["updates", "Linux Update", "actualizar pacman aur paru version"],
        ["updates/act.historial", "Historial de actualizaciones", "pacman registro"],
        ["updates/act.avanzadas", "Opciones avanzadas", "plugins mirrors huerfanos"]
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
            hits.push({ route, title, icon: page.icon, path: route.includes("/") ? page.label : "Configuración", rank: t.startsWith(words[0]) ? 0 : 1 });
        }
        return hits.sort((a, b) => a.rank - b.rank);
    }
}
