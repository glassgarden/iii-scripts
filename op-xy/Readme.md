# opxy

Hands-on control of the teenage engineering OP-XY from a 16×8 iii grid. Mixer, sends, the
synth knobs, envelopes, LFO, tempo, groove, EQ and scenes are all one key press away, without
paging through the OP-XY's screens. Every key sends one of the MIDI CCs the OP-XY already
listens to, so nothing needs setting up on the OP-XY beyond letting it receive them.

- **Script:** `opxy.lua`
- **Runs on:** iii grids with 16×8 keys (parterre on the Open Grid, monome grids with iii)
- **Tested with:** a simulator only so far; not yet on an OP-XY (see [OPXY-PLAN.md](OPXY-PLAN.md))

---

## Getting started

1. Plug the grid into the OP-XY's **USB-C** port. The OP-XY is the USB host and powers the grid.
2. On the OP-XY: **com → M2 (midi) → devices**, select the grid, and turn on receiving
   **other** (CCs).
3. Upload `opxy.lua` from greenhouse and run it. To start it at power-up, type
   `first("opxy.lua")` in the REPL.
4. On the mix page, press the top key of column 1: track 1 goes to full volume.

The script expects the OP-XY's default MIDI channels: track *n* on channel *n*. If you changed
them, edit the `CH` table at the top of `opxy.lua`.

---

## How it works

Row 1 holds the controls and is the same on every page; rows 2–8 show the page you picked.

Most of the grid is **faders**: a row (or column) of keys for one parameter. Press a key and the
parameter jumps to that position, from 0 at the left (or bottom) to 127 at the right (or top).
The lit keys show the current value: the key at the value is brightest, the keys below it are
filled in.

- **Unknown values:** the OP-XY can't tell the grid what its settings are, so a fader stays dark
  until you press it (or turn that knob on the OP-XY, if it sends its knobs out over MIDI). The
  first press sets the value straight away, even with glide on.
- **Centred faders** (pan, groove, EQ) light up from the middle outwards. Their two middle keys
  both give the centre value, so you can always hit it exactly.
- **Fine** and **glide** (below) change what a press does.

---

## Controls (row 1)

| Key   | Control       | What it does                                                                       |
| ----- | ------------- | ---------------------------------------------------------------------------------- |
| 1–6   | pages         | mix, send, synth, env, mod, global; the current one is lit brightest               |
| 8     | fine (hold)   | while held, fader keys nudge the value instead of jumping to it (see below)        |
| 9     | glide         | each press steps through: off → 0.25 s → 1 s → 4 s (brighter = slower)             |
| 10    | follow        | when lit, choosing a track on the grid selects it on the OP-XY too                 |
| 11    | at next bar   | when lit, scene changes wait for the next bar; when dim, they happen at once       |
| 12/13 | scene − / +   | previous / next scene                                                              |
| 15    | stop          | stops playback                                                                     |
| 16    | play          | starts playback (lit brightest while playing)                                      |

Glide, follow and at-next-bar are saved on the grid and come back the next time the script
starts.

### Fine

Hold key 8 and press a fader key to nudge its value by a small step. Keys right of the fader's
middle (or above it, on vertical faders) nudge up, keys left (or below) nudge down. The further
from the middle, the bigger the step: 1, 2, 4, 8, then 16. Use it to set a value between two
keys, such as an exact tempo.

### Glide

With glide on, a press moves the parameter there gradually instead of jumping, taking the
chosen time. It works like turning a knob slowly: a filter sweep, a fade in or out. Pressing
another key while a parameter glides starts a new glide from wherever it got to.

---

## Pages

### mix

![opxy mix page](opxy-mix.svg)

- **Rows 2–7:** a volume fader for each track, one column per track: instrument tracks 1–8,
  then the aux tracks 9–16 (drawn dimmer).
- **Row 8:** mute. A lit key is a track that plays; press it to mute (it goes dark), press again
  to unmute.

### send

![opxy send page](opxy-send.svg)

Rows 2–8 are seven-key vertical faders for the effect sends of the instrument tracks:

- **Columns 1–8:** FX I send, tracks 1–8
- **Columns 9–16:** FX II send, tracks 1–8

### synth, env and mod

These three pages edit the **selected track**, chosen on row 8. With follow on (key 10), the
OP-XY selects that track too, so its screen shows what you're changing. Choosing a track on the
OP-XY moves the grid's selection along with it, when the OP-XY sends it out.

![opxy synth page](opxy-synth.svg)

**synth:** rows 2–5 are the four track knobs, in the OP-XY's order (dark grey, mid grey, light
grey, white); what they do depends on the engine. Rows 6 and 7 are filter cutoff and resonance.

![opxy env page](opxy-env.svg)

**env:** the left half is the amp envelope, the right half the filter envelope, each with
attack, decay, sustain and release on rows 2–5. Row 6: filter envelope amount (left) and key
tracking (right). Row 7: engine volume (left) and portamento (right).

![opxy mod page](opxy-mod.svg)

**mod:** rows 2–5 are the LFO's four parameters (what they do depends on the LFO type). Row 6
is the track's pan, centred. Row 7: tape send (left) and external send (right).

On the aux tracks (9–16), some of these rows do other things or nothing. The OP-XY maps cutoff
(row 6 on synth) to the high-pass cutoff and key tracking (row 6 on env, right) to the low-pass
cutoff on the CV, audio in, tape and FX tracks.

### global

![opxy global page](opxy-global.svg)

| Row | Control | Notes                                                                    |
| --- | ------- | ------------------------------------------------------------------------ |
| 2   | tempo   | 40 to 220 BPM, about 12 BPM per key (see below); use fine for exact BPMs |
| 3   | groove  | centred: the middle two keys mean no groove                              |
| 4–6 | EQ      | low, mid and high, centred                                               |
| 7–8 | scenes  | scenes 1–32; the current scene is lit brightest                          |

Tempo per key:

| Key | 1  | 2  | 3  | 4  | 5  | 6   | 7   | 8   | 9   | 10  | 11  | 12  | 13  | 14  | 15  | 16  |
| --- | -- | -- | -- | -- | -- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| BPM | 40 | 51 | 64 | 75 | 88 | 100 | 112 | 124 | 136 | 148 | 160 | 172 | 185 | 196 | 209 | 220 |

A scene key changes scene at the next bar, or at once with key 11 dim. The OP-XY has 99 scenes;
keys 12 and 13 on row 1 step through all of them.

---

## Notes

- **No sync at startup.** MIDI CCs only go one way: the OP-XY has no message for asking it what
  its settings are, so the grid can't read them when the script starts. It knows only what it
  sent, plus whatever the OP-XY sends back.
- **Feedback.** Any CC the OP-XY sends to the grid (a knob turn, a track or scene change) and its
  start and stop messages update the grid. Which ones it actually sends hasn't been checked yet.
- The CC map comes from [midi.guide](https://midi.guide/d/teenage-engineering/op-xy/); a copy
  is in `opxy-midi-cc.csv` (CC BY-SA 4.0). [OPXY-PLAN.md](OPXY-PLAN.md) has the full CC summary,
  the test plan, open questions and ideas for later.
- `opxy-layout.py` redraws the pictures in this manual: `python opxy-layout.py <output folder>`.
