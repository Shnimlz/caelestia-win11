-- Modos de ventana (Configuración > Sistema > Multitarea):
--   normal    el mosaico de Hyprland, tal cual
--   hybrid    mosaico, pero lo que arrastras con Super se suelta y queda flotando
--   windows   todo flota: barra de título, bordes que se estiran y acoplar al llevar la ventana a un borde
-- Hyprland no dibuja barras de título. Las apps que tampoco traen la suya (terminales, Qt, mpv) usan la barra
-- de grupo, con un solo miembro.
local M = { mode = "normal" }
local BAR = 30

-- ¿Dibuja la aplicación su propia barra? Se sabe por las bibliotecas que tiene cargadas
local function own_bar(w)
    if w.class:match("quickshell") or w.class:match("Arke") or w.class:match("^steam") or w.class == "gamescope" then return true end
    local f = io.open("/proc/" .. w.pid .. "/maps")
    if not f then return true end
    local maps = f:read("a")
    f:close()
    for _, lib in ipairs({ "libgtk%-[34]", "libadwaita", "icudtl%.dat", "resources%.pak", "libxul", "libcef", "libcosmic" }) do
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
    if not w.group and not own_bar(w) then
        hl.dispatch(hl.dsp.group.toggle({ window = w }))
        mark(w, "+modo_barra")
    end
end

local function release_all()
    for _, w in ipairs(hl.get_windows()) do
        if has(w, "modo_barra") and w.group then hl.dispatch(hl.dsp.group.toggle({ window = w })) end
        if has(w, "modo_flota") and w.floating then hl.dispatch(hl.dsp.window.float({ action = "disable", window = w })) end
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
    local top = w.group and BAR or 0
    local r = m.reserved or { 0, 0, 0, 0 } -- izquierda, arriba, derecha, abajo: la barra de tareas
    local left, up, right, down = r[1] or r.left or 0, r[2] or r.top or 0, r[3] or r.right or 0, r[4] or r.bottom or 0
    local half = (sw - left - right) / 2
    local px
    if c.y <= y + 2 then
        return hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", window = w }))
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
        if p.w.at.x ~= p.x or p.w.at.y ~= p.y then snap(p.w) end
    end, { timeout = 30, type = "oneshot" })
end

function M.set(mode)
    if mode == M.mode then return end
    if M.mode == "windows" then
        release_all()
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

return M
