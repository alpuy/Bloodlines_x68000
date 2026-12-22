# Bloodlines para X68000

Conversión de *Castlevania: Bloodlines* (Mega Drive, USA) a Sharp X68000. Se conserva la
lógica original del juego, que ya es código 68000, y se sustituyen las rutinas de vídeo,
sonido, mandos y arranque.

Este repositorio no contiene el juego ni imágenes ya convertidas. Para usar la conversión
hace falta la ROM original (1 MB, CRC32 `FB1EA6DF`).

## Convertir tu ROM

Descarga una de estas páginas, ábrela en el navegador y elige tu ROM (ZIP, BIN, MD o GEN). Todo
se hace en tu equipo.

| Página | Resultado |
|---|---|
| [html/parcheador_disquete.html](html/parcheador_disquete.html) | `castlevania_x68000.xdf`, disquete autoarrancable |
| [html/parcheador_disco_duro.html](html/parcheador_disco_duro.html) | ZIP con `BLOOD.X`, para ejecutar desde Human68k |

## Documentación

| Documento | Para qué sirve |
|---|---|
| [Guía de conversión](docs/guia-conversion.md) | Método reutilizable para llevar otros juegos de Mega Drive a X68000. **Empieza aquí si vas a hacer otra conversión.** |
| [Hardware: de Mega Drive a X68000](docs/hardware.md) | Equivalencias entre chips, registros usados y trampas |
| [Rendimiento](docs/rendimiento.md) | Cómo acercarse a 60 fps a 10 MHz |
| [Pruebas y lecciones](docs/pruebas-y-lecciones.md) | Cómo verificar un port y qué fallos aparecieron |
| [Arquitectura de este port](docs/arquitectura.md) | Mapa de memoria, motor, parcheador y direcciones de Bloodlines |

## Construir

Hace falta Python 3 y las binutils cruzadas para 68000 (en Debian o Ubuntu,
`binutils-m68k-linux-gnu`).

```bash
pip install -r requirements.txt
```

```bash
python3 build.py mi_rom.zip
```

En `build/` quedan `game.xdf` (disquete autoarrancable), el parche BPS y `parcheador.html`,
que aplica el parche desde el navegador. También `BLOOD.X`, el ejecutable de Human68k para
disco duro, y `parcheador_hdd.html`, que lo genera dentro de un ZIP. La versión de prueba 7 tiene CRC32 `16684A5C`.
Todo `build/` contiene material derivado del juego: está excluido en `.gitignore`.

| Carpeta | Contenido |
|---|---|
| `src/` | Motor para X68000 en ensamblador: vídeo, mandos, sonido y arranque |
| `tools/` | Análisis de la ROM, traductor de Z80 a 68000, parcheador y empaquetado |
| `test/` | Comparación con la Mega Drive, velocidad, arranque y sonido |

Controles y requisitos: [tools/LEEME.txt](tools/LEEME.txt). Pruebas: [docs/pruebas-y-lecciones.md](docs/pruebas-y-lecciones.md).

## Estado

Versión de prueba 7. Arranca y se juega en una X68000 real, pero hasta la versión 6 salían franjas
verticales a la derecha. La 7 lo intenta corregir y **falta confirmarlo**: si siguen, prueba F1-F4
durante el juego. Pasa las pruebas automáticas en px68k. Falta jugarla entera.
