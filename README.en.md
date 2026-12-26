# Tiempo Infinito (Infinite Time)

*[Versión en español](README.md)*

A mod for **The Walking Dead: The Telltale Definitive Series** (Steam, Windows). Choices wait until you pick one, and a key freezes the whole scene without covering the screen.

It was made for streaming: the game gives you a few seconds to decide, which leaves no time to read the options, talk them over with chat and answer.

> No story spoilers here, and none in the code.

## What it does

- **Stops the clock on choices**, with or without a visible timer, including the ones you make by acting instead of picking a line.
- **T key:** freezes the scene, voices included. Press it again to carry on from the same point.
- **Saves nothing in your save files.** Remove it and everything stays as it was.
- **Doesn't change the game's files.** It only adds its own.

Shooting, struggles and chases keep their normal time on purpose.

## Install

1. Close the game.
2. Download the project and unzip all of it.
3. Double-click `Instalar.bat`. It looks for the game in your Steam libraries.

If it can't find it, tell it where it is:

```powershell
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Ruta "X:\...\The Walking Dead The Telltale Definitive Series"
```

To remove it, double-click `Desinstalar.bat`. The installer's messages are in Spanish.

## Settings

In `TiempoInfinito\ajustes.txt`, inside the game folder:

| Setting | Values |
|---|---|
| `activado` (enabled) | `si` (yes) or `no` |
| `tecla` (key) | a letter, a number or `no` |

Don't choose while the scene is frozen: press the key to carry on, then choose.

## What has been tested

Version **0.9**. It hasn't had a full playthrough yet.

| Part | Choices | Key |
|---|---|---|
| Season 1 | Episodes 1 and 2, and half of 3 | Yes |
| 400 Days | One chapter | Same code as season 1 |
| Season 2 | The beginning | Yes |
| Season 3 | The beginning | Not tested |
| Michonne | The beginning | Not tested |
| Final season | The beginning | Yes |

If a choice slips through, open an issue with the season, the episode and the file `TiempoInfinito\registro.txt`.

## How it works

The game uses Lua 5.2 and runs `_preSystem.lua` every time it loads a scene. The mod adds a higher-priority package containing a file with that name. That file loads the mod, turns the package off for a moment and runs the game's original.

The mod then wraps some of the game's functions to watch for choices. The game measures time in several ways, so each case is handled separately:

| Case | How it is stopped |
|---|---|
| Dialogue timer (season 1) | Pauses dialogue with 0.6 s left |
| No timer: ends with the spoken line | Measures what is left of the line and does the same |
| Scene clock | The clock advances by 0 while you decide |
| Lasts as long as an animation | Sets that animation's speed to 0 |
| Time bar (seasons 2, 3, final and Michonne) | Sets the bar's speed to 0 |

Two details that took some work:

- **Freezing isn't setting time to zero.** At speed 0, the code waiting for the second key press stops too, so you could never unfreeze. It uses 0.00001.
- **The game's numbers are 32-bit.** Clocks are identified by a number worked out from their name, to avoid spoilers. A typical hash lost digits and none of them matched.

### Folders

```
juego/      what gets copied into the game folder
            juego/TiempoInfinito/tiempo_infinito.lua is the mod, in plain text
fuente/     the two startup files, readable
```

`juego/Archives` holds those two files converted to the format the game expects. This repository includes no game files and no encryption key.

## Credits

- The way time is stopped is based on [TWD Access](https://github.com/Kongster90/TWDAccess) by Kongster90 (MIT licence), an accessibility mod for blind players. Use only one of the two at a time. Note that its documentation contains spoilers.
- Made with AI assistance. The idea, the freeze key and the decisions about what it should do are mine; the code was written by Claude, from Anthropic.

A fan project, not affiliated with Telltale Games, Skybound or the trademark owners. You need to own the game.

## Licence

[MIT](LICENSE)
