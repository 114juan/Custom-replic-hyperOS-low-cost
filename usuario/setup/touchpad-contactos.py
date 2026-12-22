# Lee SOLO el touchpad (nunca el teclado) y resume los contactos que informa. No guarda nada.
import fcntl, glob, os, select, struct, sys, time
from collections import defaultdict
dev = next((os.path.join('/dev/input', os.path.basename(os.path.dirname(os.path.dirname(n))))
            for n in glob.glob('/sys/class/input/event*/device/name')
            if 'touchpad' in open(n).read().lower()), None)
if not dev: sys.exit('no encuentro el touchpad')
fd = os.open(dev, os.O_RDONLY | os.O_NONBLOCK)
ior = lambda nr, size: (2 << 30) | (size << 16) | (0x45 << 8) | nr
def absinfo(code): return struct.unpack('6i', fcntl.ioctl(fd, ior(0x40 + code, 24), bytes(24)))
SLOT, X, Y, TID, PR = 0x2f, 0x35, 0x36, 0x39, 0x3a
xi, yi, si = absinfo(X), absinfo(Y), absinfo(SLOT)
n = si[2] + 1
def slots(code):
    b = struct.pack('I', code) + bytes(4 * n)
    return list(struct.unpack('I%di' % n, fcntl.ioctl(fd, ior(0x0a, len(b)), b))[1:])
tid, x, y = slots(TID), slots(X), slots(Y)
print(f'{dev}: ancho {xi[1]}-{xi[2]}, alto {yi[1]}-{yi[2]}, huecos {n}')
print('dedos al empezar:', sum(t >= 0 for t in tid))
cur, pos, new, frames, fingers, pres = si[0], defaultdict(list), 0, 0, defaultdict(int), defaultdict(list)
fin = time.time() + 10
while time.time() < fin:
    if not select.select([fd], [], [], 0.5)[0]: continue
    data = os.read(fd, 24 * 64)
    for o in range(0, len(data), 24):
        _, _, t, c, v = struct.unpack_from('qqHHi', data, o)
        if t == 3:
            if c == SLOT: cur = v
            elif c == TID:
                new += v >= 0; tid[cur] = v
            elif c == X: x[cur] = v
            elif c == Y: y[cur] = v
            elif c == PR: pres[cur].append(v)
        elif t == 0 and c == 0:
            frames += 1; fingers[sum(k >= 0 for k in tid)] += 1
            for s in range(n):
                if tid[s] >= 0: pos[s].append((x[s], y[s]))
print('informes en 10 s:', frames, '| contactos nuevos:', new, '| dedos a la vez:', dict(fingers))
pct = lambda v, i: round(100 * (v - i[1]) / (i[2] - i[1]))
for s, p in sorted(pos.items()):
    xs, ys = [a for a, _ in p], [b for _, b in p]
    print(f'contacto {s}: {len(p)} informes, X {pct(min(xs),xi)}-{pct(max(xs),xi)} %, Y {pct(min(ys),yi)}-{pct(max(ys),yi)} % (0,0 = arriba izq.)',
          f'presión {min(pres[s])}-{max(pres[s])}' if pres[s] else '')
