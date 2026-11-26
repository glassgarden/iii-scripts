# isokey

An isomorphic MIDI keyboard for 16×8 iii grids. Seven rows of notes in fourths cover about four
octaves. You can play chromatically or stay in a key, with diatonic chords, sustain, humanized
velocity and pitch bend. It plays any MIDI synth: over USB, or, on parterre, from the TRS MIDI
jack too.

- **Script:** `isokey.lua`
- **Runs on:** iii grids with 16×8 keys (parterre on the Open Grid, monome grids with iii)
- **Tested with:** parterre on the Open Grid, playing an M-Vave FM1 through the TRS MIDI jack

---

## Getting started

1. Connect the synth: USB MIDI from the grid, or a TRS MIDI cable from parterre's jack (see
   parterre's README for the jack and type A / type B wiring).
2. Set the synth to receive on **MIDI channel 1** (or change the channel on the settings page).
3. Upload `isokey.lua` from greenhouse and run it. To start it at power-up, type
   `first("isokey.lua")` in the REPL.
4. The bottom-left key plays **C2** (MIDI note 36). Play upwards and to the right.

---

## How the notes are laid out

![isokey play page](isokey-play.svg)

Row 1 holds the controls; rows 2–8 are the keyboard.

- Each key to the right is **one step higher**: a semitone in chromatic mode, the next scale
  note in in-key mode.
- Each row up is **one row interval higher**: 5 semitones (a fourth) by default, as on a bass
  guitar or a LinnStrument.
- The **lowest row starts on the root** of the key you picked.

Because the layout is the same everywhere, a shape you learn in one place (a scale run, a chord,
an interval) plays the same anywhere else on the grid, in any key. Most pitches appear on several
keys; use whichever is closest.

### Lights

| Brightness | Meaning                                           |
| ---------- | ------------------------------------------------- |
| brightest  | sounding now: every key with that pitch lights up |
| bright     | the root                                          |
| dim        | in the scale                                      |
| almost off | outside the scale (chromatic mode only)           |

### Chromatic or in key

- **Chromatic** (default): every semitone is on the grid, and the scale is shown by the lights.
  Good for playing anything, and the layout is the same in every key.
- **In key**: only the scale's notes are on the grid, so every key fits the key. The row
  interval is then counted in scale degrees: 3 degrees up is a fourth in a 7-note scale.

---

## Controls (row 1)

These work on both pages.

| Key | Control     | What it does                                                                         |
| --- | ----------- | ------------------------------------------------------------------------------------ |
| 1   | octave down | moves the keyboard down an octave (brighter the further below the default)           |
| 2   | octave up   | moves the keyboard up an octave (brighter the further above the default)             |
| 1+2 | reset       | hold one octave key and press the other: back to the default octave                  |
| 4   | sustain     | hold it like a pedal; double-tap to latch it on; tap again to let go (see below)     |
| 6–9 | velocity    | 40 / 70 / 100 / 127; the keys light up to the current velocity                       |
|     | humanize    | press the current velocity's key again: the keys pulse and each note varies by ±5    |
| 11  | chords      | each press steps through: single notes → triads → seventh chords                     |
| 13  | bend down   | bends the pitch down while held; it glides back on release                           |
| 14  | bend up     | bends the pitch up while held                                                        |
| 16  | settings    | switches between the play page and the settings page                                 |

### Sustain

- **Hold** the sustain key: notes keep sounding after you lift your fingers, until you let go of
  the sustain key, like a piano's pedal.
- **Double-tap** it (two taps within 0.3 s): sustain stays on, and the key lights brightest.
- **Tap** it once to turn a latched sustain off.

Pressing a key that is still sounding from the sustain plays it again. Sustain is done by the
grid (it holds back the note offs) rather than with the sustain pedal message (CC64), so it works
on synths that ignore CC64.

### Humanize

The grid can't sense how hard a key is pressed, so every note has the same velocity. Humanize
varies each note's velocity by up to 5 either way, which makes repeated notes and chords sound
less mechanical. It works with the fine velocity on the settings page too. Press the current
velocity's key again to turn it off.

### Chords

With chords on, each key plays a chord built from the scale on that note: triads (1-3-5) or
seventh chords (1-3-5-7). Major and minor chords come out right for the key. For example, in
C major, C plays C major and D plays D minor; with seventh chords, G plays G7.

In chromatic mode, keys outside the scale still play single notes.

### Pitch bend

The bend keys glide to the full bend in about 70 ms and back when you let go. How far that bends
is set on the synth (its pitch bend range); 2 semitones is the usual default.

### Octaves and range

The keyboard moves from three octaves below the default (bottom-left C-1, note 0) up to four
above (bottom-left C6, note 84). Note names follow the C4 = 60 convention. Notes that would go
past the top of the MIDI range (G9, note 127) don't play.

Changing octave, key or scale while holding notes is fine: each key stops exactly the notes it
started.

---

## Settings page

![isokey settings page](isokey-settings.svg)

Press key 16 on row 1 to open it, and again to go back. The current choice on each row is lit
brightest. Changes are saved on the grid about two seconds after the last one, and come back the
next time the script starts.

| Row | Keys    | Setting                                                                            |
| --- | ------- | ---------------------------------------------------------------------------------- |
| 2   | 1–12    | **root**: C, C#, D … B (sharps are dimmer, like a piano's black keys)              |
| 2   | 15 / 16 | **mode**: chromatic / in key                                                       |
| 3   | 1–16    | **scale** (see the list below)                                                     |
| 4   | 1–12    | **row interval in semitones**, for chromatic mode (default 5; 5 and 7 are marked)  |
| 5   | 1–8     | **row interval in scale degrees**, for in-key mode (default 3)                     |
| 6   | 1–16    | **MIDI channel**                                                                   |
| 7   | 1–16    | **velocity**, finer than the row 1 keys: 7, 15, 23 … 127                           |
| 8   | 16      | **panic**: stops every note on all 16 channels, centres pitch bend, ends sustain   |

### Names

![isokey showing a scale name](isokey-name.svg)

Choosing a root, a mode or a scale writes its name across rows 4–8 while you hold the key, and
for 1.5 s after you let go: `C#`, `CHR` / `KEY`, or the scale's short name from the table below.
Then the other settings come back.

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

### Row intervals to try

| Mode      | Interval     | Feels like                                                            |
| --------- | ------------ | --------------------------------------------------------------------- |
| chromatic | 5 (fourths)  | bass guitar, LinnStrument; good all-round default                     |
| chromatic | 7 (fifths)   | violin family; wider range, almost five octaves                       |
| chromatic | 4 or 3       | major or minor thirds; chords fall under the fingers                  |
| chromatic | 12 (octaves) | each row repeats the one below an octave higher                       |
| in key    | 3 degrees    | a fourth in 7-note scales                                             |
| in key    | 2 degrees    | about a fourth in pentatonic scales                                   |
| in key    | 7 degrees    | each row an octave higher (7-note scales), so a column holds one note |

---

## Notes

- Several keys can sound the same pitch. The synth gets one note on for it, and the note off only
  when the last of those keys is let go, so a held note doesn't cut out when you release a
  different key with the same pitch.
- If a note keeps sounding (a cable pulled mid-note, a synth that missed a note off), use
  **panic** on the settings page.
- `isokey-layout.py` redraws the pictures in this manual:
  `python isokey-layout.py <output folder>`.
- Ideas taken from [tropiii](https://github.com/nolliegray/tropiii) by nolliegray (MIT): the
  control row on top, sustain with double-tap latch, humanized velocity, resetting the octave
  with both octave keys, and showing names in a small font.
