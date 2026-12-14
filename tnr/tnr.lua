-- TNR-iii
-- an 8-layer step sequencer for 16x8 iii grids, after the Yamaha Tenori-On.
-- a Lua port of the Tenori-On instrument.
-- MIDI only: each layer plays its own MIDI channel.
--
-- row 1 (both pages):
--   1-8 layers: tap to select, tap the selected one to mute
--   9   mode of the layer: score > random > bounce > play
--   10  loop (hold, score mode): rows 2-5 set the start, rows 6-8 the end
--   11  trigger animation: none > diamond > square > lines > cross > circle
--   12  low / high half of the 14 pitch rows (blinks when the hidden half plays)
--   13  clear the layer (hold 1 s)
--   14  settings page
--   15  stop (again when stopped: all notes off)
--   16  play / pause / continue
--
-- rows 2-8: notes. score and random modes: tap to toggle, hold 0.4 s to
-- accent. bounce: tap a row to drop a ball in that column, row 8 stops it.
-- play: a keyboard in the layer's scale, rows a fourth apart.
--
-- settings page (per layer unless marked):
--   row 2 MIDI channel   row 3 root (1-12), octave -/+ (15/16)
--   row 4 scale          row 5 velocity (1-8), humanize (10), gate (13-16)
--   row 6 step length (1-8)
--   row 7 tempo 60..210 (all layers)
--   row 8 tempo -/+ (1/2), swing (4-7), clock out (9), songs (11-14), panic (16)
--
-- follows MIDI clock, start, stop and continue when they arrive.

SCALES = {
  {'MAJ', {0, 2, 4, 5, 7, 9, 11}},     -- major
  {'MIN', {0, 2, 3, 5, 7, 8, 10}},     -- natural minor
  {'DOR', {0, 2, 3, 5, 7, 9, 10}},     -- dorian
  {'PHR', {0, 1, 3, 5, 7, 8, 10}},     -- phrygian
  {'LYD', {0, 2, 4, 6, 7, 9, 11}},     -- lydian
  {'MIX', {0, 2, 4, 5, 7, 9, 10}},     -- mixolydian
  {'LOC', {0, 1, 3, 5, 6, 8, 10}},     -- locrian
  {'HMIN', {0, 2, 3, 5, 7, 8, 11}},    -- harmonic minor
  {'MMIN', {0, 2, 3, 5, 7, 9, 11}},    -- melodic minor
  {'MAJP', {0, 2, 4, 7, 9}},           -- major pentatonic
  {'MINP', {0, 3, 5, 7, 10}},          -- minor pentatonic
  {'BLU', {0, 3, 5, 6, 7, 10}},        -- blues
  {'WHL', {0, 2, 4, 6, 8, 10}},        -- whole tone
  {'PDOM', {0, 1, 4, 5, 7, 8, 10}},    -- phrygian dominant
  {'HUNG', {0, 2, 3, 6, 7, 8, 11}},    -- hungarian minor
  {'DIM', {0, 2, 3, 5, 6, 8, 9, 11}},  -- diminished (whole-half)
}
NOTE_NAMES = {'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'}
MODES = {'SCOR', 'RAND', 'BNCE', 'PLAY'}
ANIMS = {'NONE', 'DIAM', 'SQR', 'LINE', 'CROS', 'CIRC'}
VELS = {20, 40, 60, 80, 100, 110, 120, 127}
GATES = {0.25, 0.5, 0.75, 1}
DIVS = {1, 2, 3, 4, 6, 8, 12, 16}  -- step length in 16th notes
DIV_NAMES = {'16', '8', '8.', '4', '4.', '2', '2.', '1'}
SWINGS = {0, 1, 2, 3}             -- off-beat 16ths late by this many clock ticks
SWING_NAMES = {'50', '58', '67', '75'}
ACCENT = 27      -- added to the velocity of accented pads
HUMANIZE = 8     -- humanized velocity varies by up to this much either way
HOLD = 0.4       -- seconds to hold a pad to accent it
CLEAR_HOLD = 1   -- seconds to hold clear
TEXT_TIME = 1.2  -- seconds a name stays up after letting go of the key
SONGS = 4
PPQN = 24        -- MIDI clock ticks per quarter note; a 16th is 6

