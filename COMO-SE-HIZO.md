# PyChess a PortMaster — cómo se hizo

Porter público: **Smok**. Destino: RG40XX H (Allwinner H700, Mali-G31,
1 GB RAM, 640×480, Knulli, doble stick). Fecha: 2026-12-19.
Estado: v1.3.1 experimental publicada en @smok008/398 el 2026-12-19 tras prueba en RG40XX H.

## 1. Verificaciones previas

- **Upstream**: PyChess **1.2.0** «Steinitz», repo oficial
  `pychess/pychess`, fuente clonada en `src/` y procesada con la
  aceptación expresa del usuario. GTK3/PyGObject, motor Python
  integrado (CECP, `lib/pychess/Players/PyChess.py`), variantes,
  libro de aperturas y base ECO.
- **Español**: `lang/es/LC_MESSAGES/pychess.po` medido: 1465/1465
  cadenas traducidas (100 %). Ojo: los `.glade` se traducen por el
  gettext de C vía `Gtk.Builder`, y glibc ignora `LANGUAGE` si el
  locale es C/POSIX: hace falta un locale `es_ES.UTF-8` real. Se
  genera con `localedef` en el bundle (`runtime/lib/locale`,
  `LOCPATH` en el lanzador) y se siembra `langcombo=es`. Sin eso la
  bienvenida salía mezclada (combos en español, menús en inglés).
- **Licencias**: GPL-3.0-or-later código y assets según upstream
  (`LICENSE` en el paquete). Runtime Debian (Python, GTK3, etc.) con
  sus `copyright` en `runtime/licenses/`. Redistribuible con créditos;
  publicar solo tras confirmación en hardware y rebuscando en la app
  de PortMaster si ya existe un port.
- **RAM**: bienvenida RSS ~109 MB, partida ~112 MB, con panel ~113 MB
  (contenedor limpio, solo el bundle). Muy por debajo de 1 GB.

## 2. Presentación: WestonPack `drm gl kiosk system`

GTK3 dibuja con Xlib/cairo, sin OpenGL. Los modos crusty headless de
PokerTH/Godot (`headless noop kiosk crusty_x11egl`) solo presentan
GL/EGL: el raster X11 no llega a pantalla (lección PokerTH v1.6,
software = negro). La wiki de Westonpack da la combinación para este
caso: `drm gl kiosk system` — «Your App does not require OpenGL, but
uses XLib to draw graphics» — y marca Knulli DRM GL System como
soportado. `GDK_BACKEND=x11` (XWayland), `GDK_GL=disable` para que
libepoxy no busque un GL que no empaquetamos. Si el cliente muere
antes de imprimir su marca de arranque (`PyChess Steinitz` en el log),
el lanzador reintenta una vez con `GDK_BACKEND=wayland`.
**Sin confirmar en la RG40XX H real**: es el riesgo principal de la POC.

## 3. Parche (`patches/portmaster.patch`, reproducible con
`work/apply-patch.py` sobre la fuente limpia)

1. **Cursor de casilla** (`BoardControl.pad_move/pad_activate/
   pad_cancel`): cruceta mueve un cursor dibujado con el resaltado
   `hover` del ratón; A reutiliza la máquina de estados del ratón
   (press+release en la casilla = clic), así validación, premove y
   diálogo de promoción son los de upstream. B cancela la selección.
   La dirección respeta la rotación del tablero (negras abajo).
2. **Teclas de mando en `Main.on_window_key_press`**: solo con la
   perspectiva de partidas delante la cruceta mueve el cursor (en
   bienvenida/menús manda el foco GTK); Return elige/mueve, Escape
   cancela o muestra barras, F6/F7 (L1/R1) panel lateral o
   perspectiva, F8 (Start) barras, F9 (Select) menú, F10 (X)
   deshacer, coma/punto (L2/R2) historial. Y = Ctrl+H pista vía gptk.
3. **Encaje 640×480**: ventana fija sin restaurar tamaño de
   escritorio, CSS compacto (12 px), al crear partida se ocultan
   menubar y toolbar (tablero ~380 px con reloj y botones de
   historial; vuelven con Start/Select), foco inicial en
   «Empezar partida», bienvenida de una sola tarea (nueva partida:
   color, rival, fuerza 1–20, empezar). Internet/base de
   datos/aprendizaje no se instancian en la POC.
4. **Recorte de dependencias**: GtkSourceView opcional (solo daba
   resaltado PGN; fallback `Gtk.TextView`), sin GStreamer (sonido
   `.wav` con el `aplay` del firmware, entorno limpio de
   `LD_LIBRARY_PATH`; `PYCHESS_AUDIO=dummy` silencia), splash
   opcional (`PYCHESS_NO_SPLASH=1`).
