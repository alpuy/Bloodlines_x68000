# Guía para convertir juegos de Mega Drive a X68000

Método que salió de convertir *Bloodlines*. Lo marcado como **[medido]** se comprobó en este
proyecto; el resto son recomendaciones a partir de esa única experiencia.

## 1. La idea

Las dos máquinas llevan un 68000, así que la lógica se ejecuta tal cual. No se reescribe el
juego: se parchea el binario para que cada acceso al hardware de Mega Drive llame a una capa
propia.

```
lógica original (casi intacta)
   │  escribe en el "VDP", lee "mandos", pide "sonidos"
   ▼
capa de conversión: mantiene una copia de VRAM, CRAM, VSRAM y registros
   ▼
hardware del X68000
```

En Bloodlines cambiaron 8.215 bytes de 1 MB **[medido]**. El trabajo está en la capa, no en
el juego.

## 2. ¿Es buen candidato?

| Pregunta | Favorable | Problemático |
|---|---|---|
| CPU por cuadro que usa la lógica | < 60 % de un cuadro a 10 MHz | Ya satura la Mega Drive |
| Acceso al VDP | Pocas rutinas comunes | Escrituras repartidas y calculadas |
| Efectos de línea | Scroll y paleta en zonas concretas | Muchos cambios por línea |
| Prioridad de tiles | Poco usada | Muchos tiles prioritarios distintos |
| Animación de tiles | Pocos tiles por cuadro | Fondos enteros animados |
| Sombra/realce (*shadow/highlight*) | No se usa | Imprescindible para jugar |
| Sonido | Driver Z80 autónomo y pequeño | PCM continuo mezclado por software |
| Tamaño | ROM hasta 1 MB | Más de 1 MB: no cabe en 2 MB junto a la capa |

Mide lo primero antes de empezar. Un cuadro a 10 MHz son unos 166.000 ciclos, y en Mega
Drive unos 128.000. En Bloodlines la lógica sola gasta entre 45.000 y 106.000 **[medido]**.

## 3. Orden de trabajo

1. **Dos emuladores instrumentables**, uno por máquina, controlados por script: avanzar
   cuadros, leer memoria, pulsar botones y capturar pantalla.
2. **Desensamblar por traza**, siguiendo saltos y tablas desde los vectores. Separa código de
   datos; buscar patrones a ciegas da falsos positivos.
3. **Medir el juego original**: modos de scroll, sprites por cuadro, tiles prioritarios,
   colores, bytes de DMA e interrupciones de línea. De aquí sale el reparto de planos.
4. **Reubicar la RAM** (sección 4).
5. **Interceptar el VDP** (sección 5) con una capa que solo guarde el estado, sin dibujar.
   Si la lógica avanza igual que en la original, la base es sólida.
6. **Dibujar bien, aunque sea lento.** Compara cada zona con la Mega Drive.
7. **Mandos y arranque real.** Prueba pronto el disquete completo.
8. **Sonido.**
9. **Optimizar** con datos ([rendimiento](rendimiento.md)).
10. **Empaquetar como parche** (sección 7).

Trabaja con saltos directos a cualquier zona. Sin eso, cada prueba cuesta minutos y se
acaban probando solo las primeras pantallas.

## 4. Reubicar la RAM

La Mega Drive tiene la RAM en `FF0000–FFFFFF`; en el X68000 esa zona es ROM. Hay que moverla,
aquí a `100000–10FFFF`.

- **Punteros de 32 bits** (`00FFxxxx`): se cambia la palabra alta. Parchea solo los que la
  traza confirma como operandos, o tablas revisadas a mano.
- **Direcciones cortas** (`(xxxx).w` con signo): `8000–FFFF` se extiende a `FFFFxxxx`. No
  admite un cambio de palabra alta porque la instrucción no la lleva.
