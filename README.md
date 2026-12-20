# ♟️ PyChess para PortMaster v1.3.1 — EXPERIMENTAL

📸 **Capturas del port (640×480):**

![Tablero](screenshots/screenshot.png)
![Portada](screenshots/cover.png)

Ajedrez libre en español y solo con mando: local contra el motor integrado y online en FICS (freechess.org) como invitado.
Port de **Smok**, publicado como experimental en https://t.me/smok008/398 para consolas PortMaster aarch64 (diseñado para
RG40XX H: H700, Mali-G31, 1 GB RAM, 640×480, Knulli).

![PyChess original](https://pychess.github.io/images/feature-1.png)

📸 Captura del PyChess original enlazada de su
[web oficial](https://pychess.github.io/about) (GPL-3.0). Las capturas
reales del port a 640×480 van dentro del zip de la release
(`cover.png` y `screenshot.png` en la raíz del paquete).

- Juego oficial: https://pychess.github.io — código:
  https://github.com/pychess/pychess
- Versión: PyChess **1.2.0** «Steinitz», GTK3/PyGObject con
  Python 3.13 + GTK3 empaquetados (Debian trixie aarch64).
- Licencia: GPL-3.0 (ver `pychess/data/LICENSE`); licencias del
  runtime empaquetado en `pychess/runtime/licenses/`.

## Cómo jugar

1. Instala el zip con PortMaster (autoinstall) o copia `PyChess.sh`
   y la carpeta `pychess/` a `ports/`.
2. El primer arranque puede necesitar red para que PortMaster descargue
   el runtime WestonPack (`weston_pkg_0.2`).
3. En la bienvenida el foco empieza en **Empezar partida**: pulsa **A**
   y juegas con blancas contra el motor PyChess.py. Antes puedes
   cambiar tu color, el rival (humano u otro motor si lo añades) y la
   fuerza del motor (deslizador 1–20; sembrado a 5): cruceta
   arriba/abajo (o L1/R1) recorre controles, izquierda/derecha cambia
   el valor sombreado y **A pulsa el botón sombreado**.
4. En el diálogo **Partida → Nueva partida** hay más opciones
   (variantes, reloj, nivel 1–8 por jugador). Se llega con Select.
5. **Online**: botón **Online FICS (invitado)** en la bienvenida →
   Conectar. Entras en freechess.org sin cuenta (nombre GuestXXXX,
   partidas sin rating); en la sala ICS acepta/busca retos con la
   cruceta y A, o el stick derecho como ratón. Necesita Wi-Fi.
   Base de datos y aprendizaje van recortados. El sonido va por
   `aplay` del firmware si existe (`PYCHESS_AUDIO=dummy` silencia).

## Controles (rótulos de la consola)

El cursor de casilla se ve resaltado sobre el tablero. En menús la
cruceta mueve el foco GTK.

| Botón | Acción |
|---|---|
| Cruceta / stick izquierdo | En partida: cursor casilla a casilla. Fuera: arriba/abajo recorre controles, izquierda/derecha cambia el valor |
| **A** | Elegir pieza / mover. Fuera del tablero: pulsa el botón sombreado |
| **B** | Cancelar selección / atrás / cerrar diálogo |
| **X** | Deshacer jugada (fuera de partida no hace nada) |
| **Y** | Pista (o aviso si el analizador no está listo) |
| L1 / R1 | En partida: panel lateral / entrar al panel. Fuera: control anterior/siguiente |
| L2 / R2 | ⚠️ En la RG40XX H probada no hacen nada (en el taller sí recorrían pestañas/historial); no son necesarios para jugar |
| Select | Menú (muestra las barras) |
| Start | En partida: pausa/reanuda el reloj. Fuera: mostrar/ocultar barras |
| Stick derecho + R3 | Cursor de ratón + clic (respaldo) |
| Select + Start | Salir del port |

Salir también desde el menú: Select → Partida → Quit.

## Ajustes editables

- En el juego: color, rival, fuerza, tema de piezas (recorte incluido:
  Cburnett, Merida, Makruk, Sittuyin), reloj, idioma. La configuración
  vive en `pychess/home/.config/pychess/config` y sobrevive a
  reinstalar encima. La semilla del primer arranque (español, rival
  motor, nivel 5, sin paneles laterales) solo se escribe si no existe.
- En `PyChess.sh`: `PYCHESS_GDK=x11|wayland` (defecto x11; si el
  cliente muere antes de arrancar, reintenta solo con wayland),
  `PYCHESS_AUDIO=aplay|dummy`, `PYCHESS_WESTON` (modo westonwrap,
  defecto `drm gl kiosk system`: GTK dibuja con Xlib/cairo, sin GL).
- Log de arranque: `pychess/log.txt`.

## Versiones

- v1.3.1 (2026-12-19): igual que v1.3, sin nombre real en un comentario.
- v1.3 (2026-12-19): controles de botones arreglados. En hardware los
  botones se sombreaban pero A no los pulsaba (Return en GTK solo
  activa el botón por defecto): ahora A pulsa el control sombreado,
  cruceta arriba/abajo y L1/R1 recorren controles en bienvenida y
  diálogos, izquierda/derecha cambia valores, B cancela diálogos,
  L2/R2 historial con PageUp/PageDown (coma/punto no llegaban),
  Start pausa el reloj, X fuera de partida ya no abre el menú y
  foco con contorno amarillo visible y pestañas navegables con L2/R2.

- v1.2 (2026-12-19): portada nueva, botón Online FICS
  (invitado) en la bienvenida con diálogo simplificado, pestañas
  de base de datos/aprendizaje ocultas. Local confirmado en
  RG40XX H por el probador; online pendiente de su prueba.
- v1.1 (2026-12-19): arreglo de arranque en hardware. Dentro de
  westonwrap el entorno (LD_PRELOAD crusty + LD_LIBRARY_PATH de
  Weston) mataba el `dirname` externo del wrapper de Python, la ruta
  del loader quedaba `/ld-linux-aarch64.so.1` y el juego no arrancaba.
  Wrappers solo con builtins del shell y limpieza de LD_PRELOAD/
  LD_LIBRARY_PATH para los procesos hijos.
- v1 (2026-12-19): primera versión. Bienvenida de una sola tarea,
  tablero casi a pantalla completa, cursor de casilla con cruceta,
  español sembrado, motor Python integrado, recorte de dependencias
  (sin GStreamer ni GtkSourceView; sonido por aplay). Probado en
  servidor ARM con mando falso (teclado) recorriendo bienvenida →
  partida → mover → cancelar → panel → menú → salir; pendiente la
  confirmación en RG40XX H real (Weston drm, rótulos físicos, audio).

## 🧠 El motor y el original

El motor es el integrado que trae PyChess de serie (upstream, en
Python; no es un motor hecho para este port): fuerza 1–20, libro de
aperturas y base ECO.
PyChess trae variantes (Chess960, Crazyhouse, atómico…), pistas y
análisis y, en el original, soporte UCI/CECP para motores como
Stockfish. Online FICS como invitado probado en consola como
observador; jugar online queda por pulir.

## 🛠️ Cómo se hizo

Documentación completa y reproducible: [COMO-SE-HIZO.md](COMO-SE-HIZO.md)
y [BUILD.md](BUILD.md). Parche en `patches/portmaster.patch`.