-- 3x5 font for names and numbers
FONT = {
  A = {'010', '101', '111', '101', '101'}, B = {'110', '101', '110', '101', '110'},
  C = {'011', '100', '100', '100', '011'}, D = {'110', '101', '101', '101', '110'},
  E = {'111', '100', '110', '100', '111'}, F = {'111', '100', '110', '100', '100'},
  G = {'011', '100', '101', '101', '011'}, H = {'101', '101', '111', '101', '101'},
  I = {'111', '010', '010', '010', '111'}, J = {'001', '001', '001', '101', '010'},
  K = {'101', '101', '110', '101', '101'}, L = {'100', '100', '100', '100', '111'},
  M = {'101', '111', '111', '101', '101'}, N = {'110', '101', '101', '101', '101'},
  O = {'010', '101', '101', '101', '010'}, P = {'110', '101', '110', '100', '100'},
  Q = {'010', '101', '101', '110', '011'}, R = {'110', '101', '110', '101', '101'},
  S = {'011', '100', '010', '001', '110'}, T = {'111', '010', '010', '010', '010'},
  U = {'101', '101', '101', '101', '111'}, V = {'101', '101', '101', '101', '010'},
  W = {'101', '101', '111', '111', '101'}, X = {'101', '101', '010', '101', '101'},
  Y = {'101', '101', '010', '010', '010'}, ['#'] = {'101', '111', '101', '111', '101'},
  ['.'] = {'000', '000', '000', '000', '010'}, ['-'] = {'000', '000', '111', '000', '000'},
  ['0'] = {'111', '101', '101', '101', '111'}, ['1'] = {'010', '110', '010', '010', '111'},
  ['2'] = {'110', '001', '010', '100', '111'}, ['3'] = {'110', '001', '010', '001', '110'},
  ['4'] = {'101', '101', '111', '001', '001'}, ['5'] = {'111', '100', '110', '001', '110'},
  ['6'] = {'011', '100', '111', '101', '111'}, ['7'] = {'111', '001', '010', '010', '010'},
  ['8'] = {'111', '101', '111', '101', '111'}, ['9'] = {'111', '101', '111', '001', '110'},
}

-- trigger animations: {near ring, far ring} as lists of {dx, dy}
local function pts(t)
  local o = {}
  for i = 1, #t, 2 do o[#o + 1] = {t[i], t[i + 1]} end
  return o
end
RIPPLES = {
  nil,
  {pts{-1, 0, 1, 0, 0, -1, 0, 1}, pts{-2, 0, 2, 0, 0, -2, 0, 2, -1, -1, -1, 1, 1, -1, 1, 1}},
  {pts{-1, -1, -1, 0, -1, 1, 0, -1, 0, 1, 1, -1, 1, 0, 1, 1},
   pts{-2, -2, -2, -1, -2, 0, -2, 1, -2, 2, 2, -2, 2, -1, 2, 0, 2, 1, 2, 2,
       -1, -2, 0, -2, 1, -2, -1, 2, 0, 2, 1, 2}},
  {pts{-1, 0, 1, 0, 0, -1, 0, 1}, pts{-2, 0, 2, 0, 0, -2, 0, 2}},
  {pts{-1, -1, 1, -1, -1, 1, 1, 1}, pts{-2, -2, 2, -2, -2, 2, 2, 2}},
  {pts{-1, 0, 1, 0, 0, -1, 0, 1},
   pts{2, 0, -2, 0, 0, 2, 0, -2, 2, 1, 2, -1, -2, 1, -2, -1, 1, 2, -1, -2, 1, -2, -1, 2}},
}
RIPPLE_NEAR, RIPPLE_FAR = 0.06, 0.15 -- seconds each ring shows

local floor, min, max, random = math.floor, math.min, math.max, math.random

-- the song -------------------------------------------------------------------
-- notes and accents are one number per column: bit r is pitch row r (0 = lowest)