- **Punteros guardados en 16 bits.** Es la trampa principal: `movea.w` extiende el signo y
  da `FFFFxxxx`. Sustituye la instrucción por una llamada a un trozo que haga la carga y
  sume la base. Si el original apila punteros de 16 bits, apílalos de 32 y revisa el cuadro
  de pila.
- **Valores que parecen direcciones**: máscaras como `00FF00FF` o `00FFFFFF`. Exclúyelas.

Instrumenta el emulador para registrar todo acceso fuera de las zonas válidas (*lint*). Es
la forma más rápida de encontrar punteros sin reubicar.

## 5. Interceptar el hardware

Elige la técnica según el espacio de la instrucción original:

| Técnica | Tamaño | Cuándo |
|---|---|---|
| `jsr abs.l` | 6 bytes | `move.w dN,VDP`: ocupa exactamente lo mismo |
| `trap #n` | 2 bytes | Instrucciones con operandos inmediatos |
| Línea A (`$Axxx`) | 2 bytes | Sitios muy cortos, o cuando se acaban los traps |
| `jmp` al inicio | 6 bytes | Sustituir una rutina entera (DMA, sprites, mandos) |
| `nop` | — | Esperas de estado y peticiones de bus del Z80 |

**Buena práctica:** que el `trap` ocupe solo el código de operación y lea los operandos
originales desde el PC apilado. Así funciona aunque el juego modifique esos operandos en
tiempo de ejecución, y el parche es de 2 bytes.

**Buena práctica:** sustituye rutinas completas donde haya bucles. Un `trap` por palabra en
una copia grande cuesta demasiado.

**Buena práctica:** antes de cada parche, comprueba los bytes que esperas encontrar y aborta
si no coinciden. Al final, lista las referencias al hardware que han quedado sin tratar.

## 6. Decisiones que conviene tomar pronto

- **Reparto de planos.** Condiciona todo el motor. Opciones en [hardware](hardware.md).
- **Estado sombra completo.** Guarda VRAM, CRAM, VSRAM y registros aunque no se usen aún.
- **Velocidad lógica y dibujo separados.** El juego debe avanzar 60 pasos por segundo aunque
  no se dibujen todos. Añadirlo tarde obligó a rediseñar el motor.
- **Presupuesto de memoria.** Con 2 MB y una ROM de 1 MB queda algo menos de 1 MB para RAM
  del juego, VRAM sombra, código, PCM y cachés.
- **CPU objetivo.** Desarrolla y mide a 10 MHz desde el principio. A 25 MHz no se ven los
  problemas de velocidad **ni ciertos fallos de imagen**.

## 7. Distribución

Distribuye solo la diferencia y tu propio código, nunca la ROM ni la imagen convertida.

- El formato BPS verifica el origen y el resultado con CRC32.
- Un aplicador en una sola página HTML evita instalar nada.
- Comprueba que todos los aplicadores dan una imagen **idéntica byte a byte** y que rechazan
  una ROM equivocada.
- Cuidado con lo derivado: un desensamblado o un driver traducido automáticamente siguen
  siendo material del juego original. Conviene publicar la herramienta que lo genera a
  partir de la ROM del usuario, no el resultado.

## 8. Lista de comprobación

- [ ] La traza cubre el código y las zonas sin cubrir están revisadas
- [ ] Todos los `movea.w` con punteros están tratados
- [ ] Ninguna referencia a `C000xx`, `A1xxxx` o `A0xxxx` sin tratar
- [ ] *Lint* de accesos a cero en todas las zonas, incluidos los de palabra a dirección impar
- [ ] Probado en un emulador estricto (XM6), no solo en uno permisivo
- [ ] Comparación de imagen con la original en todas las zonas, a 10 y a 25 MHz
- [ ] Velocidad medida **con el jugador en movimiento**, no parado
- [ ] Teclado y mando probados arrancando desde el disquete
- [ ] Notas y ritmo de la música comparados con la original
- [ ] Muerte, recarga, pausa y cambio de fase probados
- [ ] Probado con la ROM de arranque de Sharp y en una máquina real
