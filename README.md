# Tiempo Infinito

*[English version](README.en.md)*

Mod para **The Walking Dead: The Telltale Definitive Series** (Steam, Windows). Las decisiones esperan hasta que eliges, y una tecla congela la escena entera sin tapar la pantalla.

Nació para jugar en directo: el juego da unos segundos para decidir, y así no hay forma de leer las opciones, comentarlas con el chat y contestar.

> Aquí no se cuenta nada de la historia, tampoco en el código.

## Qué hace

- **Para el tiempo de las decisiones**, tengan contador en pantalla o no, y también cuando se decide actuando en vez de eligiendo una frase.
- **Tecla T:** congela la escena, voces incluidas. Otra pulsación y sigue donde estaba.
- **No guarda nada en tus partidas.** Lo quitas y todo sigue igual.
- **No toca los archivos del juego.** Solo añade los suyos.

Los disparos, forcejeos y huidas conservan su tiempo a propósito.

## Instalar

1. Cierra el juego.
2. Descarga el proyecto y descomprímelo entero.
3. Doble clic en `Instalar.bat`. Busca el juego en tus bibliotecas de Steam.

Si no lo encuentra, dile dónde está:

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Ruta "X:\...\The Walking Dead The Telltale Definitive Series"
```

Para quitarlo, doble clic en `Desinstalar.bat`.

## Ajustes

En `TiempoInfinito\ajustes.txt`, dentro de la carpeta del juego:

| Ajuste | Valores |
|---|---|
| `activado` | `si` o `no` |
| `tecla` | una letra, un número o `no` |

Con la escena congelada no elijas: pulsa la tecla para seguir y luego elige.

## Qué está probado

Versión **0.9**, todavía sin una partida completa de principio a fin.

| Parte | Decisiones | Tecla |
|---|---|---|
| Temporada 1 | Episodios 1 y 2, y mitad del 3 | Sí |
| 400 Days | Un capítulo | Mismo código que la temporada 1 |
| Temporada 2 | El principio | Sí |
| Temporada 3 | El principio | Sin probar |
| Michonne | El principio | Sin probar |
| Temporada final | El principio | Sí |

Si se te escapa una decisión, abre una incidencia con la temporada, el episodio y el archivo `TiempoInfinito\registro.txt`.

## Cómo funciona

El juego usa Lua 5.2 y ejecuta `_preSystem.lua` cada vez que carga una escena. El mod añade un paquete con más prioridad que contiene un archivo con ese nombre. Ese archivo carga el mod, apaga el paquete un instante y ejecuta el original del juego.

Dentro, el mod envuelve algunas funciones del juego para vigilar las decisiones. No hay una sola forma de medir el tiempo, así que cada caso va por su lado:

| Caso | Cómo se para |
|---|---|
| Contador de diálogo (temporada 1) | Pausa los diálogos cuando quedan 0,6 s |
| Sin contador: se acaba con la frase | Mide lo que queda de la frase y hace lo mismo |
| Reloj de la escena | El reloj avanza 0 mientras decides |
| Dura lo que una animación | Pone esa animación a velocidad 0 |
| Barra de tiempo (temporadas 2, 3, final y Michonne) | Pone la barra a velocidad 0 |

Dos detalles que costaron:

- **Congelar no es poner el tiempo a cero.** Con velocidad 0 también se para el código que espera la segunda pulsación, y no habría forma de descongelar. Se usa 0,00001.
- **Los números del juego son de 32 bits.** Los relojes se identifican con un número calculado a partir de su nombre, para no destripar la historia. Con un cálculo de los habituales se perdían cifras y no coincidía ninguno.

### Carpetas

```
juego/      lo que se copia a la carpeta del juego
            juego/TiempoInfinito/tiempo_infinito.lua es el mod, en texto normal
fuente/     los dos archivos de arranque, legibles
```

En `juego/Archives` están esos dos archivos convertidos al formato que espera el juego. Este repositorio no incluye ningún archivo del juego ni su clave de cifrado.

## Créditos

- La forma de parar el tiempo se basa en [TWD Access](https://github.com/Kongster90/TWDAccess), de Kongster90 (licencia MIT), un mod de accesibilidad para personas ciegas. Usa solo uno de los dos a la vez. Ojo: su documentación contiene spoilers.
- Hecho con ayuda de IA. La idea, la tecla de congelar y las decisiones sobre qué debía hacer son mías; el código lo ha escrito Claude, de Anthropic.

Proyecto de aficionado, sin relación con Telltale Games, Skybound ni los dueños de la marca. Hace falta tener el juego.

## Licencia

[MIT](LICENSE)
