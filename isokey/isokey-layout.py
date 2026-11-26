# draws the layout pictures in Readme.md: isokey-play.svg, isokey-settings.svg
# and isokey-name.svg, with the LED levels isokey.lua's redraw() uses
# usage: python isokey-layout.py <output folder>
import os
import sys

OUT = sys.argv[1]
C, G = 38, 6  # cell, gap
P = C + G
NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
MAJOR = [0, 2, 4, 5, 7, 9, 11]
FONT = {  # the same 3x5 font as isokey.lua (only the letters drawn here)
    'M': ['101', '111', '111', '101', '101'], 'A': ['010', '101', '111', '101', '101'],
    'J': ['001', '001', '001', '101', '010'], 'D': ['110', '101', '101', '101', '110'],
    'O': ['010', '101', '101', '101', '010'], 'R': ['110', '101', '110', '101', '101'],
}


def color(l):
    off, on = (38, 38, 38), (255, 226, 160)
    t = l / 15
    return '#%02x%02x%02x' % tuple(round(a + (b - a) * t) for a, b in zip(off, on))


def ink(l):
    return '#1a1a1a' if l >= 8 else '#c8c8c8'


def svg(cells, row_labels, top, title, right_w=330):
    x0, y0 = 20, 66
    W = x0 + 16 * P + right_w
    H = y0 + 8 * P + 20
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica, Arial, sans-serif">',
         f'<rect width="{W}" height="{H}" rx="14" fill="#141414"/>',
         f'<text x="{x0}" y="28" fill="#f0f0f0" font-size="18" font-weight="bold">{title}</text>']
    for (x, y), (l, txt) in cells.items():
        px, py = x0 + (x - 1) * P, y0 + (y - 1) * P
        o.append(f'<rect x="{px}" y="{py}" width="{C}" height="{C}" rx="5" fill="{color(l)}"/>')
        if txt:
            fs = 11 if len(txt) <= 3 else 9
            o.append(f'<text x="{px + C / 2}" y="{py + C / 2 + 4}" fill="{ink(l)}" font-size="{fs}" text-anchor="middle">{txt}</text>')
    for x, txt in top.items():  # names of the control keys above row 1
        o.append(f'<text x="{x0 + (x - 1) * P + C / 2}" y="{y0 - 8}" fill="#e0e0e0" font-size="10" text-anchor="middle">{txt}</text>')
    lx = x0 + 16 * P + 10
    for y, txt in row_labels.items():
        o.append(f'<text x="{lx}" y="{y0 + (y - 1) * P + C / 2 + 5}" fill="#e0e0e0" font-size="13">{txt}</text>')
    o.append('</svg>')
    return '\n'.join(o)


def write(name, text):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


# row 1, as redraw() draws it with the defaults (oct 2, vel 100, chords off)
VELS = [40, 70, 100, 127]


def row1(page):
    c = {(x, 1): (0, '') for x in range(1, 17)}
    c[(1, 1)] = (4, '−')
    c[(2, 1)] = (4, '+')
    c[(4, 1)] = (3, 'sus')
    for i, v in enumerate(VELS, 1):
        c[(5 + i, 1)] = (4 + 3 * i if 100 >= v else 2, str(v))
    c[(11, 1)] = (3, 'chd')
    c[(13, 1)] = (4, '▼')
    c[(14, 1)] = (4, '▲')
    c[(16, 1)] = (15 if page == 'set' else 5, 'set')
    return c


TOP = {1.5: 'octave', 4: 'sustain', 7.5: 'velocity / humanize', 11: 'chords', 13.5: 'bend', 16: 'page'}


def settings_rows(cells):
    for x in range(1, 13):
        pc = x - 1
        cells[(x, 2)] = (15 if pc == 0 else (2 if NAMES[pc].endswith('#') else 5), NAMES[pc])
    cells[(15, 2)] = (12, 'chr')
    cells[(16, 2)] = (3, 'key')
    for x in range(1, 17):
        cells[(x, 3)] = (15 if x == 1 else 4, str(x))


# play page: chromatic, C major, rows +5 semitones, bottom-left = C2 (36)
cells = row1('play')
for y in range(2, 9):
    for x in range(1, 17):
        n = 36 + (x - 1) + (8 - y) * 5
        pc = n % 12
        l = 10 if pc == 0 else (5 if pc in MAJOR else 1)
        cells[(x, y)] = (l, NAMES[pc] + (str(n // 12 - 1) if pc == 0 else ''))
labels = {1: 'controls (both pages)', 2: 'highest row', 5: 'notes: +1 semitone per key (rightwards)',
          6: '+5 semitones per row (upwards)', 8: 'lowest row: starts on the root'}
write('isokey-play.svg', svg(cells, labels, TOP, 'isokey · play page (chromatic, C major)'))

# settings page with the defaults
cells = row1('set')
for y in range(2, 9):
    for x in range(1, 17):
        cells[(x, y)] = (0, '')
settings_rows(cells)
for x in range(1, 13):
    cells[(x, 4)] = (15 if x == 5 else (6 if x == 7 else 3), str(x))
for x in range(1, 9):
    cells[(x, 5)] = (15 if x == 3 else 3, str(x))
for x in range(1, 17):
    cells[(x, 6)] = (15 if x == 1 else 3, str(x))
for x in range(1, 17):
    cells[(x, 7)] = (8 if x * 8 - 1 <= 100 else 2, str(x * 8 - 1))
cells[(16, 8)] = (6, '!')
labels = {1: 'controls (both pages)', 2: 'root · chromatic / in key', 3: 'scale',
          4: 'row interval, semitones (chromatic)', 5: 'row interval, degrees (in key)',
          6: 'MIDI channel', 7: 'velocity', 8: 'panic (key 16)'}
write('isokey-settings.svg', svg(cells, labels, TOP, 'isokey · settings page (defaults)'))

# settings page while choosing dorian: the name covers rows 4-8
cells = row1('set')
for y in range(2, 9):
    for x in range(1, 17):
        cells[(x, y)] = (0, '')
settings_rows(cells)
cells[(1, 3)] = (4, '1')
cells[(3, 3)] = (15, '3')
word = 'DOR'
x = (16 - (len(word) * 4 - 1)) // 2 + 1
for ch in word:
    for r, bits in enumerate(FONT[ch]):
        for p, b in enumerate(bits):
            if b == '1':
                cells[(x + p, 4 + r)] = (15, '')
    x += 4
labels = {2: 'root · chromatic / in key', 3: 'scale: key 3 pressed', 6: 'its name, until 1.5 s after release'}
write('isokey-name.svg', svg(cells, labels, TOP, 'isokey · choosing a scale shows its name'))