local function new_layer(i)
  local l = {notes = {}, acc = {}, bnc = {}, mode = 1, ls = 1, le = 16, anim = 1,
             ch = i, root = 0, scale = 10, oct = 3, vel = 5, hum = false, gate = 2,
             div = 1, mute = false}
  for c = 1, 16 do l.notes[c], l.acc[c], l.bnc[c] = 0, 0, 0 end
  return l
end

local function new_song()
  local s = {bpm = 120, swing = 1, clkout = true, active = 1, L = {}}
  for i = 1, 8 do s.L[i] = new_layer(i) end
  return s
end

-- fills in anything an older or damaged save is missing
local function merge(saved)
  local s = new_song()
  if type(saved) ~= 'table' then return s end
  for k, v in pairs(saved) do
    if k ~= 'L' and s[k] ~= nil and type(v) == type(s[k]) then s[k] = v end
  end
  if type(saved.L) == 'table' then
    for i = 1, 8 do
      local d, l = saved.L[i], s.L[i]
      if type(d) == 'table' then
        for k, v in pairs(d) do
          if l[k] ~= nil and type(v) == type(l[k]) then
            if type(v) == 'table' then
              for c = 1, 16 do if type(v[c]) == 'number' then l[k][c] = v[c] end end
            else l[k] = v end
          end
        end
      end
    end
  end
  return s
end

pset_init('tnr')
local state = pset_read(9) or {}
local slot = (type(state.slot) == 'number' and state.slot >= 1 and state.slot <= SONGS) and state.slot or 1
song = merge(pset_read(slot))
local save_in = 0 -- redraw ticks until the song is written (only while stopped)
local function changed() save_in = 60; dirty = true end

local function save_now()
  pset_write(slot, song)
  pset_write(9, {slot = slot})
  save_in = 0
end

-- runtime state ----------------------------------------------------------------

page = 'main'
dirty = true
half = 0               -- 0: rows 2-8 show pitch rows 0-6, 1: rows 7-13
playing = false
local paused = false   -- stopped with the playheads kept (pause)
local ext = false      -- following MIDI clock
local last_ext = 0
local tick_n = 0       -- clock ticks since start
local pos = {}         -- layer -> playhead column (score mode)
local bpos, bdir = {}, {} -- layer -> column -> ball height / direction (bounce)
for i = 1, 8 do bpos[i], bdir[i] = {}, {} end
local rfire = {}       -- layer -> {col, row}: last pad random mode played
local sounding = {}    -- ch*128+note -> tick of its note off
local held = {}        -- key index -> {ch, note}: play mode keys
local down = {}        -- key index -> pad press info (score / random)
local anim = {}        -- layer -> {t, pads = {{x, y}, ...}} for the ripple
local fired_t = {}     -- layer -> time it last played a note
local hidden_t = -1    -- time the hidden half of the selected layer last played
local beat_t = -1      -- time of the last quarter note
local key10, key13 = false, false
local clear_t0, clear_done = 0, false
local text, text_held, text_until, text_y = nil, false, 0, 3
local clk

local function lay() return song.L[song.active] end

-- pitch maths ------------------------------------------------------------------

local function scale(l) return SCALES[l.scale][2] end

