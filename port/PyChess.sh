#!/bin/bash
# PyChess 1.2.0 (GTK3/PyGObject) para PortMaster (porter: Smok) - v1.3.1
# Ajedrez contra el motor Python integrado (8 niveles en el dialogo de
# nueva partida; deslizador 1-20 en la bienvenida), en espanol sembrado.
# Python 3.13 + GTK3 van empaquetados en pychess/runtime (Debian trixie
# aarch64, glibc 2.41 con loader propio; Knulli no trae GTK3).
#
# Presentacion: GTK dibuja con Xlib/cairo, sin OpenGL. El modo de
# WestonPack para eso es "drm gl kiosk system" (wiki Westonpack:
# "Your App does not require OpenGL, but uses XLib to draw graphics";
# Knulli DRM GL System = soportado). Los modos crusty headless de
# PokerTH/Godot solo presentan GL/EGL, no raster X11.
# Si el cliente muere antes de imprimir su marca de arranque, reintento
# unico con GDK_BACKEND=wayland en el mismo modo drm.
#
# Ajustes editables (variables de entorno o editar aqui):
#   PYCHESS_GDK=x11|wayland   Backend GTK. Defecto x11 (XWayland).
#   PYCHESS_AUDIO=aplay|dummy Sonido .wav con aplay del firmware, o mudo.
#   PYCHESS_WESTON="drm gl kiosk system"  Modo westonwrap (diagnostico).
# Salir: Select+Start, o Select (menu) > Partida > Quit.
# Controles: ver README.md / pychess/pychess.gptk.

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

if [ -f "$controlfolder/control.txt" ]; then
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  type get_controls >/dev/null 2>&1 && get_controls
fi
DEVICE_ARCH=${DEVICE_ARCH:-aarch64}
PYCHESS_GDK=${PYCHESS_GDK:-x11}
PYCHESS_AUDIO=${PYCHESS_AUDIO:-aplay}
PYCHESS_WESTON=${PYCHESS_WESTON:-drm gl kiosk system}

SCRIPTDIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
CANDIDATES=""
[ -n "$directory" ] && CANDIDATES="$CANDIDATES /${directory#/}/ports/pychess"
[ -n "$SCRIPTDIR" ] && CANDIDATES="$CANDIDATES $SCRIPTDIR/pychess $SCRIPTDIR"
CANDIDATES="$CANDIDATES /userdata/roms/ports/pychess /roms/ports/pychess /storage/roms/ports/pychess"

GAMEDIR=""
for d in $CANDIDATES; do
  if [ -f "$d/data/pychess" ]; then GAMEDIR="$d"; break; fi
  if [ -f "$d/pychess/data/pychess" ]; then GAMEDIR="$d/pychess"; break; fi
done

if [ -n "$GAMEDIR" ]; then LOGFILE="$GAMEDIR/log.txt"; else LOGFILE="/tmp/pychess-log.txt"; fi
: > "$LOGFILE" 2>/dev/null || LOGFILE="/tmp/pychess-log.txt"
exec >>"$LOGFILE" 2>&1

echo "=== PyChess PortMaster launcher (Smok) v1.3.1 ==="
echo "date: $(date) script: $0"
echo "directory var: ${directory:-<unset>} DEVICE_ARCH: $DEVICE_ARCH CFW: ${CFW_NAME:-<unset>}"
echo "candidates:$CANDIDATES"
echo "GAMEDIR: ${GAMEDIR:-<not found>} GDK: $PYCHESS_GDK AUDIO: $PYCHESS_AUDIO WESTON: $PYCHESS_WESTON"

if [ -z "$GAMEDIR" ]; then
  echo "ERROR: data/pychess not found in any candidate directory."
  exit 1
fi
cd "$GAMEDIR" || { echo "ERROR: cannot cd to $GAMEDIR"; exit 1; }
chmod +x runtime/bin/python3 runtime/bin/python3.13-real \
  runtime/ld-linux-aarch64.so.1 runtime/bin/gdk-pixbuf-query-loaders \
  runtime/bin/gdk-pixbuf-query-loaders-real data/pychess 2>/dev/null

