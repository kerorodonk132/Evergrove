from PIL import Image
import numpy as np, json, os
im = Image.open('/mnt/user-data/uploads/78dd1cbc-image.png').convert('RGBA')
a = np.array(im)
alpha = a[:, :, 3]
bands = {"swordsman": (78, 222), "archer": (245, 400), "rogue": (421, 564), "mage": (603, 760), "priest": (785, 958)}
sections = [("idle", 70, 318, 3), ("walk", 318, 652, 5), ("attack", 652, 948, 4), ("dodge", 948, 1176, 3), ("fallen", 1176, 1286, 1), ("back", 1286, 1530, 4)]
os.makedirs('frames', exist_ok=True)
info = {}
for name, (y0, y1) in bands.items():
    col = (alpha[y0:y1] > 40).sum(axis=0).astype(float)
    cuts = []
    for sec, x0, x1, n in sections:
        edges = [x0] + [x0 + (x1 - x0) * k / n for k in range(1, n)] + [x1]
        refined = []
        for k, e in enumerate(edges):
            if k == 0 or k == len(edges) - 1:
                refined.append(int(e))
            else:
                lo, hi = int(e - 22), int(e + 22)
                refined.append(lo + int(np.argmin(col[lo:hi])))
        for k in range(n):
            cuts.append((sec, k, refined[k], refined[k + 1]))
    info[name] = []
    for sec, k, xa, xb in cuts:
        crop = a[y0:y1, xa:xb].copy()
        al = crop[:, :, 3]
        ys, xs = np.nonzero(al > 40)
        if len(xs) == 0:
            continue
        # Solid pixels fully opaque; faint edge stays soft.
        crop[:, :, 3] = np.where(al > 200, 255, al)
        Image.fromarray(crop).save(f'frames/{name}_{sec}_{k}.png')
        info[name].append({"sec": sec, "k": k, "x": [xa, xb], "bbox": [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], "w": xb - xa, "h": y1 - y0, "overlap_left": int(col[xa]), "overlap_right": int(col[xb - 1])})
    print(name, ' '.join(f"{d['sec'][0]}{d['k']}:{d['x'][0]}-{d['x'][1]}({d['overlap_left']},{d['overlap_right']})" for d in info[name]))
json.dump(info, open('frames.json', 'w'))
