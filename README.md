# Catch & Score

A falling-object game written entirely in **8088 assembly (NASM)** for DOS, built for the Computer Organization & Assembly Language course at FAST-NUCES Lahore.

Move a bucket with the arrow keys, catch the falling coins and gems to score points, and avoid the bombs. You have 2 minutes to get the highest score you can.

**Project partners:** 25L-0528 & 25L-0516

---

## Gameplay

| Object | Colour | Result |
|---|---|---|
| Small coin | Brown | +5 points |
| Gold coin | Yellow | +10 points |
| Gem | Cyan | +15 points |
| Bomb | White on red | Game over |

- The game lasts **2 minutes**, or ends immediately when the bucket touches a bomb.
- The time left is shown at the top left and the live score at the top right.
- When the game ends, the final score is shown on the end screen.

## Controls

| Key | Action |
|---|---|
| Left / Right arrow | Move the bucket |
| Enter | Start the game (start screen) and leave the program (end screen) |

## Screens

1. **Start screen:** game name, every object with its point value, the controls, and "Press Enter to Start".
2. **Game screen:** timer, score, falling objects and the bucket.
3. **End screen:** "Game Over" and the final score.

---

## Build and run

You need [NASM](https://www.nasm.us/) and DOSBox (the game was tested in DOSBox 0.74).

```
nasm project.asm -o project.com
```

Then run `project.com` inside DOSBox (mount the folder first, for example `mount c C:\path\to\folder`, then `c:` and `project`).

The program is a DOS `.com` file and uses 80x25 colour text mode.

---

## How it works

### Objects
Every object is a **3x3 block of text cells**, stored as 9 words. Each word holds one screen cell: the character in the low byte and the colour attribute in the high byte, the same layout as video memory at `0xB800`.

All cells use the upper half-block character (`0xDF`). Its top half is drawn in the foreground colour and its bottom half in the background colour, so each cell holds two coloured pixels and an object is effectively a small 3x6 pixel picture.

`drawObj` copies an object to the screen with `movsw`, 3 cells per row for 3 rows. Erasing an object is the same call with an all-blank object. The screen position is `(y * 80 + x) * 2`.

### Interrupts
| Interrupt | Purpose |
|---|---|
| INT 9 (keyboard) | Reads scan codes from port `0x60` and keeps the state of the arrow keys and Enter in flag variables. Press and release codes are handled separately, so the bucket moves smoothly while a key is held. |
| INT 8 (timer) | Counts ticks (about 18.2 per second). The routine is **chained** to the original timer routine, which keeps the system clock running. |

Both vectors are saved at the start and **restored before the program exits**.

### Game loop
The loop runs once per timer tick (about 55 ms). Each step:

1. Erase the old falling objects and the bucket.
2. Move the bucket according to the arrow-key flags (2 columns per step, kept between columns 0 and 77).
3. Every 3rd step, move all objects down one row and possibly spawn a new one.
4. Check collisions between each object and the bucket, then update the score or end the game on a bomb.
5. Draw the objects, the bucket and the score.

### Falling objects
- Up to **4 objects** can be on screen at once. Each one has a "slot" made of four parallel tables (`dropOn`, `dropX`, `dropY`, `dropType`).
- Each slot owns a **20-column band** of the screen, and an object appears in a random column inside its band, so objects never overlap sideways.
- The type is picked from a lookup table: 40% small coin, 30% gold coin, 10% gem, 20% bomb.
- The random numbers come from a simple pseudo-random generator, `seed = seed * 25173 + 13849`, started from the timer tick count when the player presses Enter, so every game is different.

### Collision
The bucket covers rows 22-24 and the columns `playerX` to `playerX + 2`. An object covers rows `y` to `y + 2` and columns `x` to `x + 2`. An object is caught when its rows have reached the bucket's rows and its columns overlap the bucket's columns.

### Timer
The game lasts 2184 ticks (120 s x 18.2). The seconds left are shown as `120 - (ticks * 5 / 91)`, because 18.2 ticks per second equals 91/5.

---

## Code overview

| Routine | What it does |
|---|---|
| `drawObj` | Draws a 3x3 object at x, y |
| `clrscr` | Clears the screen |
| `printStr` | Prints a zero-terminated string |
| `printNum` | Prints a number in decimal |
| `drawScore`, `drawTime` | Update the score and the time left |
| `startScreen`, `gameScreen`, `endScreen` | Draw the three screens |
| `timer`, `kbisr` | Timer and keyboard interrupt routines |
| `eraseDrops`, `drawDrops`, `moveDrops` | Erase, draw and move the falling objects |
| `spawnDrops`, `random` | Create new objects at random columns |
| `checkCatch` | Collision, score and bomb detection |

Parameters are passed on the stack (x, y, then the thing to draw), and every routine saves and restores the registers it uses.

---

## Notes

- The game replaces the BIOS keyboard routine while it runs and puts it back on exit. Close it with the end screen and Enter so both interrupt vectors are restored.
- Written only with the instructions and techniques from the course book, with no external libraries.
