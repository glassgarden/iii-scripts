# draws the page pictures in Readme.md (opxy-mix.svg, opxy-send.svg, opxy-synth.svg,
# opxy-env.svg, opxy-mod.svg, opxy-global.svg) with the LED levels opxy.lua's redraw()
# uses, filled with example values
# usage: python opxy-layout.py <output folder>
import os
import sys

OUT = sys.argv[1]
C, G = 38, 6  # cell, gap
P = C + G
PAGES = ['mix', 'send', 'synth', 'env', 'mod', 'global']


def color(l):
    off, on = (38, 38, 38), (255, 226, 160)
    t = l / 15
    return '#%02x%02x%02x' % tuple(round(a + (b - a) * t) for a, b in zip(off, on))


def ink(l):
    return '#1a1a1a' if l >= 8 else '#c8c8c8'


def svg(cells, row_labels, title, right_w=300):
    x0, y0 = 20, 66
    W = x0 + 16 * P + right_w
    H = y0 + 8 * P + 20
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica, Arial, sans-serif">',
         f'<rect width="{W}" height="{H}" rx="14" fill="#141414"/>',
         f'<text x="{x0}" y="28" fill="#f0f0f0" font-size="18" font-weight="bold">{title}</text>']
    for (x, y), (l, txt) in sorted(cells.items(), key=lambda c: (c[0][1], c[0][0])):
        px, py = x0 + (x - 1) * P, y0 + (y - 1) * P
        o.append(f'<rect x="{px}" y="{py}" width="{C}" height="{C}" rx="5" fill="{color(l)}"/>')
        if txt:
            fs = 11 if len(txt) <= 3 else 9
            o.append(f'<text x="{px + C / 2}" y="{py + C / 2 + 4}" fill="{ink(l)}" font-size="{fs}" text-anchor="middle">{txt}</text>')
    for x, txt in TOP.items():  # names of the control groups above row 1
        o.append(f'<text x="{x0 + (x - 1) * P + C / 2}" y="{y0 - 8}" fill="#e0e0e0" font-size="10" text-anchor="middle">{txt}</text>')
    lx = x0 + 16 * P + 10
    for y, txt in row_labels.items():
        o.append(f'<text x="{lx}" y="{y0 + (y - 1) * P + C / 2 + 5}" fill="#e0e0e0" font-size="13">{txt}</text>')
    o.append('</svg>')
    return '\n'.join(o)


def write(name, text):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


TOP = {3.5: 'pages', 9.5: 'fine · glide · follow · bar', 12.5: 'scene', 15.5: 'transport'}


# row 1, as redraw() draws it with the defaults (glide 0, follow on, scene at next bar, stopped)
def row1(page):
    c = {(x, 1): (0, '') for x in range(1, 17)}
    for i, p in enumerate(PAGES, 1):
        c[(i, 1)] = (12 if p == page else 3, p if len(p) <= 4 else p[:3])
    c[(8, 1)] = (3, 'fine')
    c[(9, 1)] = (2, 'gld')
    c[(10, 1)] = (10, 'fol')
    c[(11, 1)] = (10, 'bar')
    c[(12, 1)] = (5, '◀')
    c[(13, 1)] = (5, '▶')
    c[(15, 1)] = (8, '■')
    c[(16, 1)] = (5, '▶')
    return c


# the fader maths and levels of opxy.lua
def key_value(i, n, mid):
    if mid is None:
        return int(i * 127 / (n - 1) + 0.5)
    h = n // 2
    if i < h:
        return int(i * mid / (h - 1) + 0.5)
    return mid + int((i - h) * (127 - mid) / (h - 1) + 0.5)


def value_key(v, n, mid):
    if mid is None:
        return int(v * (n - 1) / 127 + 0.5)
    h = n // 2
    if v < mid:
        return int(v * (h - 1) / mid + 0.5)
    if v == mid:
        return h - 1
    return h + int((v - mid) * (h - 1) / (127 - mid) + 0.5)


def fader(n, v, mid=None, fill=5):
    h = n // 2
    at = None if v is None else value_key(v, n, mid)
    out = []
    for i in range(n):
        l = 1
        if mid is not None and i in (h - 1, h):
            l = 3
        if at is not None:
            if i == at or (mid is not None and v == mid and i == h):
                l = 12
            elif (mid is None and i < at) or (mid is not None and v < mid and at < i < h) or \
                    (mid is not None and v > mid and h <= i < at):
                l = fill
        out.append(l)
    return out


def blank(page):
    c = row1(page)
    for y in range(2, 9):
        for x in range(1, 17):
            c[(x, y)] = (0, '')
    return c