export HOME="$GAMEDIR/home"
mkdir -p "$HOME/.config/pychess" "$HOME/.cache/fontconfig" "$HOME/.local/share"
[ -n "$sdl_controllerconfig" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -w "$gov" ] && echo performance > "$gov" 2>/dev/null
done

# --- Config sembrada solo en el primer arranque ---
# Despues manda lo que cambies dentro del juego (home/.config/pychess/config).
if [ ! -f "$HOME/.config/pychess/config" ]; then
  cat > "$HOME/.config/pychess/config" <<'EOF'
[General]
langcombo = es
show_tip_at_startup = False
dont_show_externals_at_startup = True
check_version_at_startup = False
show_sidepanels = False
firstName = Smok
newgametasker_playercombo = 1
taskerSkillSlider = 5
hideTabs = True
EOF
  echo "config sembrada: espanol, rival motor, nivel 5, sin paneles"
fi

# --- Entorno del runtime empaquetado ---
# OJO: NO exportar LD_LIBRARY_PATH en el lanzador (glibc empaquetada
# contaminaria pkill/gptokeyb/westonwrap del firmware, leccion PokerTH
# v1.2). Las libs llegan solo al cliente: loader --library-path del
# wrapper runtime/bin/python3 y WRAPPED_LIBRARY_PATH de westonwrap.
RT="$GAMEDIR/runtime"
export PYTHONHOME="$RT"
export PYTHONDONTWRITEBYTECODE=1
export PYCHESS_PYTHONBIN=python3
export GI_TYPELIB_PATH="$RT/lib/girepository-1.0"
export GDK_PIXBUF_MODULEDIR="$RT/lib/gdk-pixbuf-2.0/2.10.0/loaders"
export GDK_PIXBUF_MODULE_FILE="$HOME/.cache/pixbuf-loaders.cache"
"$RT/bin/gdk-pixbuf-query-loaders" > "$GDK_PIXBUF_MODULE_FILE" 2>/dev/null
echo "pixbuf loaders cache: $(grep -c '^"' "$GDK_PIXBUF_MODULE_FILE" 2>/dev/null) entradas"
export GTK_PATH="$RT/lib/gtk-3.0"
export XDG_DATA_DIRS="$RT/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
sed "s|@GAMEDIR@|$GAMEDIR|g" "$RT/etc/fonts/fonts.conf.template" > "$HOME/.cache/fonts.conf"
export FONTCONFIG_FILE="$HOME/.cache/fonts.conf"
export LOCPATH="$RT/lib/locale"
export LANG=es_ES.UTF-8
export LC_ALL=es_ES.UTF-8
export LANGUAGE=es
export GSETTINGS_BACKEND=memory
export GDK_GL=disable
export NO_AT_BRIDGE=1
export PYCHESS_NO_SPLASH=1
if [ "$PYCHESS_AUDIO" = "dummy" ]; then export PYCHESS_AUDIO=dummy; else unset PYCHESS_AUDIO; fi
export PATH="$RT/bin:$PATH"
WRAPPED_LIBRARY_PATH="$RT/lib/aarch64-linux-gnu"
export WRAPPED_LIBRARY_PATH

# --- WestonPack ---
weston_dir=/tmp/weston
weston_runtime="weston_pkg_0.2"
if [ -n "$ESUDO" ] || [ -f "$controlfolder/libs/${weston_runtime}.squashfs" ]; then
  $ESUDO mkdir -p "${weston_dir}"
  if [ ! -f "$controlfolder/libs/${weston_runtime}.squashfs" ]; then
    if [ ! -f "$controlfolder/harbourmaster" ]; then
      echo "ERROR: WestonPack runtime missing and no harbourmaster."
      type pm_message >/dev/null 2>&1 && pm_message "This port requires the latest PortMaster to run, please go to https://portmaster.games/ for more info."
      sleep 5
      exit 1
    fi
    $ESUDO $controlfolder/harbourmaster --quiet --no-check runtime_check "${weston_runtime}.squashfs"
  fi
  if [[ "$PM_CAN_MOUNT" != "N" ]]; then
    $ESUDO umount "${weston_dir}" 2>/dev/null
  fi
  $ESUDO mount "$controlfolder/libs/${weston_runtime}.squashfs" "${weston_dir}"