5. **Motor**: `PYTHONBIN` sale de `PYCHESS_PYTHONBIN` porque con el
   loader empaquetado `sys.executable` sería el loader; el lanzador
   pone un wrapper `python3` en PATH que entra por loader+glibc
   propios, y el subproceso del motor lo usa igual.
6. Datos `learn/` recortados sin romper imports
   (`LessonsPanel`/`PuzzlesPanel` toleran directorio ausente).

Cadena de botones: rótulo físico → evdev H700 → gptokeyb por posición
(a=sur=rótulo B, b=este=rótulo A, x=oeste=rótulo Y, y=norte=rótulo X)
→ teclas → parche. El `.gptk` va cruzado en los dos pares para que el
rótulo mande: A=Enter, B=Esc, X=F10, Y=Ctrl+H.

## 4. Bundle (`work/bundle-oracle.sh`, Oracle ARM, Docker trixie)

`pychess/data/` (15 MB): `lib/`, `glade/` (fondo reducido a 800 px),
piezas Cburnett/Merida/Makruk/Sittuyin (las dos últimas se cargan al
importar), tableros, banderas, sonidos `.wav`, `lang/es` compilado,
`pychess_book.bin`, `eco.db` generado con `pgn2ecodb.py`, licencias.
Fuera: `learn/` (12 MB), resto de idiomas, resto de temas de piezas,
docs/testing/devsvg.

`pychess/runtime/` (104 MB): Python 3.13 + stdlib recortada,
dist-packages (gi, cairo, sqlalchemy, pexpect, psutil, websockets,
greenlet), typelibs, loaders de gdk-pixbuf, módulos GTK, cierre
`ldd` de 111 librerías **sin libGL/libEGL/libGLX** (las pone el
sistema/WestonPack; GTK no las necesita con `GDK_GL=disable`),
loader + glibc 2.41 con NSS, iconos Adwaita recortados, DejaVu,
schemas GTK, locale es_ES y **base MIME compartida** (sin ella
gdk-pixbuf no reconoce png/jpeg: fallo cazado en contenedor limpio).
Todo stripped, sin symlinks. `LD_LIBRARY_PATH` nunca se exporta en el
lanzador: las libs llegan solo al cliente por `--library-path` del
loader (wrapper `runtime/bin/python3`) y `WRAPPED_LIBRARY_PATH`.

## 5. Pruebas por capa

- **Contenedor con paquetes del sistema** (trixie, Xvfb 640×480):
  arranque en español, bienvenida de una tarea, partida contra el
  motor, e2–e4 con cruceta+A y respuesta del motor (e5), B cancela,
  Start barras, L1 panel con historial en español, menú y salida
  Ctrl+Q. RSS 106–113 MB. Capturas en `tests/`.
- **Contenedor limpio solo con el bundle** (sin python3 ni GTK del
  sistema, `work/test-bundle.sh`): mismo recorrido completo
  (bienvenida → partida → elegir e2 → cursor e4 → mover y respuesta
  del motor → elegir d2 → B cancela → barras on/off → panel on/off →
  menú → salir `SALIO_OK`), log vacío, RSS 109–113 MB. Prueba el
  cierre de librerías, typelibs, loaders, MIME, fuentes y locale.
  No prueba WestonPack drm, Mali, rótulos físicos ni audio ALSA.
- **Paquete**: `pychess-portmaster-v1.zip`, 42.013.044 bytes,
  2.107 entradas, MD5 `2671052e48976e001384284390f33986`,
  SHA-256 `6928feef4452fcaba1c1f583984c6b0976e46bd3ce427db71b3ddf82e89351f2`.
  Determinista (`assemble.py`), validador autoinstall OK,
  `port.json` version=4 (esquema), `reqs=["analog_2"]` (hardware),
  portada 640×480 en raíz y en `pychess/`, sin GL empaquetadas,
  `bash -n` del lanzador OK. Bajo el límite de 50 MB del bot.

Fallos cazados por el camino: splash `None` al desactivarlo,
`on_gmwidg_created` vive en `PyChess` y no en `GladeHandlers`,
`GladeWidgets` sin `.get`, imports de `learn/` al recortar datos,
menús sin traducir sin locale real, png no reconocido sin base MIME.

## 6. Sin probar / pendientes de hardware

RG40XX H real: presentación Weston `drm gl kiosk system` (riesgo
principal; si sale negro, el log dirá si arrancó y el reintento
wayland si se disparó), rótulos físicos A/B/X/Y, cursor de ratón con
stick derecho en modo drm, audio `aplay`, legibilidad en 4",
descarga de WestonPack al primer arranque, kill-switch
Select+Start con proceso `python3`, diálogo de nueva partida
completo y promoción con mando. FICS/base de datos/aprendizaje:
recortados, no prometidos. Rebuscar PyChess en la app de PortMaster
antes de publicar nada.

