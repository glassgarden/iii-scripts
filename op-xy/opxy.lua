-- opxy
-- hands-on control of the teenage engineering OP-XY from a 16x8 iii grid
--
-- plug the grid into OP-XY's usb-c port (OP-XY is the usb host), then on
-- OP-XY: com > M2 (midi) > devices > the grid: receive "other" (CCs) on.
-- CC map: https://midi.guide/d/teenage-engineering/op-xy/
--
-- row 8 (always):
--   1 mix  2 send  3 synth  4 env  5 mod  6 global
--   8 fine (hold)  9 glide  10 follow  11 scene at next bar
--   12 prev scene  13 next scene  15 stop  16 play
--
-- mix    cols = tracks 1-16, rows 1-6 volume, row 7 mute
-- send   cols 1-8 FX I send, cols 9-16 FX II send (tracks 1-8), rows 1-7
-- synth  rows 1-4 track params 1-4 (the four knobs), 5 cutoff, 6 resonance
-- env    rows 1-4 amp ADSR (left) / filter ADSR (right)
--        row 5 filter env amount / key tracking, row 6 engine volume / portamento
-- mod    rows 1-4 LFO params 1-4, row 5 pan, row 6 tape send / external send
-- global row 1 tempo, 2 groove, 3-5 EQ low/mid/high, rows 6-7 scenes 1-32
-- synth, env and mod edit the track chosen on row 7.
--
-- hold fine and press a fader: keys right of (or above) its middle nudge the
-- value up by 1, 2, 4, 8, 16 going outwards, keys left of (or below) nudge down.
-- glide (key 9) cycles how long a press takes to reach its value.

