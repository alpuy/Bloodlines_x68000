# Bloodlines para X68000

Conversión de *Castlevania: Bloodlines* (Mega Drive, USA) a Sharp X68000. Se conserva la
lógica original del juego, que ya es código 68000, y se sustituyen las rutinas de vídeo,
sonido, mandos y arranque.

Este repositorio no contiene el juego ni imágenes ya convertidas. Para usar la conversión
hace falta la ROM original (1 MB, CRC32 `FB1EA6DF`).

## Documentación

| Documento | Para qué sirve |
|---|---|
| [Guía de conversión](docs/guia-conversion.md) | Método reutilizable para llevar otros juegos de Mega Drive a X68000. **Empieza aquí si vas a hacer otra conversión.** |
| [Hardware: de Mega Drive a X68000](docs/hardware.md) | Equivalencias entre chips, registros usados y trampas |
| [Rendimiento](docs/rendimiento.md) | Cómo acercarse a 60 fps a 10 MHz |
| [Pruebas y lecciones](docs/pruebas-y-lecciones.md) | Cómo verificar un port y qué fallos aparecieron |
| [Arquitectura de este port](docs/arquitectura.md) | Mapa de memoria, motor, parcheador y direcciones de Bloodlines |

## Estado

Versión de prueba 4. Probado solo en emulador (px68k) con un arranque propio: **falta
probarlo con la ROM de arranque de Sharp y en una máquina real**.
