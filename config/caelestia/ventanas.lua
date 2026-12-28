-- Modos de ventana (Configuración > Sistema > Multitarea):
--   normal    el mosaico de Hyprland, tal cual
--   hybrid    mosaico, pero lo que arrastras con Super se suelta y queda flotando
--   windows   todo flota: barra de título, bordes que se estiran y acoplar al llevar la ventana a un borde
-- Hyprland no dibuja barras de título. A las apps que tampoco traen la suya (terminales, Qt, mpv) se la pone
-- hyprbars, con sus botones (barras.sh lo compila y lo carga). Mientras no esté, usan la barra de grupo con un
-- solo miembro, que no tiene botones.
local M = { mode = "normal" }
local BAR = 32
local bars = hl.plugin.hyprbars

-- ¿Dibuja la aplicación su propia barra? Se sabe por las bibliotecas que tiene cargadas. Lo segundo, si es Chromium
local function own_bar(w)
    if w.class:match("ghostty") then return false end -- es GTK, pero sus dots le quitan la barra
    if w.class:match("quickshell") or w.class:match("^caelestia%-") or w.class:match("Arke") or w.class:match("^steam") or w.class == "gamescope" then return true end
    local f = io.open("/proc/" .. w.pid .. "/maps")
    if not f then return true end
    local maps = f:read("a")
    f:close()
    if maps:match("icudtl%.dat") or maps:match("resources%.pak") or maps:match("libcef") then return true, true end
    for _, lib in ipairs({ "libgtk%-[34]", "libadwaita", "libxul", "libcosmic" }) do
        if maps:match(lib) then return true end
    end
    return false
end

-- Lo que cambia el modo se apunta en la propia ventana, así que sigue ahí si se recarga la configuración
local function has(w, tag)
    for _, t in ipairs(type(w.tags) == "table" and w.tags or { w.tags }) do
        if t:gsub("%*$", "") == tag then return true end
    end
    return false
end
local function mark(w, tag) hl.dispatch(hl.dsp.window.tag({ tag = tag, window = w })) end

-- Hyprland les dice a todas las apps que están maximizadas. Chromium y Electron se lo creen y, tras el primer clic,
-- sus botones dejan de responder. Diciéndoles un instante que no lo están se recuperan; dejarlo así no vale, porque
-- entonces guardan un margen para la sombra que Hyprland no descuenta
local function unstick(w)
    if not (bars and bars.set_maximized and has(w, "modo_cromo")) then return end
    bars.set_maximized(w, false)
    hl.timer(function() if w.at then bars.set_maximized(w, true) end end, { timeout = 50, type = "oneshot" })
end

-- Lo que ocupan la barra de tareas y el marco: izquierda, arriba, derecha, abajo
local function reserved(m)
    local r = m.reserved or {}
    return r[1] or r.left or 0, r[2] or r.top or 0, r[3] or r.right or 0, r[4] or r.bottom or 0
end

-- `opened`: acaba de abrirse y la regla ya la puso a flotar con el tamaño que pidió
local function adopt(w, opened)
    if M.mode ~= "windows" or not w then return end
    if not w.floating then
        local m = w.monitor
        hl.dispatch(hl.dsp.window.float({ action = "enable", window = w }))
        hl.dispatch(hl.dsp.window.resize({ x = m.width / m.scale * 0.6, y = m.height / m.scale * 0.65, window = w }))
        hl.dispatch(hl.dsp.window.center({ window = w }))
        mark(w, "+modo_flota")
    elseif opened and not w.class:match("quickshell") then
        mark(w, "+modo_flota")
    end
    local own, chromium = own_bar(w)
    if chromium then mark(w, "+modo_cromo") end
    if own then return end
    -- Con hyprbars sobra el grupo de reserva que tuviera
    if (w.group ~= nil) == (bars ~= nil) and (not bars or has(w, "modo_barra")) then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
    mark(w, "+modo_barra")
    -- Recuerda su tamaño de la última vez: si no cabe con la barra, el título quedaría fuera de la pantalla
    if not opened or w.fullscreen ~= 0 then return end
    local m = w.monitor
    local _, up, _, down = reserved(m)
    local top, room = m.y + up + BAR, m.height / m.scale - up - down - BAR
    if w.size.y > room then hl.dispatch(hl.dsp.window.resize({ x = w.size.x, y = room, window = w })) end
    if w.at.y < top then hl.dispatch(hl.dsp.window.move({ x = w.at.x, y = top, window = w })) end