def hfader(c, y, x, n, v, mid=None):
    for i, l in enumerate(fader(n, v, mid)):
        c[(x + i, y)] = (l, '')


def vfader(c, x, n, v, fill):
    for i, l in enumerate(fader(n, v, None, fill)):
        c[(x, n + 1 - i)] = (l, '')


def track_row(c, sel=1):
    for t in range(1, 17):
        c[(t, 8)] = (15 if t == sel else (4 if t <= 8 else 2), str(t))


# mix: track volumes, track 6 muted, aux 9-16 dimmer; track 4 never touched
cells = blank('mix')
vols = [100, 90, 110, None, 70, 120, 60, 80, 100, 64, 40, 127, 90, 75, 50, 30]
for t, v in enumerate(vols, 1):
    vfader(cells, t, 6, v, 6 if t <= 8 else 4)
    cells[(t, 8)] = (2 if t == 6 else 10, 'M' if t == 6 else str(t))
labels = {2: '127', 4: 'volume: one column', 5: 'per track, 1–16', 7: '0', 8: 'mute (lit = playing)'}
write('opxy-mix.svg', svg(cells, labels, 'opxy · mix page'))

# send: FX I for tracks 1-8, FX II for tracks 1-8
cells = blank('send')
fx1 = [127, 80, 40, 0, 60, 100, 20, None]
fx2 = [0, 40, 90, 127, None, 20, 60, 30]
for t in range(8):
    vfader(cells, t + 1, 7, fx1[t], 5)
    vfader(cells, t + 9, 7, fx2[t], 5)
labels = {2: '127', 4: 'cols 1–8: FX I send, tracks 1–8', 5: 'cols 9–16: FX II send, tracks 1–8', 8: '0'}
write('opxy-send.svg', svg(cells, labels, 'opxy · send page'))

# synth: four knobs, cutoff, resonance of the selected track (track 1)
cells = blank('synth')
for y, v in zip(range(2, 8), [64, 30, 100, 127, 80, 20]):
    hfader(cells, y, 1, 16, v)
track_row(cells)
labels = {2: 'knob 1 (dark grey)', 3: 'knob 2 (mid grey)', 4: 'knob 3 (light grey)', 5: 'knob 4 (white)',
          6: 'filter cutoff', 7: 'filter resonance', 8: 'track select'}
write('opxy-synth.svg', svg(cells, labels, 'opxy · synth page (track 1)'))

# env
cells = blank('env')
for y, (a, b) in zip(range(2, 8), [(0, 40), (60, 80), (100, 64), (40, 50), (90, 0), (110, 0)]):
    hfader(cells, y, 1, 8, a)
    hfader(cells, y, 9, 8, b)
track_row(cells)
labels = {2: 'attack  (amp | filter)', 3: 'decay', 4: 'sustain', 5: 'release',
          6: 'filter env amount | key tracking', 7: 'engine volume | portamento', 8: 'track select'}
write('opxy-env.svg', svg(cells, labels, 'opxy · env page (track 1)'))

# mod
cells = blank('mod')
for y, v in zip(range(2, 6), [20, 64, 100, 0]):
    hfader(cells, y, 1, 16, v)
hfader(cells, 6, 1, 16, 90, 64)
hfader(cells, 7, 1, 8, 50)
hfader(cells, 7, 9, 8, None)
track_row(cells)
labels = {2: 'LFO parameter 1', 3: 'LFO parameter 2', 4: 'LFO parameter 3', 5: 'LFO parameter 4',
          6: 'pan (centre: the middle two)', 7: 'tape send | external send', 8: 'track select'}
write('opxy-mod.svg', svg(cells, labels, 'opxy · mod page (track 1)'))

# global: tempo, groove, EQ, scenes (scene 3 current)
cells = blank('global')
hfader(cells, 2, 1, 16, 56)
hfader(cells, 3, 1, 16, 63, 63)
hfader(cells, 4, 1, 16, 80, 64)
hfader(cells, 5, 1, 16, 64, 64)
hfader(cells, 6, 1, 16, 40, 64)
for s in range(1, 33):
    cells[((s - 1) % 16 + 1, 7 + (s - 1) // 16)] = (15 if s == 3 else 2, str(s))
labels = {2: 'tempo (40–220 BPM)', 3: 'groove (centre: none)', 4: 'EQ low', 5: 'EQ mid', 6: 'EQ high',
          7: 'scenes 1–16', 8: 'scenes 17–32'}
write('opxy-global.svg', svg(cells, labels, 'opxy · global page'))
