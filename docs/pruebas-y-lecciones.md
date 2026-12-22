# Pruebas y lecciones

## Banco de pruebas

Dos emuladores compilados como biblioteca (núcleos libretro) y controlados desde Python con
`ctypes`: Genesis-Plus-GX como referencia y px68k como destino.

Cambios hechos al px68k de pruebas:

- registro de accesos a direcciones no válidas, a la zona de programa **y de palabra a
  direcciones impares**, con el PC culpable;
- contador de ciclos por dirección, con una marca para separar el tiempo muerto;
- el teclado solo envía si el permiso de `E8E007` está activo, como debería hacer la máquina.

| Prueba | Qué detecta |
|---|---|
| Imagen lado a lado, 60 zonas, a 10 y 25 MHz | Fallos de dibujo |
| Velocidad caminando, 59 zonas | Zonas lentas y tirones |
| `hdd_test.py`: el `.X` en varias direcciones, con RAM sucia y sin memoria | Cargador de disco duro |
| Accesos no válidos | Punteros sin reubicar |
| Arranque desde disquete con teclas reales | Cargador, teclado, estado inicial |
| Correlación de notas con la original | Sonido, tono y ritmo |
| Variables de palabra y tablas en dirección impar | Error de dirección del 68000, al compilar |
| Imagen idéntica entre aplicadores, ROM errónea rechazada | Empaquetado |

### Cómo ejecutarlas

`test/setup.sh` descarga y compila los emuladores en `emu/`. Las pruebas necesitan además
`numpy` y `pillow`, y la del HTML, Node con Playwright. Construye antes el port con `build.py`.

```bash
sh test/setup.sh
```

```bash
MHZ=10Mhz python3 test/compare.py 0 60 1
```

```bash
WALK=1 python3 test/bench.py 10Mhz 5 24 43
```

```bash
python3 test/boot_test.py build/game.xdf
```

```bash
python3 test/raster_test.py 24 0 10Mhz
```

```bash
python3 test/timing_test.py
```

```bash
python3 test/sound_compare.py
```

`compare.py` recibe zona inicial, final y paso, y deja las capturas en `build/shots`. Con un
paso de 4 y cuatro inicios distintos se reparte entre cuatro procesos.

### Interpretar la comparación de imagen

El porcentaje de píxeles distintos sirve para **elegir qué mirar**, no como veredicto. Causas
legítimas de diferencia: animación desfasada, enemigos en otro punto, un fundido o la pausa.
Ante la duda, compara en varios instantes.

La zona 0 nunca llegó a estado de juego en la Mega Drive de referencia, así que su
comparación no vale. En la 25 y la 43 las dos máquinas muestran momentos distintos.

## Fallos y lecciones

| Síntoma | Causa | Lección |
|---|---|---|
| Al usuario no le respondían las teclas; en mis pruebas sí | Permiso del teclado borrado en `E8E007`; mi emulador no lo comprobaba | Un emulador permisivo oculta fallos. Prueba el camino completo |
| La versión 4 no cargaba en XM6; en px68k sí | Una tabla de bytes recorrida de 4 en 4 quedó en dirección impar. px68k devuelve 0 sin avisar; en un 68000 es un error de dirección | Alinea toda tabla y registra los accesos impares. Prueba en un emulador estricto |
| Teclado muerto si se pulsaba algo al cargar | USART lleno sin vaciar | Limpia los periféricos antes de activar interrupciones |
| Gráficos equivocados solo a 10 MHz | Trabajo aplazado sin mínimo garantizado | Compara imagen a la velocidad mínima, no solo a la máxima |
| Color del agua incorrecto con carga | El original rearma los efectos de línea en **todos** los VBlank, aunque la lógica vaya retrasada, y mi capa se lo saltaba | Antes de inventar, mira cómo trata el original ese caso |
| Agujeros y colores raros en sprites | Índice 0 con color; negro convertido en transparente | Revisa las reglas de transparencia de cada capa |
| ADPCM lento | La lectura de mandos borraba los bits de frecuencia | Los registros compartidos se modifican, no se sobrescriben |
| Error de dirección tras añadir una variable | Alineación mal puesta | Compruébalo de forma automática al compilar |
| Medidas idénticas tras un cambio | El ensamblado había fallado y se medía el binario anterior | Aborta al primer error |
| Franjas verticales a la derecha, solo en máquina real | Probable: valores pares en R00, R02 y R03 del CRTC (por confirmar) | Parte de una temporización que ya use otro programa. Si no tienes la máquina, incluye variantes que se elijan con una tecla |
| Parpadeo de colores en 2-7 a 10 MHz, no detectado hasta la versión 7 | Un paso retrasado guardaba la paleta puesta por el HBlank como si fuera la del principio | Lo que cambia el HBlank va en copia aparte. Una captura por zona no basta: cuenta cuadros malos en una secuencia (`raster_test.py`) |
| Scroll por línea perdido en todo el cuadro | Se pedía una interrupción para la línea siguiente y, si ya había pasado, la cadena se cortaba | Deja sitio detrás de las rutinas largas y salta lo que ya pasó |
| Bajón al empezar una fase | Se recortó el dibujo completo de la carga | Lo pesado va en la carga, donde no se nota |

## Límites de estas pruebas

- `BLOOD.X` se ha probado con un Human68k simulado, no con el auténtico.
- Las pruebas automáticas usan un arranque propio mínimo, no la ROM de Sharp. En XM6 solo se
  ha confirmado a mano que la versión 5 carga.
- En una máquina real se ha visto arrancar y jugar las fases 1-1 y 1-2, con franjas a la derecha.
  La corrección de la versión 7 aún no se ha probado ahí.
- Una prueba automática que camina no equivale a una partida completa.
