-- isokey
-- isomorphic MIDI keyboard for a 16x8 iii grid
--
-- rows 2-8 play notes: one key right = one step up, one row up = the row
-- interval (default: a fourth, 5 semitones, like a bass or a LinnStrument).
-- chromatic: every semitone, the scale lit (root bright, scale notes dim).
-- in key: only the scale's notes, so every key is "right".
-- every key sounding the same pitch lights up.
--
-- row 1 (always):
--   1 octave down  2 octave up (both together: back to the default octave)
--   4 sustain: hold it like a pedal, double-tap to latch, tap to unlatch
--   6-9 velocity 40 / 70 / 100 / 127; press the lit one again to humanize
--   11 chords: off / triads / sevenths  13 bend down  14 bend up (hold)
--   16 settings page
--
-- settings page (choosing a root or scale shows its name):
--   row 2  root C..B (cols 1-12), 15 chromatic, 16 in key
--   row 3  scale (see SCALES)
--   row 4  row interval in semitones, chromatic (1-12)
--   row 5  row interval in scale degrees, in key (1-8)
--   row 6  MIDI channel
--   row 7  velocity (fine)
--   row 8  16 panic (all notes off)
--
-- notes go out USB MIDI and, on parterre, the TRS MIDI jack too.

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
VELS = {40, 70, 100, 127}
HUMANIZE = 5 -- humanized velocity varies by up to this much either way
CHORDS = {{0}, {0, 2, 4}, {0, 2, 4, 6}} -- in scale degrees
BEND_STEP = 0.15 -- per 10 ms tick: full bend in about 70 ms
DOUBLE_TAP = 0.3 -- seconds between sustain taps to latch
TEXT_TIME = 1.5 -- seconds a name stays up after letting go of the key
DEFAULT_OCT = 2 -- bottom-left key in octave 2 (C2 = note 36 for root C)

-- 3x5 font for the names: five rows of three pixels each
FONT = {
  A = {'010', '101', '111', '101', '101'}, B = {'110', '101', '110', '101', '110'},
  C = {'011', '100', '100', '100', '011'}, D = {'110', '101', '101', '101', '110'},
  E = {'111', '100', '110', '100', '111'}, F = {'111', '100', '110', '100', '100'},
  G = {'011', '100', '101', '101', '011'}, H = {'101', '101', '111', '101', '101'},
  I = {'111', '010', '010', '010', '111'}, J = {'001', '001', '001', '101', '010'},
  K = {'101', '101', '110', '101', '101'}, L = {'100', '100', '100', '100', '111'},
  M = {'101', '111', '111', '101', '101'}, N = {'110', '101', '101', '101', '101'},
  O = {'010', '101', '101', '101', '010'}, P = {'110', '101', '110', '100', '100'},
  R = {'110', '101', '110', '101', '101'}, U = {'101', '101', '101', '101', '111'},
  W = {'101', '101', '111', '111', '101'}, X = {'101', '101', '010', '101', '101'},
  Y = {'101', '101', '010', '010', '010'}, ['#'] = {'101', '111', '101', '111', '101'},
}

local floor, min, max, random = math.floor, math.min, math.max, math.random
local BLACK = {[1] = true, [3] = true, [6] = true, [8] = true, [10] = true}

settings = {root = 0, scale = 1, inkey = false, rsemi = 5, rdeg = 3, oct = DEFAULT_OCT,
            ch = 1, vel = 100, human = false, chord = 0}
pset_init('isokey')
local saved = pset_read(1)
if saved then for k, v in pairs(saved) do settings[k] = v end end
local save_in = 0 -- redraw ticks until settings are written (flash writes are slow)
local function changed() save_in = 60; dirty = true end

page = 'play'
dirty = true
local keys = {}   -- key index -> {ch, notes}: what that key is sounding
local down = {}   -- key index -> true while physically pressed
local count = {}  -- ch*128+note -> number of keys sounding it
local bend, bend_to = 0, 0
local oct_down = {}
local sus = {pressed = false, latched = false, last = -1}
local text, text_held, text_until = nil, false, 0