end

local function release_all()
    for _, w in ipairs(hl.get_windows()) do
        if has(w, "modo_barra") and w.group then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
        if has(w, "modo_flota") and w.floating then hl.dispatch(hl.dsp.window.float({ action = "disable", window = w })) end
        mark(w, "-modo_cromo")
        mark(w, "-modo_barra")
        mark(w, "-modo_flota")
    end
end

local function on_title(w, c)
    return w and w.group and w.floating and c.x >= w.at.x and c.x <= w.at.x + w.size.x and c.y < w.at.y and c.y >= w.at.y - BAR - 4
end

-- Acoplar: a la izquierda o a la derecha, media pantalla; arriba, maximizar
local function snap(w)
    local c, m = hl.get_cursor_pos(), hl.get_monitor_at_cursor()
    if not (w and w.floating and c and m) then return end
    local x, y, sw, sh = m.x, m.y, m.width / m.scale, m.height / m.scale
    local top = has(w, "modo_barra") and BAR or 0
    local left, up, right, down = reserved(m)
    local half = (sw - left - right) / 2
    local px
    if c.y <= y + 2 then
        return w.fullscreen == 0 and hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", window = w }))
    elseif c.x <= x + 2 then px = x + left
    elseif c.x >= x + sw - 3 then px = x + left + half
    else return end
    hl.dispatch(hl.dsp.window.resize({ x = half, y = sh - up - down - top, window = w }))
    hl.dispatch(hl.dsp.window.move({ x = px, y = y + up + top, window = w }))
end

-- La ventana de encima cuya barra está bajo el puntero
local function title_at(c)
    local best
    for _, w in ipairs(hl.get_windows()) do
        if w.visible and on_title(w, c) and (not best or w.focus_history_id < best.focus_history_id) then best = w end
    end
    return best
end

-- Lo llama hyprbars al soltar una ventana llevada por su barra
function M.dropped()
    hl.timer(function() snap(hl.get_active_window()) end, { timeout = 30, type = "oneshot" })
end

local press
local function down()
    if press then return end -- Hyprland vuelve a llamar al soltar si hay un arrastre en marcha
    local c = hl.get_cursor_pos()
    local w = c and title_at(c)
    press = w or hl.get_active_window() -- las que traen su propia barra se mueven solas, pero también se acoplan
    press = press and { w = press, x = press.at.x, y = press.at.y } or {}
    if not w then return end
    if M.click == w.stable_id then
        M.click = nil
        return hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", window = w }))
    end
    M.click = w.stable_id
    hl.timer(function() M.click = nil end, { timeout = 400, type = "oneshot" })
    hl.dispatch(hl.dsp.window.drag())
end

local function up()
    local p = press
    press = nil
    if not (p and p.w) then return end
    -- Hyprland suelta la ventana justo después de este aviso
    hl.timer(function()
        local at = p.w.at -- nil si se ha cerrado entretanto
        if at and (at.x ~= p.x or at.y ~= p.y) then snap(p.w) end
    end, { timeout = 30, type = "oneshot" })
end

-- Las apps con barra propia (GTK, Chromium) enseñan los botones que diga este ajuste; de fábrica, solo cerrar.
-- Si la persona ya lo había cambiado, se respeta
local LAYOUT = "org.gnome.desktop.wm.preferences button-layout"
local function app_buttons(on)
    local all, only = "appmenu:minimize,maximize,close", "appmenu:close"
    -- `test` y no `[`: Hyprland toma por reglas de ventana lo que empieza por un corchete
    hl.exec_cmd(("test \"$(gsettings get %s)\" = \"'%s'\" && gsettings %s"):format(LAYOUT, on and only or all, on and "set " .. LAYOUT .. " " .. all or "reset " .. LAYOUT))
end

