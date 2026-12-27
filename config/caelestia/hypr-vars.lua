local bin = os.getenv("HOME") .. "/.local/bin/"
local scheme = require("scheme.current")

return {
    terminal = "ghostty",
    browser = bin .. "helium",
    fileExplorer = "arke",
    windowRounding = 25,
    windowBorderSize = 2,
    activeWindowBorderColour = "rgba(" .. scheme.surfaceContainerHigh .. "ff)",
    inactiveWindowBorderColour = "rgba(" .. scheme.surfaceContainer .. "cc)",
}