## 7. Reproducir

```sh
# Fuente oficial pychess/pychess en src/, copia en tree/
python3 work/apply-patch.py            # parche sobre tree/
# En el Oracle ARM (Docker debian:trixie-slim, árbol en ~/mise-test/pychess):
sudo docker run --rm -v "$HOME/mise-test/pychess:/work" -w /work \
  debian:trixie-slim bash /work/work/bundle-oracle.sh
sudo docker run --rm -v "$HOME/mise-test/pychess:/work" -w /work \
  debian:trixie-slim bash /work/work/test-bundle.sh
# port/ + bundle -> zip determinista
python3 assemble.py pychess-portmaster-v1.zip
python3 ~/workspace/terminal/tools/autoinstall-check.py pychess-portmaster-v1.zip
```

`port.json` version=4 fijo (esquema PortMaster, no versión del
paquete) y validador autoinstall antes de entregar, como siempre.

## 8. v1.1 — fallo de arranque en hardware y arreglo (2026-12-19)

Log de la RG40XX H (`inbox-v1/log.txt`, MD5
`bd01d68af7dc43b6c68260cd19378260`): Weston drm arranca bien (EGL
Mali, XWayland :0, kiosk), pero el cliente muere al instante, en x11
y en el reintento wayland:

```
Segmentation fault
/userdata/roms/ports/pychess/runtime/bin/python3: 4: exec: /ld-linux-aarch64.so.1: not found
```

Causa: el wrapper `runtime/bin/python3` calculaba su ruta con el
comando externo `dirname`. Dentro de westonwrap el entorno del
comando lleva `LD_PRELOAD=.../crusty_gbm/libcrusty.so` y
`LD_LIBRARY_PATH` de Weston (se ve en el volcado de entorno del log),
y los binarios del firmware mueren con segfault/stack smashing bajo
ese entorno (también los `pkill` de la limpieza de westonwrap).
`dirname` vacío -> `cd /..` -> `DIR=/` -> exec de
`/ld-linux-aarch64.so.1`, que no existe. Fuera de westonwrap el
mismo wrapper funcionaba (la caché de pixbuf se generó con 76
entradas), y en el contenedor de pruebas se hacía `unset
LD_LIBRARY_PATH LD_PRELOAD`, por eso la regresión no lo cazó:
**probar también con el entorno que westonwrap inyecta**.

Arreglo v1.1: wrappers (`python3`, `gdk-pixbuf-query-loaders`) solo
con builtins del shell (`${SELF%/*}` en vez de `dirname`/`cd`/`pwd`)
y `unset LD_PRELOAD LD_LIBRARY_PATH` antes del exec, para que el
juego y sus hijos (motor por PATH, `aplay`) hereden entorno limpio.
El loader sigue entrando con `--library-path` propio. Generación
actualizada en `work/bundle-oracle.sh`.

Regresión en Oracle: wrapper con `dirname` envenenado (segfault) +
`LD_PRELOAD`/`LD_LIBRARY_PATH` de pega -> Python 3.13.5 OK, hijos
sin LD_PRELOAD, invocación por PATH OK; contenedor limpio completo
otra vez (bienvenida -> partida -> e2-e4 y motor -> cancelar ->
barras -> panel -> menú -> SALIO_OK, RSS ~113 MB).

Paquetes: completo `pychess-portmaster-v1.1.zip` 42.013.518 bytes,
2.107 entradas, MD5 `3f71988667c6b35bb17a0044b5b84266`, validador
OK; parche `pychess-parche-v1.1.zip` (PyChess.sh, README, port.json
y los dos wrappers) MD5 `5537b523ac02e348aae8b3d8978e9679`.
Pendiente hardware: que Weston drm presente el GTK (aún sin
confirmar; el v1 ni llegó a ejecutar Python), rótulos, audio.

## 9. v1.2 — portada, online FICS invitado (2026-12-19)

Smok confirmó en RG40XX H que v1.1 arranca y los controles se
manejan bien; pidió no tocar controles, portada sin POC y online.
Cambios: portada regenerada (sin POC en imagen ni metadatos/README),
botón «Online FICS (invitado)» en la bienvenida que autoconecta como
guest aleatorio (GuestXXXX, sin cuenta, sin rating), diálogo FICS
simplificado, tells/shouts silenciados, modal de helper predecidido,
pestañas base de datos/aprender ocultas. FICS guest probado en vivo
desde Oracle (login guest + return + quit, dos guests simultáneos
para el helper); timeseal y Wi-Fi de la consola sin probar. La sala
ICS sigue siendo la lounge de escritorio: online experimental hasta
veredicto en hardware, stick derecho como ratón de respaldo.
Regresión Oracle contenedor limpio completa, RSS ~113 MB.
Paquetes: completo MD5 c89aa8818688d26329cc7b987c658643,
parche MD5 491661322b4a005e7e904815a90cfb16, validador OK.

