#!/usr/bin/env bash
set -euo pipefail

base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/arch-plasma-escritorio/fuentes
data=${XDG_DATA_HOME:-$HOME/.local/share}

fetch() {
    local name=$1 url=$2 revision=$3 dir
    dir=$cache/$name-$revision
    if [[ ! -d "$dir/.git" ]]; then
        mkdir -p "$dir"
        git -C "$dir" init --quiet >&2
    fi
    if [[ $(git -C "$dir" rev-parse HEAD 2>/dev/null || true) != "$revision" ]]; then
        git -C "$dir" fetch --quiet --depth=1 "$url" "$revision" >&2
        git -C "$dir" checkout --quiet --detach FETCH_HEAD >&2
    fi
    [[ $(git -C "$dir" rev-parse HEAD) == "$revision" ]]
    printf '%s\n' "$dir"
}

install_widget() {
    local source=$1 id=$2 operation=--install
    if [[ -d "$data/plasma/plasmoids/$id" ]]; then
        operation=--upgrade
    fi
    kpackagetool6 --type Plasma/Applet "$operation" "$source"
}

if [[ ${1:-} != --instalar || $# != 1 ]]; then
    printf '%s\n' 'Lee README.md y ejecuta ./instalar.sh --instalar desde Plasma Wayland.'
    exit 0
fi

if [[ $EUID == 0 || ${XDG_SESSION_TYPE:-} != wayland || ${XDG_CURRENT_DESKTOP:-} != *KDE* ]]; then
    printf '%s\n' 'Ejecuta el instalador como usuario normal desde una sesión KDE Plasma Wayland.' >&2
    exit 1
fi
for tool in git python kpackagetool6 plasmashell; do
    command -v "$tool" >/dev/null || { printf 'Falta %s\n' "$tool" >&2; exit 1; }
done

theme=$(fetch tahoe https://github.com/lestercorderomurillo/macos-tahoe-liquid-kde.git 1d04e5ceb2f5e4cc65cd6849327628db515a9a8d)
liquid=$(fetch liquid-widgets https://github.com/jaxparrow07/liquidglass-kde-widgets.git 0d1b9fe34ca3d21fc6f31b599990490d637ce8f8)
nothing=$(fetch nothing-widgets https://github.com/jaxparrow07/nothing-kde-widgets.git c963a5d89917a94233dc178fe0e655a6c8f0ff45)
colorizer=$(fetch colorizer https://github.com/luisbocanegra/plasma-panel-colorizer.git 6adb798c1fac5e9b2d7e79f39a970173955d7432)

printf '%s\n' 'En el instalador del tema, elige Oscuro, el dock, el menú global, Acrylic Glass y los fondos.'
(cd -- "$theme" && ./installer)
if [[ ! -d "$data/plasma/look-and-feel/org.kde.mac-tahoe-liquid-kde.dark" ||
      ! -d "$data/wallpapers/MacTahoe" ]]; then
    printf '%s\n' 'La instalación del tema no dejó el perfil oscuro y los fondos requeridos.' >&2
    exit 1
fi
install_widget "$liquid/packages/calendar" com.jaxparrow07.macoswidgets.calendar
install_widget "$liquid/packages/weather" com.jaxparrow07.macoswidgets.weather
install_widget "$liquid/packages/clock-digital" com.jaxparrow07.macoswidgets.clock-square
install_widget "$nothing/packages/battery" com.jaxparrow07.nothingkdewidgets.battery
install_widget "$colorizer/package" luisbocanegra.panel.colorizer
install_widget "$base/widgets/cristal" local.archplasma.cristal
printf 'Componentes instalados. Sigue el paso 2 del README para aplicar el perfil.\n'
