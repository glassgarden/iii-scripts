# OP-XY controller script: plan

The goal is hands-on control of the teenage engineering OP-XY from the Open Grid, without paging through the
OP-XY's screens. It's inspired by Dan Chippendale's OP-XY setup on a Novation Launch Control XL 3 (his
mapping itself isn't documented, so this layout is our own). The script is
[`opxy.lua`](opxy.lua); the user manual is [Readme.md](Readme.md).

## 1. Status

| Item                                  | State                                                                 |
| ------------------------------------- | --------------------------------------------------------------------- |
| v1 script (6 pages, fine, glide)      | written; checked in a Lua 5.4 simulator with a stubbed iii API        |
| controls on row 1, delayed pset save  | done, like isokey; checked in the simulator                           |
| manual ([Readme.md](Readme.md))       | written, with pictures from `opxy-layout.py`                          |
| on a grid (diii virtual grid / keys)  | **untested**                                                          |
| with an OP-XY                         | **untested**                                                          |
| README entry                          | listed as untested; update the status after hardware testing          |

## 2. References

| Source                                                                                                | What it gives                                                                                                                                       |
| ----------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| [midi.guide: OP-XY](https://midi.guide/d/teenage-engineering/op-xy/)                                  | the full CC map: knobs, envelopes, filter, sends, LFO, track select, transport, aux tracks                                                          |
| [`opxy-midi-cc.csv`](opxy-midi-cc.csv)                                                                 | copy of that map: pencilresearch/midi `Teenage Engineering/OP-XY.csv` at commit `2ea79e1` (2026-02-03), **CC BY-SA 4.0**, so it keeps that license |
| [TE: OP-XY MIDI reference](https://teenage.engineering/guides/op-xy/midi-references)                  | the official table; only 13 rows (volume, mute, pan, tempo, groove, scenes, project, EQ)                                                           |
| [TE: OP-XY guides](https://teenage.engineering/guides/op-xy) (full guide PDF, 1.0.38 and 1.1.0)       | USB-C is "audio/midi host & device"; §19.4 devices: per-device clock / notes / other in/out                                                        |
| [pencilresearch/midi](https://github.com/pencilresearch/midi)                                         | the data behind midi.guide; check for updates when OP-XY firmware changes                                                                           |

To refresh the CSV:

```sh
curl -sL "https://raw.githubusercontent.com/pencilresearch/midi/main/Teenage%20Engineering/OP-XY.csv" -o op-xy/opxy-midi-cc.csv
```

### CC summary

Track N listens on channel N by default (instrument tracks 1–8, aux tracks 9–16). The script's `CH` table holds
this mapping.

| Group     | CC                                                                       | Channels          |
| --------- | ------------------------------------------------------------------------ | ----------------- |
| mixer     | 7 volume, 9 mute (0 off, 1–127 on), 10 pan                               | 1–16              |
| knobs     | 12–15 track parameters 1–4 (dark grey → white)                           | 1–16              |
| envelopes | 20–23 amp ADSR, 24–27 filter ADSR                                        | 1–16              |
| voice     | 28 poly mode, 29 portamento, 30 pitch-bend range, 31 engine volume       | 1–8               |
| filter    | 32 cutoff, 33 resonance, 34 env amount, 35 key tracking                  | 1–8               |
| sends     | 36 external, 37 tape, 38 FX I, 39 FX II                                  | 1–8               |
| LFO       | 40–43 LFO parameters 1–4                                                 | 1–16              |
| aux       | 32 HP cutoff, 35 LP cutoff, 37–39 sends (varies per aux track)           | 12–16             |
| global    | 80 tempo (40–220 BPM), 81 groove (63 = none), 82 scene at next bar, 83/84 prev/next scene, 85 scene now, 86 project | any |
| EQ        | 90 (channel 1 low, 2 mid, 3 high)                                        | 1–3               |
| track     | 102 track select (0–15)                                                  | 1                 |
| transport | 104 play, 105 stop, 107 show tempo page                                  | any               |

## 3. Setup

1. Plug the grid into the OP-XY's USB-C port (the OP-XY acts as USB host).
2. On the OP-XY: **com → M2 (midi) → devices**, select the grid, and turn on receiving **other** (CCs).
3. Run `opxy.lua` on the grid from diii.

## 4. Layout (v1)

Row 1 on every page: 1–6 pages (mix, send, synth, env, mod, global), 8 fine (hold), 9 glide (off / 0.25 / 1 /
4 s), 10 follow (selects the track on the OP-XY too, CC102), 11 scene at next bar vs immediately, 12/13
previous/next scene, 15 stop, 16 play.

| Page   | Rows 2–7 (horizontal faders unless noted)                                                         | Row 8          |
| ------ | ------------------------------------------------------------------------------------------------- | -------------- |
| mix    | vertical volume faders, one column per track 1–16                                                 | mute           |
| send   | vertical FX I (cols 1–8) / FX II (cols 9–16) faders for tracks 1–8, rows 2–8                       | (part of fader) |
| synth  | knobs 1–4, cutoff, resonance                                                                      | track select   |
| env    | amp ADSR (left) / filter ADSR (right); env amount / key tracking; engine volume / portamento      | track select   |
| mod    | LFO 1–4, pan, tape / external send                                                                | track select   |
| global | tempo, groove, EQ low / mid / high (rows 2–6)                                                     | scenes 17–32 (row 7: 1–16) |

The two middle keys of bipolar faders (pan, groove, EQ) both give the center value, so it can be hit exactly.

## 5. Test plan

1. **diii only:** run the script, open the grid and midi drawers. Pressing faders sends the CC from §2 on
   the expected channel; mix row 8 alternates CC9 127/0; glide sends a series of CCs instead of one.
2. **OP-XY connected:** after enabling "other" in (§3), a mix column moves that track's volume; synth row
   6 sweeps track 1's cutoff; key 16 on row 1 starts playback; global rows 7–8 change scenes.
3. **Feedback:** turn an OP-XY knob and see whether the grid fader follows. If it does, the OP-XY sends its CCs out
   and the grid stays in step; record which parameters do.
4. **Power:** check the grid runs reliably from the OP-XY's USB port, with keypads attached.

Note anything that fails or feels wrong per page; layout changes are cheap.

## 6. Open questions

- Does the OP-XY send its knob moves out as CCs? If not, the grid only shows what it sent (faders stay dim
  until first touched). A "resend all" button could push the grid's state to the OP-XY.
- Is EQ (CC90) centered at 64? The script assumes so. Groove's center is 63 (midi.guide).
- Value ranges for poly mode (CC28) and pitch-bend range (CC30) aren't documented; left out of v1.
- Project change (CC86) is left out because it's easy to hit by accident; add it behind a hold if wanted.
- Can the OP-XY power the grid with both keypad boards attached?

## 7. Next steps

In rough priority order; pick after hardware testing.

1. **Hardware pass:** run §5, fix whatever is off, then update the status in the manual and the README.
2. **Momentary mutes and solo:** hold a mute key to cut a track and release to bring it back; a solo
   modifier that mutes the other tracks.
3. **Snapshots and morph:** save the whole mix or a track's sound into a key (pset), recall it, or glide
   between two snapshots. Reuses the glide code.
4. **Gesture recorder:** record a fader move and loop it, synced to the OP-XY's MIDI clock (a hand-drawn
   LFO).
5. **Grouped filter:** one row that moves cutoff on several selected tracks together.
6. **External MIDI track page:** the OP-XY's external MIDI tracks offer 8 CCs each; give them a page.
7. **Performance page:** each key holds a preset value for a parameter (e.g. cutoff); hold to apply,
   release to go back.
8. **Finer mixer:** 8 tracks at 2 columns each, with pan or sends in the second column.
9. **Full-height pages:** move page selection to a hidden layer so pages get all 8 rows.
10. **Resend all:** push every known value to the OP-XY (after loading a project, or with no feedback).
11. **Portamento as a toggle:** midi.guide lists CC29 as 0 off / 1–127 on; if the hardware agrees,
    a single on/off key fits better than the 8-key fader on the env page.
12. **Play/stop on one key:** key 16 toggles, freeing key 15 (e.g. for a hold-to-confirm project
    change, CC86).
