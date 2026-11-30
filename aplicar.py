#!/usr/bin/env python3
"""Aplica el perfil de Plasma con la sesión gráfica cerrada."""
import argparse
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

PROFILE = Path(__file__).resolve().parent / "perfil"
LAYOUT = "plasma-org.kde.plasma.desktop-appletsrc"


def read_sections(text):
    groups = {"": []}
    group = ""
    for line in text.splitlines():
        if line.startswith("[") and line.endswith("]"):
            group = line
            groups.setdefault(group, [])
        else:
            groups[group].append(line)
    return groups


def merge(current, patch):
    result = read_sections(current)
    for group, values in read_sections(patch).items():
        updates = {line.split("=", 1)[0]: line for line in values if "=" in line}
        if updates:
            lines = result.setdefault(group, [])
            lines[:] = [line for line in lines if line.split("=", 1)[0] not in updates]
            lines.extend(updates.values())
    return "\n\n".join("\n".join(([group] if group else []) + values)
                       for group, values in result.items()).strip() + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--aplicar", action="store_true")
    args = parser.parse_args()
    if not args.aplicar:
        print("Lee README.md y ejecuta python aplicar.py --aplicar con la sesión de Plasma cerrada.")
        return
    if os.geteuid() == 0:
        parser.error("ejecuta como usuario normal")
    for process in ("plasmashell", "kwin_wayland", "kwin_x11"):
        if subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", process],
                          stdout=subprocess.DEVNULL).returncode == 0:
            parser.error("cierra la sesión gráfica y ejecuta el comando desde una TTY")

    home = Path.home()
    config = Path(os.environ.get("XDG_CONFIG_HOME", home / ".config"))
    data = Path(os.environ.get("XDG_DATA_HOME", home / ".local/share"))
    wallpaper = data / "wallpapers/MacTahoe"
    lock = data / "wallpapers/MacTahoe-Landscape-Evening/contents/images/3840x2160.jpg"
    theme = data / "plasma/look-and-feel/org.kde.mac-tahoe-liquid-kde.dark"
    if not theme.is_dir() or not wallpaper.is_dir():
        parser.error("instala primero el tema con ./instalar.sh --instalar")
    if not lock.is_file():
        lock = wallpaper
    config.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix="arch-plasma-anterior-", dir=config))
    for patch in sorted(PROFILE.iterdir()):
        target = config / patch.name
        current = ""
        if target.exists():
            shutil.copy2(target, backup / target.name)
            current = target.read_text()
        content = patch.read_text().replace("@WALLPAPER@", wallpaper.resolve().as_uri())
        content = content.replace("@LOCK_WALLPAPER@", lock.resolve().as_uri())
        if target.name != LAYOUT:
            content = merge(current, content)
        with tempfile.NamedTemporaryFile(mode="w", dir=config, delete=False) as temporary:
            temporary.write(content)
        os.replace(temporary.name, target)
    print(f"Perfil instalado. Configuración anterior: {backup}")


if __name__ == "__main__":
    main()