## 10. v1.3 — botones que se sombrean pero no se pulsan (2026-12-19)

Smok en RG40XX H: Select navega menús, Start alterna barras,
L1/R1 cambia de vista, L2/R2 no hace nada y los botones del soft
se sombrean pero no se pulsan; después añadió que las pestañas
tampoco se podían navegar. Diagnóstico probado en Oracle: A manda
Return y en GTK Return solo activa el botón por defecto, no el
enfocado (el enfocado se pulsa con Espacio); la cruceta quedaba
atrapada en el deslizador de fuerza; L1/R1 fuera de partida
cambiaba de perspectiva; L2/R2 mandaba coma/punto, que no llegaban
con el layout de la consola; X fuera de partida abría el menú GTK
(F10 es su acelerador); B sin selección mostraba barras/pestañas;
Start no pausaba el reloj; Y pista sin feedback; diálogo Nueva
partida sin B que cancele; pestañas principales/panel sin navegar.

Arreglo v1.3 (núcleo tablero cruceta+A/B intacto): A pulsa el
control sombreado (botón/combo/check, normalizando el foco interno
de los combos, que no tienen can_focus propio); cruceta
arriba/abajo y L1/R1 recorren controles en bienvenida en orden
fijo (color → oponente → fuerza → Empezar → Online → diálogo),
izquierda/derecha cambia el valor; foco con contorno amarillo;
L2/R2 = PageUp/PageDown: historial en partida, pestañas
Bienvenida/Partidas/ICS fuera (activando la perspectiva, no solo
la página), pestaña del panel con foco en el panel y pestañas del
diálogo; L1 panel on/off, R1 entra al panel, B vuelve al tablero
y sin selección cierra panel/barras; Start pausa/reanuda el reloj
con aviso; X solo deshace en partida; Y alterna pista o avisa si
el analizador no está listo; diálogo Nueva partida con A/B/cruceta/
L1/R1/L2/R2 y foco al abrirse; guardas anti-traceback al deshacer
(BoardView.playSound con shown=0, annotationPanel sin lastMove).

Regresión Oracle contenedor limpio, zip exacto, mando falso
(teclas gptokeyb) y capturas en tests/control-v13/: pestañas
L2/R2, foco bienvenida, A pulsa botón y abre diálogo, B cancela,
valores color/fuerza, X fuera sin menú, partida e2-e4 y motor,
L2/R2 historial, Y pista, Start pausa/reanuda, panel L1/R1/B,
X deshacer, menú Select, diálogo Nueva partida y B cancela,
salida limpia SALIO_OK, log sin tracebacks, RSS ~109-114 MB.
Oracle prueba lógica de teclas/foco; rótulos físicos, Weston/Mali,
audio y online quedan para la RG40XX H.

## 11. v1.3.1 — veredicto en hardware y publicación (2026-12-19)

v1.3.1 es idéntica a v1.3 salvo retirar un nombre real de un comentario
interno. Paquetes: completo MD5 `ffffcf18b33fbb46b05ca4c17f406975`,
parche MD5 `a8d8335a77f1fc15815bdb3f99029516`, validador OK.

Veredicto de Smok en la RG40XX H: entra online FICS como observador,
puede echar partidas contra el motor y configurarlas al gusto, y lo ve
bastante usable; pidió publicarlo avisando de que es experimental.
**L2/R2 no hacen nada en su consola** aunque la regresión en Oracle con
mando falso sí recorría pestañas/historial con PageUp/PageDown: la
lógica de teclas está probada, el eslabón físico gptokeyb→tecla en
Knulli no. Smok dijo que no son necesarios de momento, así que el
post publicado lo dice tal cual y no se promete esa función. Queda
como hito: averiguar qué tecla llega realmente con L2/R2 en hardware
(log de teclas) antes de volver a anunciar pestañas con gatillos.
Jugar online (no solo observar) también queda por pulir.

Publicado el 2026-12-19 en https://t.me/smok008/398 con zip debajo,
como experimental, con bloque de características del motor original
(fuerza 1–20, libro de aperturas, base ECO, variantes y soporte
UCI/CECP del original) añadido a petición de Smok. Texto exacto en
`post-telegram-publicado-v1.3.1.md`. Documentación de repo preparada
en `github-repo/` (README, COMO-SE-HIZO, BUILD, RELEASE, PASOS-WEB)
y subida a `Smok8/pychess-portmaster`.