local function degree_note(l, d)
  local s = scale(l)
  return 12 * (l.oct + 1) + l.root + 12 * (d // #s) + s[d % #s + 1]
end

local function row_of(y) return (8 - y) + 7 * half end -- grid row -> pitch row
local function y_of(r) return 8 - (r - 7 * half) end   -- pitch row -> grid row (may be off screen)

-- play mode: one scale step per key rightwards, about a fourth per row upwards
local function play_degree(l, x, y)
  local n = #scale(l)
  return (x - 1) + (8 - y) * floor(n * 5 / 12 + 0.5) + half * n
end

local function bit(m, r) return (m >> r) & 1 == 1 end

-- notes ------------------------------------------------------------------------

local function velocity(l, accent)
  local v = VELS[l.vel] + (accent and ACCENT or 0)
  if l.hum then v = v + random(-HUMANIZE, HUMANIZE) end
  return max(1, min(127, v))
end

local function gate_ticks(l)
  return max(1, floor(DIVS[l.div] * 6 * GATES[l.gate] + 0.5))
end

local function note_on(l, n, vel)
  if n < 0 or n > 127 then return end
  local k = l.ch * 128 + n
  if sounding[k] then midi_note_off(n, 0, l.ch) end -- retrigger
  midi_note_on(n, vel, l.ch)
  sounding[k] = tick_n + gate_ticks(l) -- at gate 100% it ends just as the next step plays
end

local function notes_off_due()
  for k, t in pairs(sounding) do
    if tick_n >= t then
      midi_note_off(k % 128, 0, k // 128)
      sounding[k] = nil
    end
  end
end

local function all_notes_off()
  for k in pairs(sounding) do
    midi_note_off(k % 128, 0, k // 128)
    sounding[k] = nil
  end
end

local function release_held()
  for i, h in pairs(held) do
    midi_note_off(h.note, 0, h.ch)
    held[i] = nil
  end
end

local function panic()
  all_notes_off()
  release_held()
  for c = 1, 16 do midi_cc(123, 0, c) end
end

local function start_anim(i, x, y)
  local a = anim[i]
  if not a or a.t ~= get_time() then
    a = {t = get_time(), pads = {}}
    anim[i] = a
  end
  if y >= 2 and y <= 8 then a.pads[#a.pads + 1] = {x, y} end
end

-- a pad at column c, pitch row r of layer i plays
local function fire_pad(i, l, c, r, accent)
  note_on(l, degree_note(l, r), velocity(l, accent))
  fired_t[i] = get_time()
  if i == song.active then
    local y = y_of(r)
    if y < 2 or y > 8 then hidden_t = get_time() end
    start_anim(i, c, y)
  end
end

-- sequencer ------------------------------------------------------------------------

local function step_score(i, l)
  local p = pos[i]
  if not p or p >= l.le or p < l.ls then p = l.ls else p = p + 1 end
  pos[i] = p
  local m, a = l.notes[p], l.acc[p]
  if m == 0 then return end
  for r = 0, 13 do
    if bit(m, r) then fire_pad(i, l, p, r, bit(a, r)) end
  end
end

local function step_random(i, l)
  local count = 0
  for c = 1, 16 do
    local m = l.notes[c]
    while m ~= 0 do count = count + (m & 1); m = m >> 1 end
  end
  if count == 0 then rfire[i] = nil; return end
  local target = random(count)
  for c = 1, 16 do
    local m = l.notes[c]
    for r = 0, 13 do
      if bit(m, r) then
        target = target - 1
        if target == 0 then
          rfire[i] = {c, r}
          fire_pad(i, l, c, r, bit(l.acc[c], r))
          return
        end
      end
    end
  end
end

-- each column's ball falls from its height to the bottom row, plays, and rises back
local function step_bounce(i, l)
  local bp, bd = bpos[i], bdir[i]
  for c = 1, 16 do
    local h = l.bnc[c]
    if h <= 0 then
      bp[c] = nil
    else
      if not bp[c] or bp[c] > h then bp[c], bd[c] = h, -1 end
      local p = bp[c] + bd[c]
      if p <= 0 then
        p, bd[c] = 0, 1
        note_on(l, degree_note(l, c - 1), velocity(l, false))
        fired_t[i] = get_time()
      elseif p >= h then
        p, bd[c] = h, -1
      end
      bp[c] = p
    end
  end
end

local STEPS = {step_score, step_random, step_bounce}

-- one MIDI clock tick (24 per quarter note), from the internal clock or MIDI in
local function tick()
  if not playing then return end
  notes_off_due()
  local t = tick_n
  local ph = t % 12 -- two 16ths: the second comes late by the swing
  local s
  if ph == 0 then s = t // 6
  elseif ph == 6 + SWINGS[song.swing] then s = (t // 12) * 2 + 1 end
  if s then
    if s % 4 == 0 then beat_t = get_time() end
    for i = 1, 8 do
      local l = song.L[i]
      local f = STEPS[l.mode]
      if f and not l.mute and s % DIVS[l.div] == 0 then f(i, l) end
    end
    dirty = true
  end
  tick_n = t + 1
end

local function internal_tick()
  if song.clkout then midi_tx(0xf8, 0, 0) end
  tick()
end

local function rewind()
  tick_n = 0
  for i = 1, 8 do
    pos[i] = nil
    rfire[i] = nil
    bpos[i], bdir[i] = {}, {}
  end
end

local function bpm_changed()
  clk.time = 60 / (song.bpm * PPQN)
end

local function transport(what) -- 'start', 'continue' or 'stop', from the keys
  if what == 'stop' then
    if not ext and song.clkout and (playing or paused) then midi_tx(0xfc, 0, 0) end
    playing, paused = false, false
    clk:stop()
    all_notes_off()
    rewind()
  elseif what == 'pause' then
    if not ext and song.clkout then midi_tx(0xfc, 0, 0) end
    playing, paused = false, true
    clk:stop()
    all_notes_off()
  else
    if what == 'start' then rewind() end
    playing, paused = true, false
    if not ext then
      if song.clkout then midi_tx(what == 'start' and 0xfa or 0xfb, 0, 0) end
      internal_tick()
      clk:start()
    end
  end
  dirty = true
end

clk = metro.init(internal_tick, 60 / (song.bpm * PPQN))
clk:stop()

function event_midi(b1, b2, b3)
  if b1 == 0xf8 then
    last_ext = get_time()
    if not ext then
      ext = true
      clk:stop()
      dirty = true
    end
    tick()
  elseif b1 == 0xfa then
    ext, last_ext = true, get_time()
    clk:stop()
    all_notes_off()
    rewind()
    playing, paused = true, false
    dirty = true
  elseif b1 == 0xfb then
    ext, last_ext = true, get_time()
    clk:stop()
    playing, paused = true, false
    dirty = true
  elseif b1 == 0xfc then
    playing, paused = false, true
    all_notes_off()
    dirty = true
  end
end

-- text -----------------------------------------------------------------------------

local function show_text(s, y0)
  text, text_held, text_y = s, true, y0 or 3
  dirty = true
end

local function text_released()
  if text_held then
    text_held = false
    text_until = get_time() + TEXT_TIME
  end
end

-- keys -----------------------------------------------------------------------------

local function forget_pads()
  for k in pairs(down) do down[k] = nil end
end

local function select_layer(i)
  if i == song.active then
    lay().mute = not lay().mute
    show_text(lay().mute and 'MUTE' or 'ON')
  else
    release_held()
    forget_pads()
    song.active = i
    show_text('L' .. i)
  end
  changed()
end

local function cycle_mode()
  local l = lay()
  if l.mode == 4 then release_held() end
  forget_pads()
  l.mode = l.mode % #MODES + 1
  rfire[song.active] = nil
  bpos[song.active], bdir[song.active] = {}, {}
  anim[song.active] = nil
  show_text(MODES[l.mode])
  changed()
end

local function clear_layer()
  local l = lay()
  if l.mode == 3 then
    for c = 1, 16 do l.bnc[c] = 0 end
    bpos[song.active] = {}
  else
    for c = 1, 16 do l.notes[c], l.acc[c] = 0, 0 end
  end
  show_text('CLR')
  text_released()
  changed()
end

local function switch_song(n)
  if n == slot then return end
  all_notes_off()
  release_held()
  save_now() -- keep the current song in its slot
  local saved = pset_read(n)
  slot = n
  if saved then song = merge(saved) end -- an empty slot starts as a copy
  save_now()
  bpm_changed()
  rewind()
end

local function control_key(x, z)
  if x == 10 then key10 = z == 1; dirty = true; return end
  if x == 13 then
    key13 = z == 1
    if z == 1 then clear_t0, clear_done = get_time(), false end
    dirty = true
    return
  end
  if z == 0 then
    if x == 9 or x == 11 or x <= 8 then text_released() end
    return
  end
  if x <= 8 then select_layer(x)
  elseif x == 9 then cycle_mode()
  elseif x == 11 then
    local l = lay()
    l.anim = l.anim % #ANIMS + 1
    show_text(ANIMS[l.anim])
    changed()
  elseif x == 12 then
    release_held()
    half = 1 - half
  elseif x == 14 then
    page = page == 'main' and 'set' or 'main'
    text = nil
  elseif x == 15 then
    if playing or paused then transport('stop') else panic() end
  elseif x == 16 then
    if playing then transport('pause')
    elseif paused then transport('continue')
    else transport('start') end
  end
  dirty = true
end

local function pad_key(x, y, z)
  local l, i = lay(), (y - 1) * 16 + x
  if key10 and l.mode == 1 then -- loop editor
    down[i] = nil
    if z == 1 then
      if y <= 5 then l.ls = min(x, l.le) else l.le = max(x, l.ls) end
      changed()
    end
    return
  end
  if l.mode == 3 then -- bounce
    if z == 0 then return end
    local h = 8 - y
    l.bnc[x] = (h == 0 or l.bnc[x] == h) and 0 or h
    bpos[song.active][x] = nil
    changed()
    return
  end
  if l.mode == 4 then -- play
    if z == 1 then
      local n = degree_note(l, play_degree(l, x, y))
      if n >= 0 and n <= 127 then
        if held[i] then midi_note_off(held[i].note, 0, held[i].ch) end
        midi_note_on(n, velocity(l, false), l.ch)
        held[i] = {ch = l.ch, note = n}
        fired_t[song.active] = get_time()
        start_anim(song.active, x, y)
      end
    elseif held[i] then
      midi_note_off(held[i].note, 0, held[i].ch)
      held[i] = nil
    end
    dirty = true
    return
  end
  -- score / random: toggle on press, accent when held
  local r = row_of(y)
  local b = 1 << r
  if z == 1 then
    local was = l.notes[x] & b ~= 0
    if not was then l.notes[x] = l.notes[x] | b end
    down[i] = {t = get_time(), lit = not was, x = x, r = r, layer = song.active}
    changed()
  else
    local d = down[i]
    down[i] = nil
    if d and not d.long and not d.lit and d.layer == song.active then
      local ld = song.L[d.layer]
      ld.notes[d.x] = ld.notes[d.x] & ~(1 << d.r)
      ld.acc[d.x] = ld.acc[d.x] & ~(1 << d.r)
      changed()
    end
  end
end

local function settings_key(x, y, z)
  local l = lay()
  if z == 0 then text_released(); return end
  local ty = y <= 6 and 4 or 2 -- names go below rows 2-3, above rows 7-8
  if y == 2 then l.ch = x; show_text('CH' .. x, ty)
  elseif y == 3 then
    if x <= 12 then l.root = x - 1
    elseif x == 15 then l.oct = max(0, l.oct - 1)
    elseif x == 16 then l.oct = min(7, l.oct + 1)
    else return end
    show_text(NOTE_NAMES[l.root + 1] .. l.oct, ty)
  elseif y == 4 then l.scale = x; show_text(SCALES[x][1], ty)
  elseif y == 5 then
    if x <= 8 then l.vel = x; show_text(tostring(VELS[x]), ty)
    elseif x == 10 then l.hum = not l.hum; show_text(l.hum and 'HUM' or 'OFF', ty)
    elseif x >= 13 then l.gate = x - 12; show_text(tostring(floor(GATES[l.gate] * 100)), ty)
    else return end
  elseif y == 6 then
    if x > 8 then return end
    l.div = x
    show_text(DIV_NAMES[x], ty)
  elseif y == 7 then
    song.bpm = 60 + (x - 1) * 10
    bpm_changed()
    show_text(tostring(song.bpm), ty)
  elseif y == 8 then
    if x == 1 or x == 2 then
      song.bpm = max(30, min(300, song.bpm + (x == 1 and -1 or 1)))
      bpm_changed()
      show_text(tostring(song.bpm), ty)
    elseif x >= 4 and x <= 7 then song.swing = x - 3; show_text(SWING_NAMES[song.swing], ty)
    elseif x == 9 then song.clkout = not song.clkout; show_text(song.clkout and 'CLK' or 'OFF', ty)
    elseif x >= 11 and x <= 14 then switch_song(x - 10); show_text('S' .. slot, ty)
    elseif x == 16 then panic(); show_text('OFF', ty)
    else return end
  end
  changed()
end

function event_grid(x, y, z)
  if y == 1 then control_key(x, z)
  elseif page == 'set' then settings_key(x, y, z)
  else pad_key(x, y, z) end
end

-- drawing --------------------------------------------------------------------------

local buf = {}
local function led(x, y, l)
  if x >= 1 and x <= 16 and y >= 1 and y <= 8 then
    local k = (y - 1) * 16 + x
    if l > buf[k] then buf[k] = l end
  end
end

local function draw_text(s, y0)
  for y = y0, y0 + 4 do for x = 1, 16 do buf[(y - 1) * 16 + x] = 0 end end
  local x = floor((16 - (#s * 4 - 1)) / 2) + 1
  for c in s:gmatch('.') do
    local g = FONT[c]
    if g then
      for r = 1, 5 do
        for p = 1, 3 do
          if g[r]:sub(p, p) == '1' then led(x + p - 1, y0 + r - 1, 15) end
        end
      end
    end
    x = x + 4
  end
end

local function draw_ripple(i, l, now)
  local a = anim[i]
  local shape = RIPPLES[l.anim]
  if not a or not shape then return end
  local age = now - a.t
  if age > RIPPLE_FAR then return end
  local near = age < RIPPLE_NEAR
  for _, p in ipairs(a.pads) do
    for _, d in ipairs(shape[1]) do
      local y = p[2] + d[2]
      if y >= 2 then led(p[1] + d[1], y, near and 10 or 3) end
    end
    if not near then
      for _, d in ipairs(shape[2]) do
        local y = p[2] + d[2]
        if y >= 2 then led(p[1] + d[1], y, 7) end
      end
    end
  end
end

local function draw_main(now)
  local i, l = song.active, lay()
  if key10 and l.mode == 1 then -- loop editor
    for x = 1, 16 do
      local inr = x >= l.ls and x <= l.le
      for y = 2, 8 do
        local on = bit(l.notes[x], row_of(y))
        led(x, y, on and (inr and 10 or 3) or (inr and 2 or 0))
      end
    end
    led(l.ls, 2, 15)
    led(l.le, 8, 15)
    return
  end
  if l.mode == 3 then -- bounce
    for x = 1, 16 do
      led(x, 8, 1)
      local h = l.bnc[x]
      if h > 0 then
        led(x, 8 - h, 8)
        local b = bpos[i][x]
        if b then led(x, 8 - b, 15) end
      end
    end
    return
  end
  if l.mode == 4 then -- play
    local n = #scale(l)
    local lit = {}
    for _, h in pairs(held) do lit[h.note] = true end
    for x = 1, 16 do
      for y = 2, 8 do
        local d = play_degree(l, x, y)
        local note = degree_note(l, d)
        led(x, y, lit[note] and 15 or (d % n == 0 and 5 or 1))
      end
    end
    draw_ripple(i, l, now)
    return
  end
  local ph = (playing or paused) and l.mode == 1 and pos[i]
  local rf = l.mode == 2 and rfire[i]
  for x = 1, 16 do
    local m, a = l.notes[x], l.acc[x]
    for y = 2, 8 do
      local r = row_of(y)
      local lv = 0
      if x == ph then lv = 2 end
      if bit(m, r) then
        lv = bit(a, r) and 11 or 6
        if x == ph or (rf and rf[1] == x and rf[2] == r) then lv = 15 end
      end
      led(x, y, lv)
    end
  end
  draw_ripple(i, l, now)
end

local function draw_settings()
  local l = lay()
  for x = 1, 16 do led(x, 2, x == l.ch and 15 or 3) end
  for x = 1, 12 do
    led(x, 3, x - 1 == l.root and 15 or (NOTE_NAMES[x]:find('#') and 2 or 5))
  end
  led(15, 3, 3 + max(0, 3 - l.oct) * 4)
  led(16, 3, min(15, 3 + max(0, l.oct - 3) * 3))
  for x = 1, #SCALES do led(x, 4, x == l.scale and 15 or 4) end
  for x = 1, 8 do led(x, 5, x <= l.vel and (x == l.vel and 12 or 6) or 2) end
  led(10, 5, l.hum and 12 or 3)
  for x = 13, 16 do led(x, 5, x - 12 <= l.gate and (x - 12 == l.gate and 12 or 6) or 2) end
  for x = 1, 8 do led(x, 6, x == l.div and 15 or (x == 1 and 5 or 3)) end
  local b = floor((song.bpm - 60) / 10 + 0.5) + 1
  for x = 1, 16 do led(x, 7, x == b and 15 or (x <= b and 5 or 2)) end
  led(1, 8, 4)
  led(2, 8, 4)
  for x = 4, 7 do led(x, 8, x - 3 == song.swing and 12 or 3) end
  led(9, 8, song.clkout and 12 or 3)
  for x = 11, 14 do led(x, 8, x - 10 == slot and 15 or (pset_slot[x - 10] and 6 or 2)) end
  led(16, 8, 6)
end

local function draw_controls(now)
  local recent = function(t, d) return t and now - t < d end
  for i = 1, 8 do
    local l = song.L[i]
    local lv
    if i == song.active then lv = l.mute and 5 or 15
    else
      lv = l.mute and 1 or 4
      if not l.mute and recent(fired_t[i], 0.08) then lv = 9 end
    end
    led(i, 1, lv)
  end
  local l = lay()
  led(9, 1, 1 + 3 * l.mode)
  led(10, 1, l.mode ~= 1 and 0 or (key10 and 15 or ((l.ls > 1 or l.le < 16) and 8 or 3)))
  led(11, 1, l.anim == 1 and 2 or 7)
  led(12, 1, recent(hidden_t, 0.1) and 15 or (half == 1 and 11 or 4))
  led(13, 1, key13 and not clear_done and floor(3 + 12 * min(1, (now - clear_t0) / CLEAR_HOLD)) or 3)
  led(14, 1, page == 'set' and 15 or 5)
  led(15, 1, (playing or paused) and 8 or 3)
  local p
  if playing then p = recent(beat_t, 0.1) and 15 or 8
  elseif paused then p = (now * 2) % 1 < 0.5 and 8 or 2
  else p = 4 end
  led(16, 1, p)
end

function redraw()
  local now = get_time()
  for k = 1, 128 do buf[k] = 0 end
  if page == 'main' then draw_main(now) else draw_settings() end
  if text then draw_text(text, text_y) end
  draw_controls(now)
  for y = 1, 8 do
    for x = 1, 16 do grid_led(x, y, buf[(y - 1) * 16 + x]) end
  end
  grid_refresh()
end

-- housekeeping, 30 times a second ------------------------------------------------------

metro.init(function()
  local now = get_time()
  -- pads held long enough get an accent (or lose it)
  for _, d in pairs(down) do
    if not d.long and now - d.t >= HOLD then
      d.long = true
      local l = song.L[d.layer]
      if l.notes[d.x] & (1 << d.r) ~= 0 then
        l.acc[d.x] = l.acc[d.x] ~ (1 << d.r)
        changed()
      end
    end
  end
  if key13 then
    if not clear_done and now - clear_t0 >= CLEAR_HOLD then
      clear_done = true
      clear_layer()
    end
    dirty = true
  end
  -- MIDI clock stopped arriving: back to the internal clock
  if ext and now - last_ext > 1 then
    if playing then transport('pause') end
    ext = false
  end
  -- flash writes are slow, so the song is saved only while stopped
  if save_in > 0 and not playing then
    save_in = save_in - 1
    if save_in == 0 then save_now() end
  end
  if text and not text_held and now >= text_until then
    text = nil
    dirty = true
  end
  -- keep redrawing while something animates or blinks
  local busy = playing or paused or key13 or now - hidden_t < 0.2
  for i in pairs(anim) do if now - anim[i].t < RIPPLE_FAR + 0.05 then busy = true end end
  for i in pairs(fired_t) do if now - fired_t[i] < 0.15 then busy = true end end
  if dirty or busy then
    dirty = false
    redraw()
  end
end, 1 / 30):start()
