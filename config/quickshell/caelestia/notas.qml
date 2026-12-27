//@ pragma AppId caelestia-notas
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1

import Quickshell
import qs.modules.apps

// Bloc de notas: se abre aparte del shell con modules/apps/abre.sh notas <archivo>
ShellRoot {
    settings.watchFiles: false

    Notas {}
}
