# TNR-iii

An 8-layer step sequencer for 16×8 iii grids, after the Yamaha Tenori-On. Draw notes on the grid
and they play back as MIDI, with each layer on its own channel. A layer can play left to right
(score), pick notes at random, drop bouncing balls that play when they hit the floor, or work as a
keyboard. It follows MIDI clock, or sends its own.

TNR-iii is a Lua port of the Tenori-On. It was written from scratch for iii, reusing TNR-p12's
design but none of its code. Neither project is connected to Yamaha.

- **Script:** `tnr.lua`
- **Runs on:** iii grids with 16×8 keys (parterre on the Open Grid, monome grids with iii)
- **Status:** tested in a desktop simulation of iii; not yet tested on hardware

---

## Getting started

![Hooking it up](tnr-setup.svg)

1. Connect what should play the notes (see [Hooking it up](#hooking-it-up)).
2. Set each synth to the MIDI channel of the layer that should play it. Layer 1 plays on
   channel 1, layer 2 on channel 2, and so on.
3. Upload `tnr.lua` from greenhouse and run it. To start it at power-up, type
   `first("tnr.lua")` in the REPL.
4. Tap a few keys on rows 2–8, then press **key 16 on row 1** (play).

---

## The main page

![Score mode](tnr-score.svg)

Row 1 holds the controls. Rows 2–8 are the notes of the **selected layer**: one column per step,
one row per pitch, with the low pitches at the bottom.

| Key | Control | What it does                                                                         |
| --- | ------- | ------------------------------------------------------------------------------------ |
| 1–8 | layers  | tap to select a layer; tap the selected layer again to mute or unmute it             |
| 9   | mode    | the selected layer's mode: score → random → bounce → play (the name shows)           |
| 10  | loop    | hold it to set the loop (score mode only; see [Loop](#loop))                         |
| 11  | anim    | the ripple drawn when a note plays: none → diamond → square → lines → cross → circle |
| 12  | half    | shows the low or high half of the 14 pitch rows (see [Two halves](#two-halves))      |
| 13  | clear   | hold it for 1 second to clear the selected layer (it brightens as you hold)          |
| 14  | set     | switches between this page and the settings page                                     |
| 15  | stop    | stops and goes back to the start; press it again while stopped for all notes off     |
| 16  | play    | play; while playing, pause; while paused, carry on from where it stopped             |

### Lights on row 1

- **Layers:** the selected layer is brightest (dimmer when muted). The other layers are dim, flash
  when they play a note, and are almost off when muted.
- **Mode (9):** gets brighter through the modes: score, random, bounce, play.
- **Loop (10):** brighter when the loop is shorter than 16 steps; off outside score mode.
- **Half (12):** dim on the low half, bright on the high half; blinks when a note plays in the
  half you can't see.
- **Play (16):** pulses on every beat while playing, blinks while paused.

Pressing a layer, mode or animation key writes its name across the grid (`L3`, `MUTE`, `RAND`,
`DIAM` …) while you hold it, and for a moment after.

### Notes and accents

In score and random modes:

- **Tap** a key to turn a note on or off. Tap several in a row to paint a line.
- **Hold** a note for about half a second to **accent** it: it lights brighter and plays louder
  (velocity +27). Hold it again to remove the accent.

| Brightness | Meaning                            |
| ---------- | ---------------------------------- |
| brightest  | playing now                        |
| bright     | an accented note                   |
| dim        | a note                             |
| faint      | the playhead's column (score mode) |

### Two halves

![The two halves](tnr-halves.svg)

TNR-p12 has 15 rows of pitches. A 16×8 grid has room for 7 under the control row, so TNR-iii keeps
**14 pitch rows** and shows 7 at a time. Key 12 flips between the low half (where it starts) and
the high half. Both halves always play, and key 12 blinks when a note plays in the hidden one.

With the default C major pentatonic in octave 3, the low half runs C3–D4 and the high half
E4–G5. Each layer has its own root, scale and octave on the settings page.

---

## Modes

Each layer has its own mode, and all eight layers play together whatever their modes are.

### Score

The playhead moves left to right through the steps and plays every note in its column, in both
halves. This is the classic Tenori-On mode.

#### Loop

![Loop editor](tnr-loop.svg)

Hold **key 10** in score mode to set which steps the layer loops over. While you hold it, the steps
inside the loop are lit faintly:

- tap a column on **rows 2–5** to set the **start** (marked on row 2);
- tap a column on **rows 6–8** to set the **end** (marked on row 8).

Each layer has its own loop, so layers of different lengths drift against each other (a 16-step
melody over a 12-step bass, for example).

### Random

![Random mode](tnr-random.svg)

Each step plays **one** lit note, picked at random from the whole layer (both halves). The note
just picked lights brightest. There is no playhead. Accents still count.

### Bounce

![Bounce mode](tnr-bounce.svg)

Each **column is a pitch**, from the layer's root at the left going up the scale (C3 to C6 with
the defaults; the floor row shows the names). Tap a key to drop a ball in that column:

- the ball falls one row per step, plays its note when it hits the **floor (row 8)**, then rises
  back to where it started, and repeats;
- the higher it starts, the longer between notes: a ball _h_ rows above the floor plays every
  2*h* steps, so balls at different heights make polyrhythms;
- tap the same key again, or tap the floor, to take the ball away.

The dim key is where the ball starts; the bright one is the ball. Half (key 12) doesn't affect
bounce mode, and the balls are kept separately from the layer's score notes, so switching modes
loses neither.

### Play

![Play mode](tnr-play.svg)

Rows 2–8 become a keyboard in the layer's scale, playing on the layer's channel with or without
the transport running:

- each key to the right is one scale step up;
- each row up is about a fourth up (2 steps in a pentatonic scale, 3 in a seven-note scale);
- the bottom-left key is the layer's root, and the root keys are lit brighter;
- key 12 moves the keyboard up an octave.

Use it to play along with the other layers, or on its own as a keyboard for a synth.

---

## Ripples

![Ripple shapes](tnr-ripples.svg)

When a note plays, a ripple can spread out from its key, as on the Tenori-On. Key 11 picks the
shape for the selected layer. Ripples show only for the selected layer, in score, random and play
modes.

---

## Settings page

![Settings page](tnr-settings.svg)

Press key 14 to open it, and again to go back. Row 1 still works here, so you can pick a different
layer with keys 1–8 and set it up without leaving the page. Rows 2–6 are for the **selected layer**;
rows 7–8 are for the whole song. Choosing something writes its name or value across the grid for a
moment.

| Row | Keys    | Setting                                                                               |
| --- | ------- | ------------------------------------------------------------------------------------- |
| 2   | 1–16    | **MIDI channel** (defaults: layer 1 on channel 1 … layer 8 on channel 8)              |
| 3   | 1–12    | **root**: C, C# … B (sharps dimmer, like a piano's black keys)                        |
| 3   | 15 / 16 | **octave** down / up (default 3: the bottom pitch row is C3, MIDI note 48)            |
| 4   | 1–16    | **scale** (see the list below; default MAJP, major pentatonic, as on TNR-p12)         |
| 5   | 1–8     | **velocity**: 20, 40, 60, 80, 100, 110, 120, 127 (default 100)                        |
| 5   | 10      | **humanize**: each note's velocity varies by up to ±8                                 |
| 5   | 13–16   | **gate**: how long notes last, as a share of a step: 25, 50, 75 or 100 % (default 50) |
| 6   | 1–8     | **step length**: 1/16, 1/8, dotted 1/8, 1/4, dotted 1/4, 1/2, dotted 1/2, 1 bar       |
| 7   | 1–16    | **tempo**: 60, 70 … 210 BPM (default 120)                                             |
| 8   | 1 / 2   | **tempo** −1 / +1 BPM, for anything in between (30–300)                               |
| 8   | 4–7     | **swing**: 50 (straight), 58, 67 or 75 %                                              |
| 8   | 9       | **clock out**: send MIDI clock, start and stop (on by default)                        |
| 8   | 11–14   | **songs** 1–4 (see [Songs](#songs))                                                   |
| 8   | 16      | **panic**: all notes off on all 16 channels                                           |

Step length slows a single layer down: a bass layer on 1/4 steps takes four bars to get through 16
steps while a 1/16 layer goes round four times. In bounce mode it sets how fast the balls move.

### Scales

| Key | Name | Scale          | Key | Name | Scale             |
| --- | ---- | -------------- | --- | ---- | ----------------- |
| 1   | MAJ  | major          | 9   | MMIN | melodic minor     |
| 2   | MIN  | natural minor  | 10  | MAJP | major pentatonic  |
| 3   | DOR  | dorian         | 11  | MINP | minor pentatonic  |
| 4   | PHR  | phrygian       | 12  | BLU  | blues             |
| 5   | LYD  | lydian         | 13  | WHL  | whole tone        |
| 6   | MIX  | mixolydian     | 14  | PDOM | phrygian dominant |
| 7   | LOC  | locrian        | 15  | HUNG | hungarian minor   |
| 8   | HMIN | harmonic minor | 16  | DIM  | diminished        |

Changing the scale or root doesn't move your notes: they stay on the same rows and play the new
scale's pitches. Pentatonic scales are the Tenori-On's trick, since nothing you draw sounds wrong;
try MINP or DOR for something darker.

### Songs

The grid keeps four songs. Each holds all eight layers with their notes, modes, loops and
settings, plus the tempo, swing and clock-out setting. The current song is lit brightest on row 8;
songs that have been saved are dimmer, and empty slots almost off.

- Tap another song to switch to it. The song you leave is saved first.
- Switching to an **empty** slot copies the current song into it, so tap an empty slot to start a
  variation of what you have.

Changes are saved about two seconds after the last one, **but only while the transport is
stopped**, because writing to the grid's flash memory can make the timing stutter. Press stop
before unplugging the grid if you've changed things while playing.

---

## Hooking it up

- **Computer or DAW:** connect the grid over USB. It shows up as a class-compliant MIDI device.
  Put each layer's channel on a different instrument track.
- **norns:** connect the grid to norns over USB and pick it as a MIDI device in a script that
  plays incoming MIDI notes through a voice or engine. With one layer per channel you can play
  several voices at once if the script takes notes on several channels.
- **Hardware synths:** on parterre, use the TRS MIDI jack (see parterre's README for the type A /
  type B wiring). On other grids, a USB MIDI host box turns the grid's USB MIDI into DIN.

### Clock

- With nothing sending clock, TNR-iii runs on its own tempo and, with **clock out** on, sends MIDI
  clock and start / stop / continue, so drum machines and sequencers can follow it.
- When MIDI clock **arrives**, it follows that instead: start, stop and continue from the other
  device start, pause and carry on the sequencer. The tempo setting is ignored while it follows.
  If the clock stops arriving for a second, it pauses and goes back to its own clock.
- Swing still works when following clock.

---

## Differences from TNR-p12

| TNR-p12 (Plinky 12)                | TNR-iii (16×8 grid)                                             |
| ---------------------------------- | --------------------------------------------------------------- |
| 15 pitch rows, all visible         | 14 pitch rows, 7 visible at a time (key 12 flips the half)      |
| control row at the bottom          | control row at the top, as in the other scripts here            |
| built-in synth plus MIDI           | MIDI only; each layer has its own channel, root, scale, octave  |
| velocity from finger pressure      | velocity per layer, accents by holding a note, humanize         |
| C major pentatonic for every layer | 16 scales, any root and octave, per layer                       |
| one step length                    | step length per layer, swing, gate length                       |
| save / load page                   | four song slots, saved automatically while stopped              |
| bounce shares the score notes      | bounce balls kept separately, so switching modes loses nothing  |
| play mode: rows are pitches        | play mode: a keyboard in the layer's scale, rows a fourth apart |

---

## Notes

- **Polyphony:** there's no voice limit. A score column can play up to 14 notes at once on one
  channel, so a monophonic synth will only play one of them.
- **Note offs:** each note gets its note off after its gate length. Stopping or pausing turns
  every playing note off. If a note keeps sounding anyway (a cable pulled mid-note), press stop
  twice or use panic on the settings page.
- **Retriggering:** if a layer plays a note that is still sounding on the same channel, it sends
  the note off first, so synths hear a fresh note.
- `tnr-layout.py` redraws the pictures in this manual: `python tnr-layout.py <output folder>`.
- **Credits:** the design is inspired by okyeron's TNR-p12, which credits the Yamaha Tenori-On hardware, Pika
  Blue and Chris Pirillo's Tenori-Online. The scale list, the small font and the settings page
  layout come from [isokey](../isokey/).
