# draws the pictures in Readme.md, with the LED levels tnr.lua draws
# usage: python tnr-layout.py <output folder>
import math
import os
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
C, G = 38, 6  # cell, gap
P = C + G
NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
PENTA = [0, 2, 4, 7, 9]
BG, FG, DIM = '#141414', '#f0f0f0', '#e0e0e0'


def note(d, base=48):  # scale degree d of C major pentatonic from C3
    n = base + 12 * (d // 5) + PENTA[d % 5]
    return n


def name(n):
    return NAMES[n % 12] + str(n // 12 - 1)


def color(l):
    off, on = (38, 38, 38), (255, 226, 160)
    t = l / 15
    return '#%02x%02x%02x' % tuple(round(a + (b - a) * t) for a, b in zip(off, on))


def ink(l):
    return '#1a1a1a' if l >= 8 else '#c8c8c8'


def esc(s):
    return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


def cell(o, px, py, l, txt='', size=C):
    o.append(f'<rect x="{px}" y="{py}" width="{size}" height="{size}" rx="5" fill="{color(l)}"/>')
    if txt:
        fs = 11 if len(txt) <= 3 else 9
        o.append(f'<text x="{px + size / 2}" y="{py + size / 2 + 4}" fill="{ink(l)}" font-size="{fs}" text-anchor="middle">{esc(txt)}</text>')


def head(W, H, title):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica, Arial, sans-serif">',
            f'<rect width="{W}" height="{H}" rx="14" fill="{BG}"/>',
            f'<text x="20" y="28" fill="{FG}" font-size="18" font-weight="bold">{esc(title)}</text>']


def grid_svg(cells, row_labels, top, title, right_w=300, bottom=None):
    x0, y0 = 20, 66
    W = x0 + 16 * P + right_w
    H = y0 + 8 * P + 20 + (26 if bottom else 0)
    o = head(W, H, title)
    for y in range(1, 9):
        for x in range(1, 17):
            l, txt = cells.get((x, y), (0, ''))
            cell(o, x0 + (x - 1) * P, y0 + (y - 1) * P, l, txt)
    for x, txt in top.items():  # names above row 1
        o.append(f'<text x="{x0 + (x - 1) * P + C / 2}" y="{y0 - 8}" fill="{DIM}" font-size="10" text-anchor="middle">{esc(txt)}</text>')
    lx = x0 + 16 * P + 10
    for y, txt in row_labels.items():
        o.append(f'<text x="{lx}" y="{y0 + (y - 1) * P + C / 2 + 5}" fill="{DIM}" font-size="13">{esc(txt)}</text>')
    if bottom:
        o.append(f'<text x="{x0}" y="{y0 + 8 * P + 18}" fill="{DIM}" font-size="13">{esc(bottom)}</text>')
    o.append('</svg>')
    return '\n'.join(o)


def write(fname, text):
    with open(os.path.join(OUT, fname), 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


TOP = {4.5: 'layers: tap to select, tap again to mute', 9: 'mode', 10: 'loop', 11: 'anim',
       12: 'half', 13: 'clear', 14: 'set', 15: 'stop', 16: 'play'}


def row1(mode=1, page='main', loop=False, half=0, playing=True, flash=(3,)):
    c = {}
    for i in range(1, 9):
        c[(i, 1)] = (15 if i == 1 else (9 if i in flash else 4), str(i))
    c[(9, 1)] = (1 + 3 * mode, 'mod')
    c[(10, 1)] = (0 if mode != 1 else (15 if loop else 3), 'loop' if mode == 1 else '')
    c[(11, 1)] = (7, 'anim')
    c[(12, 1)] = (11 if half else 4, 'half')
    c[(13, 1)] = (3, 'clr')
    c[(14, 1)] = (15 if page == 'set' else 5, 'set')
    c[(15, 1)] = (8 if playing else 3, '■')
    c[(16, 1)] = (15 if playing else 4, '▶')
    return c


def note_labels(half=0, extra=None):
    lab = {}
    for y in range(2, 9):
        r = (8 - y) + 7 * half
        lab[y] = name(note(r))
    if extra:
        for y, t in extra.items():
            lab[y] = lab.get(y, '') + '   ' + t
    return lab


# score mode: a pattern, the playhead on column 9 with a diamond ripple
PATTERN = {1: [0], 2: [2], 3: [4], 4: [5], 5: [4], 6: [2], 7: [3], 8: [1],
           9: [0, 4], 11: [2], 13: [5], 14: [6], 15: [4], 16: [2]}
ACCENTS = {(4, 5), (13, 5), (9, 0)}
cells = row1()
PH = 9
for x in range(1, 17):
    for y in range(2, 9):
        cells[(x, y)] = (2 if x == PH else 0, '')
ripple = [(-1, 0), (1, 0), (0, -1), (0, 1)]
for x, rows in PATTERN.items():
    for r in rows:
        y = 8 - r
        if x == PH:
            for dx, dy in ripple:
                xx, yy = x + dx, y + dy
                if 2 <= yy <= 8 and cells.get((xx, yy), (0, ''))[0] < 10:
                    cells[(xx, yy)] = (10, '')
for x, rows in PATTERN.items():
    for r in rows:
        cells[(x, 8 - r)] = (15 if x == PH else (11 if (x, r) in ACCENTS else 6), '')
labels = note_labels(extra={2: 'top of the low half', 8: 'lowest pitch row'})
labels[1] = 'controls (both pages)'
write('tnr-score.svg', grid_svg(cells, labels, TOP, 'TNR-iii · score mode (layer 1, playhead on step 9)',
                                bottom='dim: a note · brighter: accented · brightest: playing now · faint column: the playhead'))

# loop editor: holding key 10, loop on steps 5-12
cells = row1(loop=True)
LS, LE = 5, 12
for x in range(1, 17):
    inr = LS <= x <= LE
    for y in range(2, 9):
        cells[(x, y)] = (2 if inr else 0, '')
for x, rows in PATTERN.items():
    for r in rows:
        cells[(x, 8 - r)] = (10 if LS <= x <= LE else 3, '')
cells[(LS, 2)] = (15, 'start')
cells[(LE, 8)] = (15, 'end')
labels = {1: 'hold key 10 (loop)', 2: 'rows 2–5: tap a column', 3: 'to set the loop start',
          6: 'rows 6–8: tap a column', 7: 'to set the loop end'}
write('tnr-loop.svg', grid_svg(cells, labels, TOP, 'TNR-iii · loop editor (score mode, steps 5–12)'))

# random mode: same pattern, one pad picked
cells = row1(mode=2)
for x in range(1, 17):
    for y in range(2, 9):
        cells[(x, y)] = (0, '')
for x, rows in PATTERN.items():
    for r in rows:
        cells[(x, 8 - r)] = (11 if (x, r) in ACCENTS else 6, '')
cells[(14, 2)] = (15, '')
for dx, dy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
    if 2 <= 2 + dy <= 8:
        cells[(14 + dx, 2 + dy)] = (max(cells[(14 + dx, 2 + dy)][0], 10), '')
labels = note_labels(extra={2: '← the pad just picked', 5: 'each step plays one lit pad', 6: 'picked at random'})
labels[1] = 'key 9 lit brighter: random'
write('tnr-random.svg', grid_svg(cells, labels, TOP, 'TNR-iii · random mode (cross ripple)'))

# bounce: entries and balls; the floor row names the column pitches
cells = row1(mode=3)
for x in range(1, 17):
    for y in range(2, 9):
        cells[(x, y)] = (0, '')
    cells[(x, 8)] = (1, name(note(x - 1)))
BALLS = {1: (6, 3, '↓'), 3: (4, 0, ''), 5: (2, 1, '↑'), 8: (1, 1, ''), 10: (3, 2, '↑'),
         12: (5, 5, ''), 15: (2, 0, '')}
for x, (h, b, arrow) in BALLS.items():
    if b != h:
        cells[(x, 8 - h)] = (8, '')
    by = 8 - b
    cells[(x, by)] = (15, arrow if by != 8 else name(note(x - 1)))
labels = {1: 'key 9 lit brighter still: bounce', 2: 'a ball starts at the row you tap',
          3: '(dim: its starting row, bright: the ball)', 5: 'higher start = longer gap:',
          6: 'a ball on row 8−h plays every 2h steps', 8: 'floor: lands → plays; tap to stop'}
write('tnr-bounce.svg', grid_svg(cells, labels, TOP, 'TNR-iii · bounce mode (columns are pitches)'))

# play mode: keyboard, C major pentatonic, two scale steps (about a fourth) per row
cells = row1(mode=4)
HELD = {(1, 8), (3, 8), (2, 7)}
for x in range(1, 17):
    for y in range(2, 9):
        d = (x - 1) + (8 - y) * 2
        n = note(d)
        lit = (x, y) in HELD
        cells[(x, y)] = (15 if lit else (5 if d % 5 == 0 else 1), name(n))
labels = {1: 'key 9 brightest: play', 2: 'a keyboard in the layer’s scale', 4: 'one scale step per key →',
          5: 'about a fourth per row ↑', 6: 'brighter keys: the root', 8: 'bottom left: the layer’s root'}
write('tnr-play.svg', grid_svg(cells, labels, TOP, 'TNR-iii · play mode (C major pentatonic, three keys held)'))

# settings page, defaults for layer 1
cells = row1(page='set', playing=False, flash=())
for x in range(1, 17):
    cells[(x, 2)] = (15 if x == 1 else 3, str(x))
for x in range(1, 13):
    cells[(x, 3)] = (15 if x == 1 else (2 if '#' in NAMES[x - 1] else 5), NAMES[x - 1])
cells[(15, 3)] = (3, 'oct−')
cells[(16, 3)] = (3, 'oct+')
SC = ['MAJ', 'MIN', 'DOR', 'PHR', 'LYD', 'MIX', 'LOC', 'HMIN', 'MMIN', 'MAJP', 'MINP', 'BLU', 'WHL', 'PDOM', 'HUNG', 'DIM']
for x in range(1, 17):
    cells[(x, 4)] = (15 if x == 10 else 4, SC[x - 1])
for i, v in enumerate([20, 40, 60, 80, 100, 110, 120, 127], 1):
    cells[(i, 5)] = ((12 if i == 5 else 6) if i <= 5 else 2, str(v))
cells[(10, 5)] = (3, 'hum')
for i, g in enumerate(['25', '50', '75', '100'], 1):
    cells[(12 + i, 5)] = ((12 if i == 2 else 6) if i <= 2 else 2, g + '%')
for i, d in enumerate(['1/16', '1/8', '1/8.', '1/4', '1/4.', '1/2', '1/2.', '1'], 1):
    cells[(i, 6)] = (15 if i == 1 else 3, d)
for x in range(1, 17):
    bpm = 60 + (x - 1) * 10
    cells[(x, 7)] = (15 if x == 7 else (5 if x < 7 else 2), str(bpm))
cells[(1, 8)] = (4, '−1')
cells[(2, 8)] = (4, '+1')
for i, s in enumerate(['50', '58', '67', '75'], 1):
    cells[(3 + i, 8)] = (12 if i == 1 else 3, s + '%')
cells[(9, 8)] = (12, 'clk')
for i in range(1, 5):
    cells[(10 + i, 8)] = (15 if i == 1 else 2, 'S' + str(i))
cells[(16, 8)] = (6, '!')
labels = {1: 'controls: keys 1–8 pick the layer', 2: 'MIDI channel', 3: 'root · octave down / up', 4: 'scale',
          5: 'velocity · humanize · gate length', 6: 'step length', 7: 'tempo (BPM, all layers)',
          8: 'BPM −/+ · swing · clock out · songs · panic'}
write('tnr-settings.svg', grid_svg(cells, labels, TOP, 'TNR-iii · settings page (layer 1, defaults)', right_w=320))

# the 14 pitch rows and the two halves
def halves():
    W, H = 720, 760
    o = head(W, H, 'TNR-iii · 14 pitch rows, 7 on screen')
    x0, y0, s = 60, 70, 40
    for r in range(14):
        y = y0 + (13 - r) * (s + 6)
        hi = r >= 7
        cell(o, x0, y, 6 if hi else 9, name(note(r)), s)
        o.append(f'<text x="{x0 + s + 14}" y="{y + s / 2 + 5}" fill="{DIM}" font-size="12">pitch row {r}</text>')
    top_hi, bot_hi = y0, y0 + 7 * (s + 6) - 6
    top_lo, bot_lo = y0 + 7 * (s + 6), y0 + 14 * (s + 6) - 6
    for (a, b, label, sub) in [(top_hi, bot_hi, 'high half', 'key 12 bright: rows 2–8 show these'),
                               (top_lo, bot_lo, 'low half', 'key 12 dim (start): rows 2–8 show these')]:
        bx = x0 + 190
        o.append(f'<path d="M{bx} {a} h12 v{b - a} h-12" fill="none" stroke="#ffe2a0" stroke-width="2"/>')
        o.append(f'<text x="{bx + 26}" y="{(a + b) / 2 - 4}" fill="{FG}" font-size="16" font-weight="bold">{label}</text>')
        o.append(f'<text x="{bx + 26}" y="{(a + b) / 2 + 16}" fill="{DIM}" font-size="13">{esc(sub)}</text>')
    o.append(f'<text x="{x0}" y="{H - 22}" fill="{DIM}" font-size="13">'
             'Both halves always play. Key 12 blinks when notes play in the half you can’t see.</text>')
    o.append('</svg>')
    return '\n'.join(o)


write('tnr-halves.svg', halves())

# the five trigger ripples
RIP = {
    'diamond': ([(-1, 0), (1, 0), (0, -1), (0, 1)],
                [(-2, 0), (2, 0), (0, -2), (0, 2), (-1, -1), (-1, 1), (1, -1), (1, 1)]),
    'square': ([(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx, dy) != (0, 0)],
               [(dx, dy) for dx in range(-2, 3) for dy in range(-2, 3) if max(abs(dx), abs(dy)) == 2]),
    'lines': ([(-1, 0), (1, 0), (0, -1), (0, 1)], [(-2, 0), (2, 0), (0, -2), (0, 2)]),
    'cross': ([(-1, -1), (1, -1), (-1, 1), (1, 1)], [(-2, -2), (2, -2), (-2, 2), (2, 2)]),
    'circle': ([(-1, 0), (1, 0), (0, -1), (0, 1)],
               [(2, 0), (-2, 0), (0, 2), (0, -2), (2, 1), (2, -1), (-2, 1), (-2, -1), (1, 2), (-1, -2), (1, -2), (-1, 2)]),
}


def ripples():
    s, g = 22, 4
    box = 5 * (s + g)
    pad = 30
    W = 20 + 5 * (2 * box + pad) + 10
    H = 76 + box + 100
    o = head(W, H, 'TNR-iii · trigger ripples (key 11): first 60 ms, then to 150 ms')
    for i, (nm, (near, far)) in enumerate(RIP.items()):
        for phase in range(2):
            ox = 20 + i * (2 * box + pad) + phase * box
            oy = 76
            for dy in range(-2, 3):
                for dx in range(-2, 3):
                    if (dx, dy) == (0, 0):
                        l = 15
                    elif phase == 0:
                        l = 10 if (dx, dy) in near else 0
                    else:
                        l = 7 if (dx, dy) in far else (3 if (dx, dy) in near else 0)
                    cell(o, ox + (dx + 2) * (s + g), oy + (dy + 2) * (s + g), l, '', s)
        cx = 20 + i * (2 * box + pad) + box
        o.append(f'<text x="{cx}" y="{76 + box + 22}" fill="{FG}" font-size="14" text-anchor="middle">{nm}</text>')
    o.append(f'<text x="20" y="{76 + box + 60}" fill="{DIM}" font-size="13">'
             'Each pair: the ring just after a note plays (left), and the wider ring after it (right).</text>')
    o.append(f'<text x="20" y="{76 + box + 80}" fill="{DIM}" font-size="13">'
             'Ripples show on the selected layer, in score, random and play modes. "none" turns them off.</text>')
    o.append('</svg>')
    return '\n'.join(o)


write('tnr-ripples.svg', ripples())


# how it connects
def setup():
    W, H = 900, 420
    o = head(W, H, 'TNR-iii · hooking it up')
    o.append('<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
             '<path d="M0 0 L10 5 L0 10 z" fill="#ffe2a0"/></marker></defs>')

    def box(x, y, w, h, title, sub, hl=False):
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{"#3a3326" if hl else "#262626"}" stroke="{"#ffe2a0" if hl else "#555"}"/>')
        o.append(f'<text x="{x + w / 2}" y="{y + 26}" fill="{FG}" font-size="15" font-weight="bold" text-anchor="middle">{esc(title)}</text>')
        for i, line in enumerate(sub):
            o.append(f'<text x="{x + w / 2}" y="{y + 48 + i * 17}" fill="{DIM}" font-size="12" text-anchor="middle">{esc(line)}</text>')

    def arrow(x1, y1, x2, y2, label, both=False):
        o.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#ffe2a0" stroke-width="2" marker-end="url(#a)"'
                 + (' marker-start="url(#a)"' if both else '') + '/>')
        mx, my = (x1 + x2) / 2, (y1 + y2) / 2
        ang = math.degrees(math.atan2(y2 - y1, x2 - x1))
        o.append(f'<text x="{mx}" y="{my - 8}" transform="rotate({ang:.1f} {mx} {my})" fill="{DIM}" font-size="12" text-anchor="middle">{esc(label)}</text>')

    box(40, 150, 220, 120, 'grid running TNR-iii', ['8 layers → MIDI channels 1–8', 'clock out, or follows', 'incoming MIDI clock'], True)
    box(560, 60, 300, 80, 'computer / DAW', ['class-compliant USB MIDI device'])
    box(560, 170, 300, 80, 'norns', ['a script that plays incoming MIDI', 'through a voice or engine'])
    box(560, 280, 300, 100, 'hardware synths', ['TRS MIDI jack (parterre on the Open Grid)', 'or USB → a USB MIDI host box → DIN'])
    arrow(260, 180, 556, 100, 'USB: notes + clock', both=True)
    arrow(260, 210, 556, 210, 'USB')
    arrow(260, 245, 556, 330, 'TRS or USB host')
    o.append(f'<text x="40" y="{H - 24}" fill="{DIM}" font-size="13">'
             'Set each synth to the channel of the layer that should play it (settings page, row 2).</text>')
    o.append('</svg>')
    return '\n'.join(o)


write('tnr-setup.svg', setup())
