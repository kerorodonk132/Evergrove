## Cuts the hero sheet into aligned frames for the game:
## assets/heroes/<job>/<anim>_<k>.png, every frame on the same canvas with
## the feet at the same point, plus a cleaned contact sheet to check.
from PIL import Image
import numpy as np, cv2, json, os, sys
SRC = '/mnt/user-data/uploads/78dd1cbc-image.png'
OUT = sys.argv[1]
JOB = {"swordsman": "swordsman", "archer": "archer", "rogue": "thief", "mage": "mage", "priest": "acolyte"}
CW, CH, AX, AY = 176, 150, 88, 142
info = json.load(open('frames.json'))
a_full = np.array(Image.open(SRC).convert('RGBA'))
bands = {"swordsman": (78, 222), "archer": (245, 400), "rogue": (421, 564), "mage": (603, 760), "priest": (785, 958)}
# The row labels ("Swordsman", ...) sit at the far left: wipe them.
lab_m = (a_full[:, :110, 3] > 30).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(lab_m, connectivity=8)
for i in range(1, n):
    x, y, w, h, area = st[i]
    if h < 40 and x + w < 108 and w > 40:
        a_full[y:y + h, x:x + w] = 0


def seam(alpha, x_guess, half=26):
    ## The cheapest top-to-bottom path near x_guess: it runs through the gap
    ## between two figures, bending around hair and capes.
    h, w = alpha.shape
    lo, hi = max(0, x_guess - half), min(w, x_guess + half)
    cost = alpha[:, lo:hi].astype(np.float64) + 1.0
    acc = cost.copy()
    back = np.zeros(acc.shape, np.int64)
    for y in range(1, h):
        prev = acc[y - 1]
        left = np.r_[np.inf, prev[:-1]]
        right = np.r_[prev[1:], np.inf]
        stack = np.vstack([left, prev, right])
        k = np.argmin(stack, axis=0)
        acc[y] += stack[k, np.arange(stack.shape[1])]
        back[y] = k - 1
    xs = np.zeros(h, np.int64)
    xs[-1] = int(np.argmin(acc[-1]))
    for y in range(h - 1, 0, -1):
        xs[y - 1] = xs[y] + back[y, xs[y]]
    return xs + lo


report = {}
for row, frames in info.items():
    job = JOB[row]
    os.makedirs(f'{OUT}/{job}', exist_ok=True)
    y0, y1 = bands[row]
    band_alpha = a_full[y0:y1, :, 3]
    bounds = sorted(set([f['x'][0] for f in frames] + [frames[-1]['x'][1]]))
    seams = {}
    for b in bounds:
        if b in (bounds[0], bounds[-1]):
            seams[b] = np.full(y1 - y0, b)
        else:
            seams[b] = seam(band_alpha, b)
    for d in frames:
        xa0, xb0 = d['x']
        sl, sr = seams[xa0], seams[xb0]
        xa, xb = int(sl.min()), int(sr.max())
        crop = a_full[y0:y1, xa:xb].copy()
        cols = np.arange(xa, xb)[None, :]
        inside = (cols >= sl[:, None]) & (cols < sr[:, None])
        crop[~inside] = 0
        al = crop[:, :, 3]
        m = (al > 30).astype(np.uint8)
        md = cv2.dilate(m, np.ones((3, 3), np.uint8))
        n, lab, st, _ = cv2.connectedComponentsWithStats(md, connectivity=8)
        if n <= 1:
            continue
        main = 1 + int(np.argmax(st[1:, 4]))
        mx0, mx1 = st[main, 0], st[main, 0] + st[main, 2]
        keep = np.zeros(n, bool)
        keep[main] = True
        w = xb - xa
        for i in range(1, n):
            if i == main:
                continue
            x0, x1, area = st[i, 0], st[i, 0] + st[i, 2], st[i, 4]
            at_edge = x0 <= 1 or x1 >= w - 1
            overlap = max(0, min(x1, mx1) - max(x0, mx0)) / max(1, x1 - x0)
            # Slivers of the neighbours sit on the crop's edge, outside the figure.
            if at_edge and overlap < 0.5 and area < 0.35 * st[main, 4]:
                continue
            if area < 12:
                continue
            keep[i] = True
        mask = keep[lab] & (m > 0)
        crop[~mask] = 0
        crop[:, :, 3] = np.where(mask, np.where(al > 200, 255, al), 0)
        ys, xs = np.nonzero(mask)
        bottom = ys.max()
        feet = mask[max(0, bottom - 20):bottom + 1]
        fx = np.nonzero(feet.any(axis=0))[0]
        cx = int(round((fx.min() + fx.max()) / 2.0)) if d['sec'] != 'fallen' else int(round((xs.min() + xs.max()) / 2.0))
        canvas = np.zeros((CH, CW, 4), np.uint8)
        ox, oy = AX - cx, AY - bottom
        # Paste with clipping.
        sx0, sy0 = max(0, -ox), max(0, -oy)
        dx0, dy0 = max(0, ox), max(0, oy)
        wv = min(crop.shape[1] - sx0, CW - dx0)
        hv = min(crop.shape[0] - sy0, CH - dy0)
        canvas[dy0:dy0 + hv, dx0:dx0 + wv] = crop[sy0:sy0 + hv, sx0:sx0 + wv]
        Image.fromarray(canvas).save(f'{OUT}/{job}/{d["sec"]}_{d["k"]}.png', optimize=False)
        report.setdefault(job, []).append(f'{d["sec"]}{d["k"]}:h{bottom - ys.min()}')
for j, r in report.items():
    print(j, ' '.join(r))
