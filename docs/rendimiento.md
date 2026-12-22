# Rendimiento

Objetivo: 60 pasos por segundo a 10 MHz, unos 166.000 ciclos por cuadro.

## Resultado

59 zonas a 10 MHz con el jugador caminando, en emulador:

| | Antes de separar lógica y dibujo | Versión 5 | Versión 6 |
|---|---|---|---|
| Zonas a 58 o más pasos por segundo | — | 55 | 52 |
| Zonas por debajo de 50 | 30 | 2 | 6 |
| Media de pasos | 46,7 | 58,2 | 58,3 |
| Media de cuadros dibujados | — | 46,3 | 47,2 |
| Zonas que dibujan menos de 30 | — | 14 | 10 |

La primera columna ya incluía una ronda de optimización; no se anotó cuántas zonas llegaban
a 58. El recorrido depende de lo que le pase al jugador (si muere, la zona se recarga), así que
diferencias de 2 o 3 zonas entre versiones no son significativas. En la versión 6, cinco de las seis
zonas por debajo de 50 (2, 28, 29, 47 y 59) incluyen una carga dentro del tramo medido: ahora parte
del dibujo inicial cae después de que empiece a contar. La sexta es la 43 (4-5).

**Pasos lógicos no es lo mismo que cuadros dibujados.** Publica siempre las dos cifras.

| Cargas a 10 MHz | Versión 5 | Versión 6 | Mega Drive |
|---|---|---|---|
| Recarga de fase (cuadros) | 336-395 | 86-131 | 57-118 |
| Imagen visible al entrar en 28 y 29 (cuadros) | 328-336 | 84-93 | — |
| "Loading..." tras leer el disco (s) | 14,1 | 6,3 | — |

## Principios, por orden de impacto

### 1. No dibujes lo que no se ve
Los planos tienen 64×64 celdas y solo se ve alrededor del 28 %. Las celdas ocultas se marcan
como pendientes y se dibujan al entrar en pantalla.

**Con la pantalla apagada, no dibujes nada.** Los juegos la apagan para cargar y reescriben los
mapas varias veces. Aquí eso suponía 45 millones de ciclos de dibujo invisible por carga. Ahora
los cambios quedan en cola; al encenderse se rehacen las listas de una vez, se dibuja lo visible
y solo entonces se muestra la imagen.

### 2. Separa la lógica del dibujo
Si un paso se retrasa, el siguiente se ejecuta sin dibujar, con un máximo de 2 seguidos. El
juego mantiene su velocidad y lo que baja es la fluidez.

### 3. Aprovecha el tiempo muerto
El bucle principal del juego solo espera al VBlank. Ahí se dibujan los tiles animados y se
adelantan celdas de fuera de la pantalla. El trabajo se hace en pasos de una celda para poder
ceder enseguida.

> **Trampa:** el trabajo aplazado al tiempo muerto necesita un mínimo garantizado. En las
> zonas cargadas no hay tiempo muerto, la cola no avanzaba y la pantalla quedaba con gráficos
> equivocados. A 25 MHz no se notaba. Solución: vaciarla entera durante la carga y, en juego,
> forzar más pasos cuanto más atraso acumule.

### 4. Convierte una sola vez
Los bloques de 8×8 ya convertidos se guardan en una caché (2.048 entradas de 162 bytes)
indexada por **contenido**, no por número de tile. Así una animación que repite fotogramas
acierta siempre.

Lo mismo vale para el sonido: el codificador ADPCM por tablas (una fila por tamaño de paso, con
la predicción en 16 bits para que el desborde lo detecte la bandera V) es unas 3 veces más rápido
que comparar y restar, con la misma calidad.

### 5. Detecta cambios baratos
- Marca de tiempo por tile en vez de comparar gráficos.
- Paleta: convierte solo los colores que cambian. Si el juego cambia la paleta a mitad de
  pantalla, usa **una caché por banda**; con una sola, las dos bandas se invalidan mutuamente
  en cada cuadro. En la zona 24 bajó de 15.100 a 6.100 ciclos.

### 6. Una rutina de raster mínima
Con el scroll por línea hay hasta 224 interrupciones por cuadro, así que cada ciclo se
multiplica. Precalcula la siguiente línea y elige el manejador cambiando el vector, no con
comparaciones dentro. En CPU lenta se actualiza cada 2 líneas.

### 7. Rutas rápidas para el caso común
La mayoría de sprites caben en un trozo de 16×16: tienen su propia rutina sin bucles.

## Adaptarse a la CPU

La velocidad se mide al arrancar contando vueltas de bucle en un cuadro: 5.000 a 10 MHz, 8.000
a 16 y 12.500 a 25. Por debajo de 5.500 se activan los recortes.

## Cómo medir

- **Perfil ponderado por ciclos**, no por número de muestras de PC, y agrupado por símbolo.
- Descuenta el trabajo hecho en tiempo muerto: no cuesta velocidad.
- Mide en movimiento. Parado apenas entran celdas nuevas.
- Anota el mínimo además de la media, y mira qué lo causa.
- Mide todas las zonas tras cada cambio importante: una mejora local puede empeorar otras.

## Qué queda por mejorar

- Zonas 24 (2-7), 28 (3-5), 29, 41 y 43 (4-5): la lógica sola gasta entre 79.000 y 105.000 ciclos y
  el sonido otros 10.000. Subir de ahí exige reescribir rutinas del propio juego.
- Codificación ADPCM: 3,7 de los 6,3 segundos de carga.

Probado y descartado: comparar la paleta en cada transferencia para no reescribirla. Ganaba unos
3.000 ciclos y empeoraba la imagen de 2-7.