local ready
local MAXIMIZE = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]
local function title_bars()
    if ready then return end -- los botones se suman a los que haya
    ready = true
    hl.config({ plugin = { hyprbars = { enabled = true, bar_height = BAR, bar_color = "rgb(202020)", bar_text_size = 11, bar_text_font = "Selawik",
        bar_text_align = "left", bar_padding = 8, bar_button_padding = 18, bar_part_of_window = true, bar_precedence_over_border = true, on_double_click = MAXIMIZE } } })
    -- De derecha a izquierda
    for _, b in ipairs({ { "✕", "hyprctl dispatch 'hl.dsp.window.close()'" }, { "☐", MAXIMIZE }, { "—", [[hyprctl dispatch 'hl.dsp.global("caelestia:aeroMinimize")']] } }) do
        bars.add_button({ bg_color = "rgba(00000000)", fg_color = "rgb(ffffff)", size = 20, icon = b[1], action = b[2] })
    end
    -- Una sola regla: con dos, al cambiar la ventana de clase o de título Hyprland reaplica solo una y se pisan
    hl.window_rule({ name = "modo-sin-barra", match = { tag = "negative:modo_barra" }, ["hyprbars:no_bar"] = true })
end

function M.set(mode)
    if mode == M.mode then return end
    if M.mode == "windows" then
        release_all()
        app_buttons(false)
        hl.unbind("mouse:272")
        hl.config({ group = { auto_group = true, drag_into_group = 1, merge_groups_on_drag = true, merge_groups_on_groupbar = true } })
    end
    if M.mode ~= "normal" then
        hl.unbind("SUPER + mouse:272")
        hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
    end
    M.mode = mode
    local free = mode ~= "normal"
    M.rule:set_enabled(mode == "windows")
    hl.config({ general = { resize_on_border = free, extend_border_grab_area = 12, hover_icon_on_border = true, snap = { enabled = free } } })
    if mode == "hybrid" then
        hl.unbind("SUPER + mouse:272")
        hl.bind("SUPER + mouse:272", function()
            local w = hl.get_active_window()
            if w and not w.floating then hl.dispatch(hl.dsp.window.float({ action = "enable", window = w })) end
            hl.dispatch(hl.dsp.window.drag())
        end, { mouse = true })
    elseif mode == "windows" then
        app_buttons(true)
        if bars then title_bars() else hl.exec_cmd("~/.config/quickshell/caelestia/modules/nexus/barras.sh") end
        -- Sin fusionar: soltar una ventana sobre la barra de otra no las junta en pestañas
        hl.config({ group = { auto_group = false, drag_into_group = 0, merge_groups_on_drag = false, merge_groups_on_groupbar = false, groupbar = { enabled = true, height = BAR, render_titles = true, font_size = 12, gradients = true,
            indicator_height = 0, rounding = 8, gradient_rounding = 8, gaps_in = 0, gaps_out = 0, middle_click_close = true,
            text_color = "rgba(ffffffff)", text_color_inactive = "rgba(ffffff99)", col = { active = "rgba(202020f2)", inactive = "rgba(2b2b2bf2)", locked_active = "rgba(202020f2)", locked_inactive = "rgba(2b2b2bf2)" } } } })
        hl.bind("mouse:272", down, { non_consuming = true })
        hl.bind("mouse:272", up, { release = true, non_consuming = true })
        for _, w in ipairs(hl.get_windows()) do adopt(w) end
    end
end

M.rule = hl.window_rule({ name = "modo-ventanas", match = { class = ".*" }, float = true, persistent_size = true, rounding = 8 })
M.rule:set_enabled(false)

-- Se registra una sola vez: al recargar la configuración, Hyprland empieza de cero
hl.on("window.open", function(w) adopt(w, true) end)

hl.on("window.fullscreen", function(w) if w then unstick(w) end end)

-- El botón de minimizar de la propia aplicación (el aviso llega por barras.patch). Los juegos por XWayland también lo
-- piden al perder el foco, y ahí no se les hace caso
hl.on("window.minimize", function(w)
    local a = hl.get_active_window()
    if not (w and a) or w.xwayland or a.address ~= w.address then return end
    hl.dispatch(hl.dsp.global("caelestia:aeroMinimize"))
    unstick(w)
end)

return M
