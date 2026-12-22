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

1. Se ensambla el motor (`port.s`, que incluye la capa de sonido y el driver traducido).
2. El parcheador (`gen.py`) lee la ROM, el resultado de la traza y los símbolos del motor, y
   escribe el programa parcheado.
3. Se comprueba la alineación de las variables.
4. Se monta el disquete: arranque (1 KB), programa y motor.
5. Se generan el BPS y el aplicador HTML.

Estos fuentes no están todavía en el repositorio.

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
