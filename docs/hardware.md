# Hardware: de Mega Drive a X68000

## Equivalencias

| Mega Drive | X68000 | Dificultad |
|---|---|---|
| 68000 a 7,67 MHz | 68000 a 10 MHz o más | Ninguna, pero la CPU asume trabajo del VDP |
| Planos A y B (64×32, 64×64…) | GVRAM de 256 colores (2 páginas) o BG0/BG1 | Alta |
| Ventana | Pantalla de texto (4 planos de bits) | Media |
| Sprites de 8×8 a 32×32, 80 | Sprites de 16×16, 128 | Media |
| Patrones en 64 KB de VRAM | PCG: 128 patrones de 16×16 si se usan los dos BG | Alta |
| 4 paletas de 16, 9 bits | 256 colores GRBI para gráficos y 256 para sprites/texto | Baja |
| DMA de VRAM | Copia por CPU | Media |
| HBlank | Interrupción de raster del CRTC a través del MFP | Media |
| YM2612 | YM2151 | Media |
| PCM de 8 bits por el DAC | ADPCM MSM6258 con DMA, una voz | Media |
| PSG | Sin equivalente | Bloodlines solo lo silencia |
| Z80 de sonido | No hay: lo hace el 68000 | Media |

## Vídeo

### Reparto de capas usado

De delante hacia atrás:

1. **Texto**: ventana del VDP (marcador). Se activa por líneas.
2. **Sprites y BG0/BG1**: sprites del juego. En los BG van copias de los tiles prioritarios
   de los planos A y B, para que tapen a los sprites.
3. **GVRAM página 0**: plano A.
4. **GVRAM página 1**: plano B.

Ventaja: los planos admiten cualquier tile sin límite de patrones. Coste: cambiar una celda
son 128 bytes en vez de 2.

**Alternativa:** usar BG0/BG1 como planos A y B. Una celda cuesta 2 bytes, pero solo hay 256
tiles de 8×8 distintos y compiten con los sprites por el PCG. Conviene cuando el juego usa
pocos tiles por pantalla. Decídelo contando los tiles distintos **visibles** por zona.

### Modo de pantalla

320×224 centrados, 256 colores, 31 kHz con cada línea doble:

| Registro | Valor | Nota |
|---|---|---|
| CRTC R00–R03 | 69, 6, 17, 57 | 40 columnas visibles. **R00, R02 y R03, impares** |
| CRTC R04–R07 | 517, 1, 34, 482 | 448 líneas de barrido = 224 × 2 |
| CRTC R20 (`E80028`) | `0111` | |
| `E8E007` | `0A` | Bit 1: divisor del reloj de punto. Bit 3: permiso del teclado |

La línea de raster del CRTC es `línea_del_juego * 2 + 34`.

> **Máquina real:** con 68, 7, 16, 56 (todo pares) los emuladores mostraban la imagen perfecta,
> pero en una X68000 real las páginas gráficas solo salían bien en los primeros 256 puntos; el
> resto eran columnas congeladas. Texto y sprites no fallaban. Los modos de 512 puntos de la ROM y
> los programas conocidos con este reloj usan valores impares. La corrección está **pendiente de
> confirmar en máquina real**; las teclas F1-F4 cambian de temporización para comprobarlo.

### Color

- Mega Drive `0000BBB0GGG0RRR0` → X68000 `GGGGGRRRRRBBBBBI`. Expande 3 bits a 5 repitiendo
  los altos.
- **El color `0000` es transparente** en sprites y texto. Para un negro opaco usa `0001`.
- **El índice 0 de cada paleta de sprites debe valer 0**, porque en Mega Drive ese índice
  siempre es transparente aunque su color no sea negro.
- Una tabla de 2.048 palabras convierte cualquier color con un solo acceso.

### Sprites

- Un sprite de Mega Drive se parte en trozos de 16×16. El orden de tiles por columnas es el
  mismo en las dos máquinas, así que dentro de un trozo se copia sin convertir.
- Los tamaños impares (8 o 24 puntos) con espejo necesitan corregir la posición 8 puntos.
- La tabla de sprites del VDP es una **lista enlazada**: recórrela por enlaces.
- Los patrones necesitan caché con marca de tiempo por tile, para detectar que el juego
  sobrescribió el gráfico de un sprite ya convertido.

