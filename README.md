# iii-scripts

Lua scripts for [monome iii](https://monome.org/docs/iii/) grids, written for and tested on
[parterre](https://github.com/VoltageFoundryMod/parterre), the iii firmware for the Open Grid
kit. They use only the standard iii API, so they should also run on monome's own grids with iii.

Upload a script with [greenhouse](https://greenhouse.vfmod.com) (or monome's diii) and run it.
To start one at power-up, type `first("name.lua")` in the REPL.

## Scripts

| Script                | What it does                                                                                                                             | Status                    |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| [isokey](isokey/)     | isomorphic MIDI keyboard: chromatic or in key, 16 scales, diatonic chords, sustain, humanize, pitch bend ([manual](isokey/Readme.md))    | tested with an M-Vave FM1 |
| [op-xy](op-xy/)       | hands-on control of the teenage engineering OP-XY over MIDI CCs: mixer, sends, synth, envelopes, LFO, scenes ([manual](op-xy/Readme.md)) | untested on hardware      |
| [tnr](tnr/)           | TNR-iii: 8-layer Tenori-On style sequencer: score, random, bounce and play modes, MIDI clock ([manual](tnr/Readme.md))                   | tested in simulation only |
| [og_bench](og_bench/) | Lua speed and memory benchmark for parterre development; results go in parterre's `docs/BENCHMARKS.md`                                   | in use                    |

## Scripts by other people

These are scripts I use, by other authors. They aren't in this repository: get them from their
authors, where you'll also find their manuals and latest versions. (I keep local copies in
`others/`, which git ignores.)

| Script                                                                                              | Author                    | What it is                                      |
| --------------------------------------------------------------------------------------------------- | ------------------------- | ----------------------------------------------- |
| [kria iii](https://github.com/aktsom/kria_iii)                                                      | aktsom                    | 4-track MIDI step sequencer, after ansible kria |
| [arpiii](https://github.com/nolliegray/arpiii)                                                      | nolliegray                | arpeggiator and sequencer                       |
| [stepiii](https://github.com/nolliegray/stepiii)                                                    | nolliegray                | performance step sequencer                      |
| [fell](https://github.com/liamelliot/fell)                                                          | liamelliot                | generative sequencer based on falling notes     |
| [fugace](https://github.com/behindkeyframes/fugace)                                                 | behindkeyframes           | four-playhead sequencer, after Fugue Machine    |
| [sluiiice](https://github.com/duncangeere/sluiiice)                                                 | duncan geere              | a waterfall: fluid falls through walls you draw |
| [fliiin](https://github.com/evnoj/fliiin)                                                           | evnoj (after tehn's flin) | cyclic polyrhythm music box                     |
| [leaveseqr](https://github.com/jonwaterschoot/diii-neotrellis-emulator/tree/main/scripts/leaveseqr) | jonwaterschoot            | ambient leaf-physics sequencer                  |
| [many-roads](https://github.com/boreal-ground/many-roads-grid)                                      | boreal ground             | script launcher: one key per script on the grid |
| [meadowphysics (mp), intervals, wake](https://codeberg.org/tehn/iii-scripts/src/branch/main/grid)   | tehn (monome)             | monome's example grid scripts                   |
| [tropiii](https://github.com/nolliegray/tropiii)                                                    | nolliegray                | An isometric keyboard for Monome Grid using iii |

## License

The scripts in this repository are GPL-3.0 (see [LICENSE](LICENSE)), like iii and parterre.
`op-xy/opxy-midi-cc.csv` comes from [pencilresearch/midi](https://github.com/pencilresearch/midi)
and keeps its CC BY-SA 4.0 license. The scripts linked above keep their authors' licenses.