-- MIDI channel of each OP-XY track (OP-XY's default: track n on channel n)
CH = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
GLIDES = {0, 0.25, 1, 4} -- seconds
TICK = 0.02

local floor, abs, min, max = math.floor, math.abs, math.min, math.max

local PAGES = {'mix', 'send', 'synth', 'env', 'mod', 'global'}

-- a horizontal fader: row y, columns x..x+n-1; mid = the centre value for
-- bipolar parameters (pan, groove, EQ); ch = fixed channel (default: the
-- selected track's channel)
local function H(y, cc, x, n, mid, ch) return {y = y, cc = cc, x = x or 1, n = n or 16, mid = mid, ch = ch} end

local LAYOUT = {
  synth = {H(1, 12), H(2, 13), H(3, 14), H(4, 15), H(5, 32), H(6, 33)},
  env = {
    H(1, 20, 1, 8), H(2, 21, 1, 8), H(3, 22, 1, 8), H(4, 23, 1, 8),
    H(1, 24, 9, 8), H(2, 25, 9, 8), H(3, 26, 9, 8), H(4, 27, 9, 8),
    H(5, 34, 1, 8), H(5, 35, 9, 8), H(6, 31, 1, 8), H(6, 29, 9, 8),
  },
  mod = {H(1, 40), H(2, 41), H(3, 42), H(4, 43), H(5, 10, 1, 16, 64), H(6, 37, 1, 8), H(6, 36, 9, 8)},
  global = {
    H(1, 80, 1, 16, nil, 1), H(2, 81, 1, 16, 63, 1),
    H(3, 90, 1, 16, 64, 1), H(4, 90, 1, 16, 64, 2), H(5, 90, 1, 16, 64, 3),
  },
}

-- last value sent to or received from OP-XY, by ch*128+cc; nil = not known yet
val = {}
glides = {}
page = 'mix'
sel = 1 -- selected track
scene = nil
playing = false
fine = false
dirty = true

settings = {glide = 1, follow = true, delayed = true}
pset_init('opxy')
local saved = pset_read(1)
if saved then for k, v in pairs(saved) do settings[k] = v end end
local function save() pset_write(1, settings) end

local function send(ch, cc, v)
  val[ch * 128 + cc] = v
  midi_cc(cc, v, ch)
  dirty = true
end

-- moves a parameter to v, gliding there if glide is on
local function set(ch, cc, v)
  local k = ch * 128 + cc
  local t = GLIDES[settings.glide]
  local from = val[k]
  if t == 0 or from == nil or from == v then
    glides[k] = nil
    send(ch, cc, v)
  else
    glides[k] = {ch = ch, cc = cc, from = from, to = v, i = 0, n = max(1, floor(t / TICK))}
  end
end

local function nudge(ch, cc, d)
  if d == 0 then return end
  local k = ch * 128 + cc
  glides[k] = nil
  send(ch, cc, min(127, max(0, (val[k] or 64) + d)))
end

metro.init(function()
  for k, g in pairs(glides) do
    g.i = g.i + 1
    local v = floor(g.from + (g.to - g.from) * g.i / g.n + 0.5)
    if v ~= val[k] then send(g.ch, g.cc, v) end
    if g.i >= g.n then glides[k] = nil end
  end
end, TICK):start()

-- fader maths: key index i (0..n-1) <-> value 0..127. Bipolar faders give
-- the two middle keys the centre value so it can be hit exactly.
local function key_value(i, n, mid)
  if not mid then return floor(i * 127 / (n - 1) + 0.5) end
  local h = n // 2
  if i < h then return floor(i * mid / (h - 1) + 0.5) end
  return mid + floor((i - h) * (127 - mid) / (h - 1) + 0.5)
end

local function value_key(v, n, mid)
  if not mid then return floor(v * (n - 1) / 127 + 0.5) end
  local h = n // 2
  if v < mid then return floor(v * (h - 1) / mid + 0.5) end
  if v == mid then return h - 1 end
  return h + floor((v - mid) * (h - 1) / (127 - mid) + 0.5)
end

-- fine mode: distance from the fader's middle picks the step
local function nudge_amount(i, n)
  local d = i - (n - 1) / 2
  if d == 0 then return 0 end
  local step = min(1 << (floor(abs(d) + 0.5) - 1), 16)
  return d > 0 and step or -step
end

-- draws fader cells through led(i, level)
local function draw_fader(led, n, v, mid, fill)
  local h = n // 2
  local at = v and value_key(v, n, mid)
  for i = 0, n - 1 do
    local l = 1
    if mid and (i == h - 1 or i == h) then l = 3 end
    if at then
      if i == at or (mid and v == mid and i == h) then
        l = 12
      elseif (not mid and i < at) or (mid and v < mid and i > at and i < h) or (mid and v > mid and i < at and i >= h) then
        l = fill
      end
    end
    led(i, l)
  end
end

local function fader_key(c, ch, i)
  if fine then nudge(ch, c.cc, nudge_amount(i, c.n))
  else set(ch, c.cc, key_value(i, c.n, c.mid)) end
end

-- vertical faders on the mix and send pages: column x, rows 1..n (top = 127)
local function vfader(x, n, ch, cc, fill)
  draw_fader(function(i, l) grid_led(x, n - i, l) end, n, val[ch * 128 + cc], nil, fill)
end

local function muted(t) return (val[CH[t] * 128 + 9] or 0) > 0 end

local function select_track(t)
  sel = t
  if settings.follow then midi_cc(102, t - 1, 1) end
  dirty = true
end

local function goto_scene(s)
  scene = s
  midi_cc(settings.delayed and 82 or 85, s - 1, 1)
  dirty = true
end

local function step_scene(d)
  midi_cc(d > 0 and 84 or 83, 127, 1)
  if scene then scene = min(99, max(1, scene + d)) end
  dirty = true
end

local nav = {
  [8] = function(z) fine = z == 1; dirty = true end,
  [9] = function(z) if z == 1 then settings.glide = settings.glide % #GLIDES + 1; save() end end,
  [10] = function(z) if z == 1 then settings.follow = not settings.follow; save() end end,
  [11] = function(z) if z == 1 then settings.delayed = not settings.delayed; save() end end,
  [12] = function(z) if z == 1 then step_scene(-1) end end,
  [13] = function(z) if z == 1 then step_scene(1) end end,
  [15] = function(z) if z == 1 then midi_cc(105, 127, 1); playing = false end end,
  [16] = function(z) if z == 1 then midi_cc(104, 127, 1); playing = true end end,
}

function event_grid(x, y, z)
  if y == 8 then
    if PAGES[x] then
      if z == 1 then page = PAGES[x] end
    elseif nav[x] then
      nav[x](z)
    end
    dirty = true
    return
  end
  if z == 0 then return end

  if page == 'mix' then
    local ch = CH[x]
    if y == 7 then send(ch, 9, muted(x) and 0 or 127)
    else fader_key({cc = 7, n = 6}, ch, 6 - y) end
  elseif page == 'send' then
    local t = (x - 1) % 8 + 1
    fader_key({cc = x <= 8 and 38 or 39, n = 7}, CH[t], 7 - y)
  elseif page == 'global' and y >= 6 then
    goto_scene((y - 6) * 16 + x)
  elseif y == 7 then
    select_track(x)
  else
    for _, c in ipairs(LAYOUT[page]) do
      if c.y == y and x >= c.x and x < c.x + c.n then
        fader_key(c, c.ch or CH[sel], x - c.x)
        break
      end
    end
  end
end

local function redraw()
  grid_led_all(0)
  for i, p in ipairs(PAGES) do grid_led(i, 8, p == page and 12 or 3) end
  grid_led(8, 8, fine and 15 or 3)
  grid_led(9, 8, ({2, 6, 10, 15})[settings.glide])
  grid_led(10, 8, settings.follow and 10 or 2)
  grid_led(11, 8, settings.delayed and 10 or 2)
  grid_led(12, 8, 5)
  grid_led(13, 8, 5)
  grid_led(15, 8, playing and 3 or 8)
  grid_led(16, 8, playing and 15 or 5)

  if page == 'mix' then
    for t = 1, 16 do
      vfader(t, 6, CH[t], 7, t <= 8 and 6 or 4)
      grid_led(t, 7, muted(t) and 2 or 10)
    end
  elseif page == 'send' then
    for x = 1, 16 do vfader(x, 7, CH[(x - 1) % 8 + 1], x <= 8 and 38 or 39, 5) end
  else
    for _, c in ipairs(LAYOUT[page]) do
      local ch = c.ch or CH[sel]
      draw_fader(function(i, l) grid_led(c.x + i, c.y, l) end, c.n, val[ch * 128 + c.cc], c.mid, 5)
    end
    if page == 'global' then
      for s = 1, 32 do grid_led((s - 1) % 16 + 1, 6 + (s - 1) // 16, s == scene and 15 or 2) end
    else
      for t = 1, 16 do grid_led(t, 7, t == sel and 15 or (t <= 8 and 4 or 2)) end
    end
  end
  grid_refresh()
end

-- OP-XY's knobs and transport, when it sends them, keep the grid in step
function event_midi(b1, b2, b3)
  if b1 == 0xFA or b1 == 0xFB then
    playing = true
    dirty = true
  elseif b1 == 0xFC then
    playing = false
    dirty = true
  elseif b1 >= 0xB0 and b1 <= 0xBF then
    local ch = (b1 & 15) + 1
    val[ch * 128 + b2] = b3
    if b2 == 102 and ch == 1 and b3 < 16 then sel = b3 + 1 end
    if b2 == 82 or b2 == 85 then scene = b3 + 1 end
    dirty = true
  end
end

metro.init(function()
  if dirty then
    dirty = false
    redraw()
  end
end, 1 / 30):start()