### Modo sombra/realce
El X68000 no tiene equivalente. Dos casos resueltos en este port:

- **Sombra por zonas** (2-1): una segunda paleta a medio brillo, cambiada en el HBlank.
- **Haces de luz** (5-2): el juego oscurece todo y usa las celdas *prioritarias* de un plano
  vacío para devolver el brillo. Ese plano pasa a ser una página gráfica delante de la otra: color
  impar para mezclar con negro (mitad de brillo) y 0 para dejar ver el fondo entero. Usa la
  semitransparencia entre páginas gráficas (`VCR2`, bits `0x1E00`) y conserva el scroll por línea.

### Tabla de sprites cambiada a mitad de pantalla
El VDP guarda en una caché interna Y, tamaño y enlace, y solo la actualiza cuando se escribe en la
tabla activa. Si un HBlank cambia el registro 5, el VDP toma de la tabla nueva **solo X y el
dibujo**, y lo demás de la antigua. Bloodlines hace así el reflejo de 2-1.

### Scroll por línea y HBlank

Compara la tabla de scroll línea a línea y genera eventos solo donde cambia. Cada evento
escribe el scroll en el CRTC (dos páginas por plano en 256 colores) y en los BG, y programa
la siguiente línea.

El scroll vertical por columnas no existe en el X68000. Aquí se aproxima.

## Interrupciones

| Vector | Fuente | Uso |
|---|---|---|
| `43` | YM2151 (GPIP3) | Driver de sonido a 120 Hz |
| `46` | V-DISP (GPIP4) | VBlank |
| `4B`, `4C` | USART del MFP: error y recepción | Teclado |
| `4E` | Raster (GPIP6) | Scroll por línea y HBlank |

- En Mega Drive el VBlank es de nivel 6 y el HBlank de nivel 4. En el X68000 **todas las del
  MFP son de nivel 6**, así que los anidamientos del original hay que recrearlos bajando la
  máscara a mano.
- El arranque deja activos disquete, disco, SCC y DMA. Apágalos antes de instalar vectores.
- Apunta los vectores no usados a un `rte`.

## Teclado y mandos

- **`E8E007` mezcla cosas distintas.** Escribir solo el bit del reloj de punto borra el
  permiso del teclado (bit 3), y el teclado deja de enviar sin dar ningún error.
- **Vacía el USART al arrancar** y atiende también el vector de error. Una tecla pulsada
  durante la carga deja el receptor lleno, y no vuelve a interrumpir.
- El teclado envía códigos al pulsar y al soltar: guarda un mapa de estado.
- Un mando normal tiene 2 botones. Aquí se usan direcciones opuestas como botones extra,
  pero muchos mandos modernos no lo permiten: ofrece también teclas.
- **`E9A005` lleva a la vez la selección del mando y la frecuencia del ADPCM.** Al leer los
  mandos conserva los bits bajos, o el sonido digital sonará a otra velocidad.

## Sonido

- **Driver Z80:** se tradujo automáticamente a 68000, con registros Z80 fijos en registros
  68000 y la RAM del Z80 como bloque de memoria. Compensa si el driver es pequeño y no
  depende de contar ciclos.
- **Banderas:** el Z80 y el 68000 no las tocan en las mismas instrucciones (`move` las cambia,
  `ld` no). Guardarlas siempre es correcto pero lento. Un análisis de cuáles se leen después
  bajó los guardados de 281 a 78.
- **YM2612 → YM2151:** los operadores se parecen mucho. Cambian el tono (el YM2151 usa nota y
  fracción, no frecuencia), el orden izquierda/derecha del paneo y el LFO. El timbre queda
  parecido, no idéntico.
- **PCM → ADPCM:** se convierte todo en la carga, a 10,4 kHz y con −6 dB para no saturar. El
  MSM6258 solo tiene una voz: si el original mezcla dos, gana la última.
- **Ritmo:** usa el temporizador A del YM2151, independiente del vídeo. Así la música no se
  frena aunque baje el dibujo.
