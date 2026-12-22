# Arquitectura de este port

## Memoria (2 MB)

| Dirección | Contenido |
|---|---|
| `000000–0FFFFF` | Programa parcheado (incluye los vectores) |
| `100000–10FFFF` | RAM del juego (`FFxxxx` → `10xxxx`) |
| `110000–11FFFF` | Copia de la VRAM |
| `120000–121FFF` | RAM virtual del Z80 |
| `130000–` | Código del port |
| `140000–` | Variables del port y muestras ADPCM |
| `1A0000–1F0FFF` | Caché de bloques convertidos |

## Construcción

`build.py` hace todo a partir de la ROM:

1. `tools/trace.py` y `classify.py`: trazan el código y clasifican las referencias a RAM.
2. `tools/z80to68k.py`: traduce el driver de sonido, que la ROM guarda en `EC500`, a `build/zdrv.s`.
3. Se ensambla `src/port.s`, que incluye `sound.s` y el driver traducido, y se comprueba la
   alineación de las variables.
4. `tools/patchrom.py`: escribe el programa parcheado con las direcciones del motor.
5. Se monta el disquete: arranque (`src/boot.s`, 1 KB), programa y motor.
6. Se monta `BLOOD.X`: cargador (`src/hdd.s`), programa y motor en un solo `.X`. El cargador
   pasa a supervisor, copia todo a su sitio y no vuelve al DOS.
7. `tools/mkbps.py` y `mkhtml.py`: crean los dos parches y sus aplicadores.

## Qué hace el parcheador

1. Reubica las referencias a RAM confirmadas por la traza.
2. Sustituye los accesos al VDP por `jsr` o `trap`.
3. Trata los punteros de 16 bits con pequeñas rutinas en huecos de la ROM.
4. Reemplaza rutinas completas: DMA, rellenos, tablas de sprites, mapas de tiles y mandos.
5. Cambia vectores, arranque y bloqueo regional.
6. Redirige la comunicación con el Z80 a la RAM virtual.
7. Avisa de cualquier referencia al hardware sin tratar.

## Un cuadro

```
VBlank (vector 46)
 ├─ restaura los colores de la parte alta y arma los eventos de línea
 ├─ ¿la lógica anterior no ha acabado?
 │     └─ sí: rearma los efectos (323E), apunta un paso pendiente y sale
 └─ rutina VBlank original (47C), que contiene toda la lógica
       └─ tras sus transferencias: x_commit
             ├─ ¿paso atrasado? no dibuja (máximo 2 seguidos)
             ├─ lista de eventos de scroll, paleta
             ├─ sprites
             └─ celdas nuevas o que entran en pantalla  (interrumpible)

Bucle principal (3FC → x_idle)
 ├─ ¿pasos pendientes? los ejecuta ya
 ├─ números aleatorios (404), como el original
 ├─ tiles animados
 └─ celdas de fuera de la pantalla
```

## Direcciones de Bloodlines (USA)

| Dirección | Función |
|---|---|
| `0360` | Entrada tras la inicialización |
| `03FC` | Bucle principal |
| `0404` | Números aleatorios |
| `047C` | VBlank y toda la lógica |
| `04CA` | Punto donde se engancha el dibujo |
| `0858` | Lectura de mandos |
| `2422`, `24F8` | DMA |
| `323E` | Arma los efectos de línea |
| `32618`, `3269E` | Transferencia de la tabla de sprites |
| `A75C` | Escritura de mapas de tiles |
| RAM `906E` | Lógica en curso |
| RAM `9002`, `90D0` | Estado del juego (partida: 9, y 4 o más) |
| RAM `912E` | Petición de efecto de línea |

## Limitaciones conocidas

- 2-1: falta el reflejo del jugador y hay una línea morada en la orilla.
- 5-2: faltan los haces de luz.
- Scroll vertical por columnas aproximado.
- A 10 MHz el scroll por línea se actualiza cada 2 líneas.
- Una sola muestra digital a la vez; timbre FM parecido, no idéntico.
