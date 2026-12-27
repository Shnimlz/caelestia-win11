local bin = os.getenv("HOME") .. "/.local/bin/"
local scheme = require("scheme.current")

-- Helium si está; si no, el navegador que tengas como predeterminado
local helium = io.open(bin .. "helium")
if helium then helium:close() end

return {
    terminal = "ghostty",
    browser = helium and bin .. "helium" or 'gtk-launch "$(xdg-settings get default-web-browser)"',
    windowRounding = 25,
    windowBorderSize = 2,
    activeWindowBorderColour = "rgba(" .. scheme.surfaceContainerHigh .. "ff)",
    inactiveWindowBorderColour = "rgba(" .. scheme.surfaceContainer .. "cc)",
}
