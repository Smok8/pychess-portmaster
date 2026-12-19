# 🔨 BUILD — PyChess PortMaster v1.3.1

Resumen reproducible; el detalle completo, fallos por versión y
pruebas están en [COMO-SE-HIZO.md](COMO-SE-HIZO.md).

1. Fuente oficial PyChess 1.2.0 (`github.com/pychess/pychess`).
2. Aplicar `patches/portmaster.patch`: cursor de casilla con cruceta
   reutilizando el clic del ratón, teclas de mando, encaje 640×480,
   bienvenida de una tarea, botón Online FICS invitado, foco visible
   y A pulsa el control sombreado, recorte de dependencias
   (GtkSourceView/GStreamer fuera, sonido por `aplay`).
3. Bundle aarch64 en contenedor Debian trixie: Python 3.13 + GTK3/
   PyGObject recortados, locale `es_ES.UTF-8` real generado con
   `localedef` (sin él los menús salen en inglés), base MIME
   compartida, cierre `ldd` sin libGL/libEGL/libGLX, loader+glibc
   propios entrando solo por `--library-path` (nunca exportar
   `LD_LIBRARY_PATH` en el lanzador: envenena los binarios del
   firmware, lección v1.1/PokerTH).
4. Presentación con WestonPack `drm gl kiosk system` (GTK dibuja con
   Xlib/cairo, sin GL; los modos headless crusty no presentan raster
   X11). `GDK_BACKEND=x11`, `GDK_GL=disable`, reintento wayland si el
   cliente muere antes de su marca de arranque.
5. Empaquetar determinista, `port.json` version=4 (esquema
   PortMaster), `reqs=["analog_2"]`, portada 640×480, pasar el
   validador autoinstall antes de entregar.

Verificación: regresión en contenedor limpio solo con el bundle
(bienvenida → partida → mover → motor responde → menús → salir),
RSS ~109–114 MB. Oracle prueba lógica de teclas/foco; rótulos
físicos, Mali/Weston y audio los confirma la consola. En la
RG40XX H probada L2/R2 no hacen nada pese a pasar en el taller:
no anunciar pestañas con gatillos hasta cazar la tecla real.

Paquete v1.3.1: MD5 `ffffcf18b33fbb46b05ca4c17f406975`.
