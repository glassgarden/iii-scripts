-- isokey
-- isomorphic MIDI keyboard for a 16x8 iii grid
--
-- rows 1-7 play notes: one key right = one step up, one row up = the row
-- interval (default: a fourth, 5 semitones, like a bass or a LinnStrument).
-- chromatic: every semitone, the scale lit (root bright, scale notes dim).
-- in key: only the scale's notes, so every key is "right".
-- every key sounding the same pitch lights up.
--
-- row 8 (always):
--   1 octave down  2 octave up  4 hold (latch; press a latched key to stop it)
--   6-9 velocity 40 / 70 / 100 / 127  11 chords: off / triads / sevenths
--   13 bend down  14 bend up (hold)  16 settings page
--
-- settings page:
--   row 1  root C..B (cols 1-12), 15 chromatic, 16 in key
--   row 2  scale (see SCALES)
--   row 3  row interval in semitones, chromatic (1-12)
--   row 4  row interval in scale degrees, in key (1-8)
--   row 5  MIDI channel
--   row 6  velocity (fine)
--   row 7  16 panic (all notes off)
--
-- notes go out USB MIDI and, on parterre, the TRS MIDI jack too.

SCALES = {
  {'major', {0, 2, 4, 5, 7, 9, 11}},
  {'minor', {0, 2, 3, 5, 7, 8, 10}},
  {'dorian', {0, 2, 3, 5, 7, 9, 10}},
  {'phrygian', {0, 1, 3, 5, 7, 8, 10}},
  {'lydian', {0, 2, 4, 6, 7, 9, 11}},
  {'mixolydian', {0, 2, 4, 5, 7, 9, 10}},
  {'locrian', {0, 1, 3, 5, 6, 8, 10}},
  {'harmonic minor', {0, 2, 3, 5, 7, 8, 11}},
  {'melodic minor', {0, 2, 3, 5, 7, 9, 11}},
  {'major pentatonic', {0, 2, 4, 7, 9}},
  {'minor pentatonic', {0, 3, 5, 7, 10}},
  {'blues', {0, 3, 5, 6, 7, 10}},
  {'whole tone', {0, 2, 4, 6, 8, 10}},
  {'phrygian dominant', {0, 1, 4, 5, 7, 8, 10}},
  {'hungarian minor', {0, 2, 3, 6, 7, 8, 11}},
  {'diminished', {0, 2, 3, 5, 6, 8, 9, 11}},
}
VELS = {40, 70, 100, 127}
CHORDS = {{0}, {0, 2, 4}, {0, 2, 4, 6}} -- in scale degrees
BEND_STEP = 0.15 -- per 10 ms tick: full bend in about 70 ms

local floor, min, max = math.floor, math.min, math.max
local BLACK = {[1] = true, [3] = true, [6] = true, [8] = true, [10] = true}

settings = {root = 0, scale = 1, inkey = false, rsemi = 5, rdeg = 3, oct = 2, ch = 1, vel = 100, chord = 0}
pset_init('isokey')
local saved = pset_read(1)
if saved then for k, v in pairs(saved) do settings[k] = v end end
local save_in = 0 -- redraw ticks until settings are written (flash writes are slow)
local function changed() save_in = 60; dirty = true end

page = 'play'
hold = false
dirty = true
local keys = {}   -- key index -> {ch, notes}: what that key is sounding
local down = {}   -- key index -> true while physically pressed
local skip = {}   -- key index -> true: ignore its release (it just stopped a latch)
local count = {}  -- ch*128+note -> number of keys sounding it
local bend, bend_to = 0, 0

-- pitch maths --------------------------------------------------------------

local function scale() return SCALES[settings.scale][2] end
local function base() return 12 * (settings.oct + 1) + settings.root end

