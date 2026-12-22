# Rendimiento

Objetivo: 60 pasos por segundo a 10 MHz, unos 166.000 ciclos por cuadro.

## Resultado

59 zonas a 10 MHz con el jugador caminando, en emulador:

| | Antes de separar lógica y dibujo | Versión 4 |
|---|---|---|
| Zonas a 58 o más pasos por segundo | — | 52 |
| Zonas por debajo de 50 | 30 | 3 |
| Media | 46,7 | 57,8 |

La primera columna ya incluía una ronda de optimización; no se anotó cuántas zonas llegaban
a 58. Los datos de la versión 4 son de la batería completa
anterior al último ajuste. Ese ajuste, medido solo en cuatro zonas, subió la 2 y la 29 a 60 y
la 43 a 52.

**Pasos lógicos no es lo mismo que cuadros dibujados.** El dibujo medio es de unos 46 por
segundo: 33 zonas dibujan 50 o más, 12 entre 30 y 49, y 14 menos de 30. Publica siempre las
dos cifras.

Las zonas 47 y 59 marcan mínimos de 0 porque el jugador muere y se recarga la fase.

## Principios, por orden de impacto

### 1. No dibujes lo que no se ve
Los planos tienen 64×64 celdas y solo se ve alrededor del 28 %. Las celdas ocultas se marcan
como pendientes y se dibujan al entrar en pantalla.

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

- Zonas 24 (2-7), 28 (3-5) y 43 (4-5): la lógica sola ya gasta entre 79.000 y 105.000 ciclos.
- Recarga tras morir: domina la copia de bloques a GVRAM.
- La copia de la tabla de scroll (unos 11.000 ciclos) podría omitirse en los pasos sin dibujo.
- Pasar a los BG los planos con pocos tiles distintos.