fi

GPTK_PID=""
cleanup() {
  [ -n "$GPTK_PID" ] && kill "$GPTK_PID" 2>/dev/null
}
trap cleanup EXIT INT TERM
pkill -f "gptokeyb.*pychess" 2>/dev/null
if [ -n "$GPTOKEYB" ]; then
  $GPTOKEYB "python3" -c "$GAMEDIR/pychess.gptk" &
  GPTK_PID=$!
elif command -v gptokeyb >/dev/null 2>&1; then
  gptokeyb "python3" -c "$GAMEDIR/pychess.gptk" &
  GPTK_PID=$!
else
  echo "WARNING: gptokeyb not found; gamepad will not work."
fi

type pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$RT/bin/python3.13-real"

# Sin ";" ni espacios en valores pasados a westonwrap (re-evalua sin
# comillas; leccion PokerTH v1.5). PYCHESS_WESTON se parte a proposito
# en sus 4 palabras: backend renderer shell gl_library.
run_once() {
  echo "--- launching PyChess 640x480 WestonPack $PYCHESS_WESTON GDK_BACKEND=$PYCHESS_GDK ---"
  echo "Bienvenida: A empieza partida contra el motor. Cruceta casilla, A elige/mueve, B cancela."
  if [ -x "$weston_dir/westonwrap.sh" ]; then
    $ESUDO env WRAPPED_LIBRARY_PATH="$WRAPPED_LIBRARY_PATH" \
      $weston_dir/westonwrap.sh $PYCHESS_WESTON \
      HOME="$HOME" XDG_CONFIG_HOME="$XDG_CONFIG_HOME" XDG_CACHE_HOME="$XDG_CACHE_HOME" \
      XDG_DATA_DIRS="$XDG_DATA_DIRS" PATH="$PATH" \
      PYTHONHOME="$PYTHONHOME" PYTHONDONTWRITEBYTECODE=1 PYCHESS_PYTHONBIN=python3 \
      GI_TYPELIB_PATH="$GI_TYPELIB_PATH" \
      GDK_PIXBUF_MODULEDIR="$GDK_PIXBUF_MODULEDIR" \
      GDK_PIXBUF_MODULE_FILE="$GDK_PIXBUF_MODULE_FILE" \
      GTK_PATH="$GTK_PATH" FONTCONFIG_FILE="$FONTCONFIG_FILE" \
      LOCPATH="$LOCPATH" LANG=es_ES.UTF-8 LC_ALL=es_ES.UTF-8 LANGUAGE=es \
      GSETTINGS_BACKEND=memory GDK_BACKEND="$PYCHESS_GDK" GDK_GL=disable \
      NO_AT_BRIDGE=1 PYCHESS_NO_SPLASH=1 PYCHESS_AUDIO="${PYCHESS_AUDIO:-aplay}" \
      "$RT/bin/python3" "$GAMEDIR/data/pychess" --no-version-check
    CODE=$?
    $ESUDO $weston_dir/westonwrap.sh cleanup
  else
    echo "WARNING: WestonPack not available, trying direct launch (diagnostic)."
    GDK_BACKEND="$PYCHESS_GDK" "$RT/bin/python3" "$GAMEDIR/data/pychess" --no-version-check
    CODE=$?
  fi
}

LOGMARK=$(wc -l < "$LOGFILE" 2>/dev/null || echo 0)
run_once
SEGMENT=$(tail -n +"$((LOGMARK+1))" "$LOGFILE" 2>/dev/null)
if [ "$PYCHESS_GDK" != "wayland" ] && ! echo "$SEGMENT" | grep -q "PyChess Steinitz"; then
  echo "--- sin marca de arranque con GDK x11; reintento GDK wayland ---"
  PYCHESS_GDK=wayland
  run_once
fi

if [[ "$PM_CAN_MOUNT" != "N" ]]; then
  $ESUDO umount "${weston_dir}" 2>/dev/null
fi
echo "PyChess exited with code $CODE"
cleanup
type pm_finish >/dev/null 2>&1 && pm_finish
exit $CODE