local function degree_note(d)
  local s = scale()
  return base() + 12 * (d // #s) + s[d % #s + 1]
end

local function key_degree(x, y) return (x - 1) + (7 - y) * settings.rdeg end

local function key_note(x, y)
  if settings.inkey then return degree_note(key_degree(x, y)) end
  return base() + (x - 1) + (7 - y) * settings.rsemi
end

-- the scale degree of note n counted from base(), or nil if n isn't in the scale
local function degree_of(n)
  local s, r = scale(), n - base()
  local pc = r % 12
  for i, v in ipairs(s) do
    if v == pc then return (r // 12) * #s + i - 1 end
  end
end

local function in_scale(n) return degree_of(n) ~= nil end

-- chords are diatonic; in chromatic mode a key outside the scale plays alone
local function key_notes(x, y)
  local shape = CHORDS[settings.chord + 1]
  local n = key_note(x, y)
  if #shape == 1 then return {n} end
  local d = settings.inkey and key_degree(x, y) or degree_of(n)
  if not d then return {n} end
  local t = {}
  for i, o in ipairs(shape) do t[i] = degree_note(d + o) end
  return t
end

-- notes --------------------------------------------------------------------

-- the same pitch can sit under several keys: only the first sends note on,
-- only the last to let go sends note off
local function note_on(n, ch)
  if n < 0 or n > 127 then return end
  local k = ch * 128 + n
  count[k] = (count[k] or 0) + 1
  if count[k] == 1 then midi_note_on(n, settings.vel, ch) end
end

local function note_off(n, ch)
  local k = ch * 128 + n
  if not count[k] then return end
  count[k] = count[k] - 1
  if count[k] <= 0 then
    count[k] = nil
    midi_note_off(n, 0, ch)
  end
end

local function start_key(i, x, y)
  local k = {ch = settings.ch, notes = key_notes(x, y)}
  for _, n in ipairs(k.notes) do note_on(n, k.ch) end
  keys[i] = k
end

local function stop_key(i)
  local k = keys[i]
  if not k then return end
  for _, n in ipairs(k.notes) do note_off(n, k.ch) end
  keys[i] = nil
end

local function release_latched()
  for i in pairs(keys) do
    if not down[i] then stop_key(i) end
  end
end

local function panic()
  for i in pairs(keys) do keys[i] = nil end
  for k in pairs(count) do
    midi_note_off(k % 128, 0, k // 128)
    count[k] = nil
  end
  for c = 1, 16 do midi_cc(123, 0, c) end
  bend, bend_to = 0, 0
  hold = false
  dirty = true
end

-- pitch bend glides to bend_to so a key press doesn't jump
local function send_bend()
  local v = max(0, min(16383, 8192 + floor(bend * 8192 + 0.5)))
  midi_tx(0xE0 + settings.ch - 1, v & 0x7F, v >> 7)
end

metro.init(function()
  if bend == bend_to then return end
  if bend < bend_to then bend = min(bend_to, bend + BEND_STEP)
  else bend = max(bend_to, bend - BEND_STEP) end
  send_bend()
end, 0.01):start()

-- keys ---------------------------------------------------------------------

local ctl = {
  [1] = function(z) if z == 1 and settings.oct > -1 then settings.oct = settings.oct - 1; changed() end end,
  [2] = function(z) if z == 1 and settings.oct < 6 then settings.oct = settings.oct + 1; changed() end end,
  [4] = function(z)
    if z == 0 then return end
    hold = not hold
    if not hold then release_latched() end
  end,
  [11] = function(z) if z == 1 then settings.chord = (settings.chord + 1) % #CHORDS; changed() end end,
  [13] = function(z) bend_to = z == 1 and -1 or (bend_to < 0 and 0 or bend_to) end,
  [14] = function(z) bend_to = z == 1 and 1 or (bend_to > 0 and 0 or bend_to) end,
  [16] = function(z) if z == 1 then page = page == 'play' and 'set' or 'play' end end,
}
for i, v in ipairs(VELS) do
  ctl[5 + i] = function(z) if z == 1 then settings.vel = v; changed() end end
end

local function settings_key(x, y)
  if y == 1 then
    if x <= 12 then settings.root = x - 1
    elseif x == 15 then settings.inkey = false
    elseif x == 16 then settings.inkey = true end
  elseif y == 2 and SCALES[x] then settings.scale = x
  elseif y == 3 and x <= 12 then settings.rsemi = x
  elseif y == 4 and x <= 8 then settings.rdeg = x
  elseif y == 5 then settings.ch = x
  elseif y == 6 then settings.vel = x * 8 - 1
  elseif y == 7 and x == 16 then panic(); return
  else return end
  changed()
end

function event_grid(x, y, z)
  if y == 8 then
    if ctl[x] then ctl[x](z) end
    dirty = true
    return
  end
  if page == 'set' then
    if z == 1 then settings_key(x, y) end
    return
  end
  local i = (y - 1) * 16 + x
  if z == 1 then
    down[i] = true
    if keys[i] then -- latched by hold: this press stops it
      stop_key(i)
      skip[i] = true
    else
      start_key(i, x, y)
    end
  else
    down[i] = nil
    if skip[i] then skip[i] = nil
    elseif not hold then stop_key(i) end
  end
  dirty = true
end

-- drawing ------------------------------------------------------------------

local function draw_play()
  local lit = {}
  for _, k in pairs(keys) do
    for _, n in ipairs(k.notes) do lit[n] = true end
  end
  for y = 1, 7 do
    for x = 1, 16 do
      local n = key_note(x, y)
      local l
      if lit[n] then l = 15
      elseif (n - settings.root) % 12 == 0 then l = 10
      elseif settings.inkey then l = 4
      elseif in_scale(n) then l = 5
      else l = 1 end
      grid_led(x, y, l)
    end
  end
end

local function draw_settings()
  for x = 1, 12 do
    grid_led(x, 1, x - 1 == settings.root and 15 or (BLACK[x - 1] and 2 or 5))
  end
  grid_led(15, 1, settings.inkey and 3 or 12)
  grid_led(16, 1, settings.inkey and 12 or 3)
  for x = 1, #SCALES do grid_led(x, 2, x == settings.scale and 15 or 4) end
  for x = 1, 12 do grid_led(x, 3, x == settings.rsemi and 15 or ((x == 5 or x == 7) and 6 or 3)) end
  for x = 1, 8 do grid_led(x, 4, x == settings.rdeg and 15 or (x == 3 and 6 or 3)) end
  for x = 1, 16 do grid_led(x, 5, x == settings.ch and 15 or 3) end
  for x = 1, 16 do grid_led(x, 6, x * 8 - 1 <= settings.vel and 8 or 2) end
  grid_led(16, 7, 6)
end

function redraw()
  grid_led_all(0)
  if page == 'play' then draw_play() else draw_settings() end
  grid_led(1, 8, 4 + max(0, 2 - settings.oct) * 4)
  grid_led(2, 8, min(15, 4 + max(0, settings.oct - 2) * 3))
  grid_led(4, 8, hold and 15 or 3)
  for i, v in ipairs(VELS) do grid_led(5 + i, 8, settings.vel >= v and 4 + 3 * i or 2) end
  grid_led(11, 8, ({3, 9, 15})[settings.chord + 1])
  grid_led(13, 8, bend_to < 0 and 15 or 4)
  grid_led(14, 8, bend_to > 0 and 15 or 4)
  grid_led(16, 8, page == 'set' and 15 or 5)
  grid_refresh()
end

metro.init(function()
  if save_in > 0 then
    save_in = save_in - 1
    if save_in == 0 then pset_write(1, settings) end
  end
  if dirty then
    dirty = false
    redraw()
  end
end, 1 / 30):start()
