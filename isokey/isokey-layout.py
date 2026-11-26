# draws isokey-play.svg and isokey-settings.svg, the layout pictures in isokey.md
# usage: python isokey-layout.py <output folder>
import sys, os
OUT = sys.argv[1]
C, G = 38, 6           # cell, gap
P = C + G
NAMES = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
MAJOR = [0,2,4,5,7,9,11]

def color(l):
    off, on = (38,38,38), (255,226,160)
    t = l / 15
    return '#%02x%02x%02x' % tuple(round(a + (b - a) * t) for a, b in zip(off, on))

def ink(l): return '#1a1a1a' if l >= 8 else '#c8c8c8'

def svg(cells, row_labels, bottom, title, right_w=330):
    x0, y0 = 20, 50
    W = x0 + 16 * P + right_w
    H = y0 + 8 * P + 50
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica, Arial, sans-serif">',
         f'<rect width="{W}" height="{H}" rx="14" fill="#141414"/>',
         f'<text x="{x0}" y="32" fill="#f0f0f0" font-size="18" font-weight="bold">{title}</text>']
    for (x, y), (l, txt) in cells.items():
        px, py = x0 + (x - 1) * P, y0 + (y - 1) * P
        o.append(f'<rect x="{px}" y="{py}" width="{C}" height="{C}" rx="5" fill="{color(l)}"/>')
        if txt:
            fs = 11 if len(txt) <= 3 else 9
            o.append(f'<text x="{px + C/2}" y="{py + C/2 + 4}" fill="{ink(l)}" font-size="{fs}" text-anchor="middle">{txt}</text>')
    # x numbers on top
    for x in range(1, 17):
        o.append(f'<text x="{x0 + (x-1)*P + C/2}" y="{y0 - 6}" fill="#777" font-size="10" text-anchor="middle">{x}</text>')
    lx = x0 + 16 * P + 10
    for y, txt in row_labels.items():
        o.append(f'<text x="{lx}" y="{y0 + (y-1)*P + C/2 + 5}" fill="#e0e0e0" font-size="13">{txt}</text>')
    for x, txt in bottom.items():
        o.append(f'<text x="{x0 + (x-1)*P + C/2}" y="{y0 + 8*P + 10}" fill="#e0e0e0" font-size="10" text-anchor="middle">{txt}</text>')
    o.append('</svg>')
    return '\n'.join(o)

# row 8, as redraw() draws it with the defaults (oct 2, vel 100, chords off)
VELS = [40, 70, 100, 127]
def row8(page):
    c = {}
    for x in range(1, 17): c[(x, 8)] = (0, '')
    c[(1, 8)] = (4, '−'); c[(2, 8)] = (4, '+'); c[(4, 8)] = (3, 'hold')
    for i, v in enumerate(VELS, 1): c[(5 + i, 8)] = (4 + 3 * i if 100 >= v else 2, str(v))
    c[(11, 8)] = (3, 'chd'); c[(13, 8)] = (4, '▼'); c[(14, 8)] = (4, '▲')
    c[(16, 8)] = (15 if page == 'set' else 5, 'set')
    return c
BOTTOM = {1: 'octave', 2: 'octave', 4: 'latch', 7: 'velocity', 8: '', 11: 'chords', 13: 'bend', 14: 'bend', 16: 'page'}
BOTTOM = {1: 'oct', 2: 'oct', 4: 'latch', 7.5: 'velocity', 11: 'chords', 13: 'bend', 14: 'bend', 16: 'page'}

# play page: chromatic, C major, rows +5 semitones, bottom-left = C2 (36)
cells = row8('play')
for y in range(1, 8):
    for x in range(1, 17):
        n = 36 + (x - 1) + (7 - y) * 5
        pc = n % 12
        l = 10 if pc == 0 else (5 if pc in MAJOR else 1)
        name = NAMES[pc] + (str(n // 12 - 1) if pc == 0 else '')
        cells[(x, y)] = (l, name)
labels = {1: 'highest row', 4: 'notes: +1 semitone per key (rightwards)', 5: '+5 semitones per row (upwards)', 7: 'lowest row: starts on the root', 8: 'controls (both pages)'}
open(os.path.join(OUT, 'isokey-play.svg'), 'w', encoding='utf-8').write(
    svg(cells, labels, BOTTOM, 'isokey · play page (chromatic, C major)'))

# settings page with the defaults
cells = row8('set')
for y in range(1, 8):
    for x in range(1, 17): cells[(x, y)] = (0, '')
for x in range(1, 13):
    pc = x - 1
    cells[(x, 1)] = (15 if pc == 0 else (2 if NAMES[pc].endswith('#') else 5), NAMES[pc])
cells[(15, 1)] = (12, 'chr'); cells[(16, 1)] = (3, 'key')
for x in range(1, 17): cells[(x, 2)] = (15 if x == 1 else 4, str(x))
for x in range(1, 13): cells[(x, 3)] = (15 if x == 5 else (6 if x == 7 else 3), str(x))
for x in range(1, 9): cells[(x, 4)] = (15 if x == 3 else 3, str(x))
for x in range(1, 17): cells[(x, 5)] = (15 if x == 1 else 3, str(x))
for x in range(1, 17): cells[(x, 6)] = (8 if x * 8 - 1 <= 100 else 2, str(x * 8 - 1))
cells[(16, 7)] = (6, '!')
labels = {1: 'root · chromatic / in key', 2: 'scale', 3: 'row interval, semitones (chromatic)',
          4: 'row interval, degrees (in key)', 5: 'MIDI channel', 7.5: 'velocity', 7: 'panic (key 16)', 8: 'controls (both pages)'}
open(os.path.join(OUT, 'isokey-settings.svg'), 'w', encoding='utf-8').write(
    svg(cells, labels, BOTTOM, 'isokey · settings page (defaults)'))
