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
local custom = {} -- clase → si lleva nuestra barra, cuando la persona lo ha decidido (clic derecho en la barra de tareas)
local function guess(w)
    if w.class:match("ghostty") then return false end -- es GTK, pero sus dots le quitan la barra
    if w.class:match("quickshell") or w.class:match("^caelestia%-") or w.class:match("Arke") or w.class:match("^steam") or w.class:match("waywallen") or w.class == "gamescope" then return true end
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

local function own_bar(w)
    local own, chromium = guess(w)
    if custom[w.class] ~= nil then own = not custom[w.class] end
    return own, chromium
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

-- El hueco de una ventana maximizada, sin contar su barra de título
local function room(w, m)
    local left, up, right, down = reserved(m)
    local top = has(w, "modo_barra") and BAR or 0
    return { x = m.x + left, y = m.y + up + top, w = m.width / m.scale - left - right, h = m.height / m.scale - up - down - top }
end
local function place(w, b)
    hl.dispatch(hl.dsp.window.resize({ x = b.w, y = b.h, window = w }))
    hl.dispatch(hl.dsp.window.move({ x = b.x, y = b.y, window = w }))
end

local function fills(w)
    local b = w.monitor and room(w, w.monitor)
    return b and w.size.x >= b.w - 8 and w.size.y >= b.h - 8
end

-- Maximizar es ocupar ese hueco, nada más. La pantalla completa de Hyprland no vale: deja las demás ventanas siempre
-- delante y sin poder moverlas. El sitio de antes se apunta en una etiqueta, así que sobrevive a una recarga
local function maximized(w)
    for _, t in ipairs(type(w.tags) == "table" and w.tags or { w.tags }) do
        local x, y, sw, sh = t:match("^modo_max_(%-?%d+)_(%-?%d+)_(%d+)_(%d+)")
        if x then return { x = tonumber(x), y = tonumber(y), w = tonumber(sw), h = tonumber(sh) }, t:gsub("%*$", "") end
    end
end
local function maximize(w, on)
    local old, tag = maximized(w)
    if not w.monitor or on == (old ~= nil) then return end
    if old then
        mark(w, "-" .. tag)
        return place(w, old)
    end
    local b = room(w, w.monitor)
    local x, y, sw, sh = w.at.x, math.max(w.at.y, b.y), w.size.x, w.size.y -- que al volver no quede la barra fuera
    if fills(w) then x, y, sw, sh = b.x + b.w * 0.2, b.y + b.h * 0.15, b.w * 0.6, b.h * 0.65 end
    mark(w, ("+modo_max_%d_%d_%d_%d"):format(math.floor(x), math.floor(y), math.floor(sw), math.floor(sh)))
    place(w, b)
end

-- `opened`: acaba de abrirse y la regla ya la puso a flotar con el tamaño que pidió
local function adopt(w, opened)
    if M.mode ~= "windows" or not w then return end
    local full = w.fullscreen == 1 -- maximizada desde otro modo
    if full then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = w })) end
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
    if not own then
        -- Con hyprbars sobra el grupo de reserva que tuviera
        if (w.group ~= nil) == (bars ~= nil) and (not bars or has(w, "modo_barra")) then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
        mark(w, "+modo_barra")
    end
    -- Muchas recuerdan su tamaño: la que se cerró maximizada se abre maximizada, y ☐ la deja más pequeña
    if full or opened and w.fullscreen == 0 and fills(w) then return maximize(w, true) end
    if own or not opened or w.fullscreen ~= 0 then return end
    -- Si no cabe con la barra, el título quedaría fuera de la pantalla
    local b = room(w, w.monitor)
    if w.size.y > b.h then hl.dispatch(hl.dsp.window.resize({ x = w.size.x, y = b.h, window = w })) end
    if w.at.y < b.y then hl.dispatch(hl.dsp.window.move({ x = w.at.x, y = b.y, window = w })) end
end

local function release_all()
    for _, w in ipairs(hl.get_windows()) do
        if has(w, "modo_barra") and w.group then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
        if has(w, "modo_flota") and w.floating then hl.dispatch(hl.dsp.window.float({ action = "disable", window = w })) end
        local _, tag = maximized(w)
        if tag then mark(w, "-" .. tag) end
        mark(w, "-modo_cromo")
        mark(w, "-modo_barra")
        mark(w, "-modo_flota")
    end
end

local function on_title(w, c)
    return w and w.group and w.floating and c.x >= w.at.x and c.x <= w.at.x + w.size.x and c.y < w.at.y and c.y >= w.at.y - BAR - 4
end

-- Acoplar al soltar: a la izquierda o a la derecha, media pantalla; arriba, maximizar
local function snap(w)
    local c, m = hl.get_cursor_pos(), hl.get_monitor_at_cursor()
    if not (w and w.floating and w.at and c and m) then return end
    local old, tag = maximized(w)
    local b = room(w, m)
    if old then
        if w.at.x == b.x and w.at.y == b.y then return end -- un clic en la barra, sin moverla
        -- Arrastrar una maximizada la devuelve a su tamaño, con la barra bajo el puntero
        mark(w, "-" .. tag)
        place(w, { x = c.x - old.w * (c.x - w.at.x) / w.size.x, y = w.at.y, w = old.w, h = old.h })
    end
    if c.y <= m.y + 2 then return maximize(w, true) end
    if c.x <= m.x + 2 then b.w = b.w / 2
    elseif c.x >= m.x + m.width / m.scale - 3 then b.x, b.w = b.x + b.w / 2, b.w / 2
    else return end
    place(w, b)
end

-- La ventana de encima cuya barra está bajo el puntero
local function title_at(c)
    local best
    for _, w in ipairs(hl.get_windows()) do
        if w.visible and on_title(w, c) and (not best or w.focus_history_id < best.focus_history_id) then best = w end
    end
    return best
end

-- El botón ☐ y el doble clic en la barra
function M.maximize() local w = hl.get_active_window(); if w then maximize(w) end end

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
        return maximize(w)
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
local MAXIMIZE = [[hyprctl eval 'require("ventanas").maximize()']]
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

-- Con barra o sin ella, para todas las ventanas de una aplicación
function M.bar(class, on)
    custom[class] = on
    if M.mode ~= "windows" then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.class == class then
            if not on and has(w, "modo_barra") then
                if w.group then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
                mark(w, "-modo_barra")
            end
            adopt(w)
            if maximized(w) then place(w, room(w, w.monitor)) end
        end
    end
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

hl.on("window.fullscreen", function(w)
    if not w then return end
    -- Maximizar desde la propia app o con un atajo: Hyprland lo haría a su manera
    if M.mode == "windows" and w.fullscreen == 1 then
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = w }))
        maximize(w)
    end
    unstick(w)
end)

-- El botón de minimizar de la propia aplicación (el aviso llega por barras.patch). Los juegos por XWayland también lo
-- piden al perder el foco, y ahí no se les hace caso
hl.on("window.minimize", function(w)
    local a = hl.get_active_window()
    if not (w and a) or w.xwayland or a.address ~= w.address then return end
    hl.dispatch(hl.dsp.global("caelestia:aeroMinimize"))
    unstick(w)
end)

return M
