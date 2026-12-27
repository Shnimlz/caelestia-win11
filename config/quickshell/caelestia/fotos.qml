//@ pragma AppId caelestia-fotos
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1

import Quickshell
import qs.modules.apps

// Fotos: se abre aparte del shell con modules/apps/abre.sh fotos <archivo>
ShellRoot {
    settings.watchFiles: false

    Fotos {}
}