-- pitch maths --------------------------------------------------------------

local function scale() return SCALES[settings.scale][2] end
local function base() return 12 * (settings.oct + 1) + settings.root end

local function degree_note(d)
  local s = scale()
  return base() + 12 * (d // #s) + s[d % #s + 1]
end

-- keyboard rows are 2-8, row 8 the lowest
local function key_degree(x, y) return (x - 1) + (8 - y) * settings.rdeg end

local function key_note(x, y)
  if settings.inkey then return degree_note(key_degree(x, y)) end
  return base() + (x - 1) + (8 - y) * settings.rsemi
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

local function velocity()
  local v = settings.vel
  if settings.human then v = v + random(-HUMANIZE, HUMANIZE) end
  return max(1, min(127, v))
end

-- the same pitch can sit under several keys: only the first sends note on,
-- only the last to let go sends note off
local function note_on(n, ch)
  if n < 0 or n > 127 then return end
  local k = ch * 128 + n
  count[k] = (count[k] or 0) + 1
  if count[k] == 1 then midi_note_on(n, velocity(), ch) end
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

-- sustain is done here rather than with CC64, so it works on any synth:
-- released keys keep sounding until the sustain lets go
local function sustaining() return sus.pressed or sus.latched end

local function release_sustained()
  for i in pairs(keys) do
    if not down[i] then stop_key(i) end
  end
end

local function sustain_key(z)
  local was = sustaining()
  if z == 1 then
    local now = get_time()
    if now - sus.last < DOUBLE_TAP then
      sus.latched = true
    elseif sus.latched then
      sus.latched = false -- a single tap unlatches; held, it sustains like a pedal
      sus.pressed = true
    else
      sus.pressed = true
    end
    sus.last = now
  else
    sus.pressed = false
  end
  if was and not sustaining() then release_sustained() end
end

local function panic()
  for i in pairs(keys) do keys[i] = nil end
  for k in pairs(count) do
    midi_note_off(k % 128, 0, k // 128)
    count[k] = nil
  end
  for c = 1, 16 do midi_cc(123, 0, c) end
  bend, bend_to = 0, 0
  sus.pressed, sus.latched = false, false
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

-- the octave keys: pressing the second while holding the first goes back to
-- the default octave
local function octave_key(x, z)
  oct_down[x] = z == 1 or nil
  if z == 0 then return end
  if oct_down[3 - x] then settings.oct = DEFAULT_OCT
  elseif x == 1 then settings.oct = max(-1, settings.oct - 1)
  else settings.oct = min(6, settings.oct + 1) end
  changed()
end

local ctl = {
  [1] = function(z) octave_key(1, z) end,
  [2] = function(z) octave_key(2, z) end,
  [4] = sustain_key,
  [11] = function(z) if z == 1 then settings.chord = (settings.chord + 1) % #CHORDS; changed() end end,
  [13] = function(z) bend_to = z == 1 and -1 or (bend_to < 0 and 0 or bend_to) end,
  [14] = function(z) bend_to = z == 1 and 1 or (bend_to > 0 and 0 or bend_to) end,
  [16] = function(z) if z == 1 then page = page == 'play' and 'set' or 'play' end end,
}
for i, v in ipairs(VELS) do
  ctl[5 + i] = function(z)
    if z == 0 then return end
    if settings.vel == v then settings.human = not settings.human
    else settings.vel = v end
    changed()
  end
end

local function show_text(s)
  text, text_held = s, true
end

local function settings_key(x, y, z)
  if z == 0 then
    if text_held and (y == 2 or y == 3) then
      text_held = false
      text_until = get_time() + TEXT_TIME
      dirty = true
    end
    return
  end
  if y == 2 then
    if x <= 12 then settings.root = x - 1; show_text(NOTE_NAMES[x])
    elseif x == 15 then settings.inkey = false; show_text('CHR')
    elseif x == 16 then settings.inkey = true; show_text('KEY')
    else return end
  elseif y == 3 and SCALES[x] then settings.scale = x; show_text(SCALES[x][1])
  elseif y == 4 and x <= 12 then settings.rsemi = x
  elseif y == 5 and x <= 8 then settings.rdeg = x
  elseif y == 6 then settings.ch = x
  elseif y == 7 then settings.vel = x * 8 - 1
  elseif y == 8 and x == 16 then panic(); return
  else return end
  changed()
end

function event_grid(x, y, z)
  if y == 1 then
    if ctl[x] then ctl[x](z) end
    dirty = true
    return
  end
  if page == 'set' then
    settings_key(x, y, z)
    return
  end
  local i = (y - 1) * 16 + x
  if z == 1 then
    down[i] = true
    stop_key(i) -- still sounding from the sustain: play it again
    start_key(i, x, y)
  else
    down[i] = nil
    if not sustaining() then stop_key(i) end
  end
  dirty = true
end

-- drawing ------------------------------------------------------------------

local function draw_text(s, y0)
  local w = #s * 4 - 1
  local x = floor((16 - w) / 2) + 1
  for c in s:gmatch('.') do
    local g = FONT[c]
    if g then
      for r = 1, 5 do
        for p = 1, 3 do
          if g[r]:sub(p, p) == '1' then grid_led(x + p - 1, y0 + r - 1, 15) end
        end
      end
    end
    x = x + 4
  end
end

local function draw_play()
  local lit = {}
  for _, k in pairs(keys) do
    for _, n in ipairs(k.notes) do lit[n] = true end
  end
  for y = 2, 8 do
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
    grid_led(x, 2, x - 1 == settings.root and 15 or (BLACK[x - 1] and 2 or 5))
  end
  grid_led(15, 2, settings.inkey and 3 or 12)
  grid_led(16, 2, settings.inkey and 12 or 3)
  for x = 1, #SCALES do grid_led(x, 3, x == settings.scale and 15 or 4) end
  if text then -- the name of the root or scale just chosen covers rows 4-8
    draw_text(text, 4)
    return
  end
  for x = 1, 12 do grid_led(x, 4, x == settings.rsemi and 15 or ((x == 5 or x == 7) and 6 or 3)) end
  for x = 1, 8 do grid_led(x, 5, x == settings.rdeg and 15 or (x == 3 and 6 or 3)) end
  for x = 1, 16 do grid_led(x, 6, x == settings.ch and 15 or 3) end
  for x = 1, 16 do grid_led(x, 7, x * 8 - 1 <= settings.vel and 8 or 2) end
  grid_led(16, 8, 6)
end

function redraw()
  grid_led_all(0)
  if page == 'play' then draw_play() else draw_settings() end
  grid_led(1, 1, 4 + max(0, DEFAULT_OCT - settings.oct) * 4)
  grid_led(2, 1, min(15, 4 + max(0, settings.oct - DEFAULT_OCT) * 3))
  grid_led(4, 1, sus.latched and 15 or (sus.pressed and 10 or 3))
  -- humanize: the velocity keys pulse
  local pulse = settings.human and (0.55 + 0.45 * math.sin(get_time() * 5)) or 1
  for i, v in ipairs(VELS) do
    grid_led(5 + i, 1, settings.vel >= v and max(2, floor((4 + 3 * i) * pulse + 0.5)) or 2)
  end
  grid_led(11, 1, ({3, 9, 15})[settings.chord + 1])
  grid_led(13, 1, bend_to < 0 and 15 or 4)
  grid_led(14, 1, bend_to > 0 and 15 or 4)
  grid_led(16, 1, page == 'set' and 15 or 5)
  grid_refresh()
end

local frame = 0
metro.init(function()
  if save_in > 0 then
    save_in = save_in - 1
    if save_in == 0 then pset_write(1, settings) end
  end
  if text and not text_held and get_time() >= text_until then
    text = nil
    dirty = true
  end
  frame = frame + 1
  if dirty or (settings.human and frame % 3 == 0) then -- the pulse needs only 10 fps
    dirty = false
    redraw()
  end
end, 1 / 30):start()
