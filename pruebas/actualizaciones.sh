#!/usr/bin/env bash
# Linux Update no anuncia un paquete -git que ya está en el último commit, aunque paru sí lo haga
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd); t=$(mktemp -d); trap 'find "${t:?}" -depth -delete' EXIT
mkdir -p "$t/bin" "$t/paru"
printf '#!/bin/sh\nexit 2\n' >"$t/bin/checkupdates"
printf '#!/bin/sh\ncat <<F\nal-dia-git 1.0.r3.gabc1234-1 -> latest-commit\natrasado-git 1.0.r3.gabc1234-1 -> latest-commit\nsin-red-git 1.0.r3.gabc1234-1 -> latest-commit\nnormal 1.0-1 -> 1.1-1\nF\n' >"$t/bin/paru"
printf '#!/bin/sh\ncase "$*" in *al-dia*) echo "abc1234def	HEAD" ;; *atrasado*) echo "fff9999def	HEAD" ;; *) exit 128 ;; esac\n' >"$t/bin/git"
for p in al-dia atrasado sin-red; do printf '[[%s-git]]\nurl = "https://ejemplo/%s.git"\ncommit = "0000000"\n\n' $p $p; done >"$t/paru/devel.toml"
chmod +x "$t/bin/"*
sale=$(PATH="$t/bin:$PATH" XDG_STATE_HOME="$t" "$repo/config/quickshell/caelestia/modules/nexus/datos.sh" actualizaciones | jq -r '[.lista[].name]|join(" ")')
[[ $sale == "atrasado-git sin-red-git normal" ]] || { echo "sale: $sale"; exit 1; }
