# Arch Plasma Escritorio

Perfil oscuro de Arch Linux con KDE Plasma 6, dock inferior con ampliación, barra superior con menú global, controles rápidos, paneles translúcidos y widgets de reloj, calendario, clima y batería.

## 1. Instalar los componentes

Requiere Arch Linux con KDE Plasma Wayland, una conexión a internet y un usuario con acceso a `sudo`. El escritorio original usa Plasma 6.8.2. Prueba primero con una cuenta de prueba o en una máquina virtual.

```bash
sudo pacman -Syu --needed git python python-pyqt6 noto-fonts dolphin konsole kvantum
git clone https://github.com/chavarriaai112-web/arch-plasma-escritorio.git
cd arch-plasma-escritorio
./instalar.sh --instalar
```

Si descargaste el ZIP, descomprímelo y abre una terminal en esa carpeta. También puedes usar `bash instalar.sh --instalar`.

En el instalador de MacTahoe, selecciona el tema oscuro, los fondos, el estilo de ventanas, los iconos, el cursor, el dock, el menú global y Acrylic Glass. El instalador oficial del tema administra sus propias dependencias. Los widgets se instalan después para tu usuario. El script descarga las fuentes de revisiones fijas.

## 2. Aplicar la distribución del escritorio

Cierra la sesión gráfica. En la pantalla de inicio de sesión, pulsa **Ctrl + Alt + F3**, inicia sesión en la consola y ejecuta estos comandos desde la carpeta donde descargaste el perfil.

```bash
python aplicar.py --aplicar
```

El programa guarda los archivos que reemplaza y muestra la ruta. Vuelve a la pantalla gráfica e inicia sesión. Añade tus aplicaciones al dock y configura la ciudad en el widget de clima. Los monitores se ajustan desde Preferencias del sistema.

Para recuperar la distribución anterior, cierra la sesión gráfica y devuelve desde esa copia los archivos a tu carpeta de configuración. Si un archivo no existía antes, retira el archivo creado por el perfil. Para desinstalar los componentes del tema, usa el desinstalador de MacTahoe.

## Componentes y diferencias entre equipos

| Componente | Fuente |
| --- | --- |
| Tema, dock, estilo Qt/GTK, iconos, cursores, animación Acrylic Glass, sonidos y fondos | [MacTahoe Liquid KDE v0.71.6](https://github.com/lestercorderomurillo/macos-tahoe-liquid-kde/tree/v0.71.6) |
| Calendario, reloj y clima | [LiquidGlass KDE Widgets](https://github.com/jaxparrow07/liquidglass-kde-widgets/tree/0d1b9fe34ca3d21fc6f31b599990490d637ce8f8) |
| Widget de batería | [Nothing KDE Widgets](https://github.com/jaxparrow07/nothing-kde-widgets/tree/c963a5d89917a94233dc178fe0e655a6c8f0ff45) |
| Estilo de la barra | [Plasma Panel Colorizer v8.0.0](https://github.com/luisbocanegra/plasma-panel-colorizer/tree/v8.0.0) |
| Centro de control Cristal | Adaptación incluida con licencia GPL-3.0-or-later. Véase [licencia del widget](widgets/cristal/LICENSE) y [proyecto de referencia](https://github.com/artyommargaryan/plasma-liquid-glass). |
| Esquinas redondeadas opcionales | [KDE Rounded Corners v0.11.0](https://github.com/matinlotfali/KDE-Rounded-Corners/tree/v0.11.0) |
| Isla de notificaciones opcional | [Linux Dynamic Island](https://github.com/cisco-juan/linux-dynamic-island/tree/d80d5049245c1ee1f9eb0afbec4325c63082b5be), sigue su guía para compilar y arrancar la versión estándar. |

El perfil usa Noto Sans, el fondo incluido en el tema y los controles de bloqueo de KDE. El aspecto final depende de los efectos disponibles en tu versión de KWin y de tus pantallas.
