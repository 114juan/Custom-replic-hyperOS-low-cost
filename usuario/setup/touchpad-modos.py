# Prueba varios modos del controlador del touchpad y cuenta lo que envía SIN tocarlo.
# Solo lee el touchpad (nunca el teclado). Todo es temporal: se deshace al reiniciar.
import fcntl, glob, os, select, struct, subprocess, sys, time
SEG = 9
MODOS = [('normal', []), ('raton-exps', ['proto=exps']), ('raton-basico', ['proto=bare'])]
run = lambda *a: subprocess.run(a, capture_output=True, text=True)

def buscar():
    for n in sorted(glob.glob('/sys/class/input/event*/device/name')):
        nombre, ruta = open(n).read().strip(), os.path.realpath(n)
        if '/serio1/' in ruta or 'elan' in nombre.lower():
            return '/dev/input/' + n.split('/')[4], nombre
    return None

def cargar(op):
    run('modprobe', '-r', 'psmouse'); run('modprobe', '-r', 'elan_i2c'); time.sleep(1)
    r = run('modprobe', 'psmouse', *op)
    if r.returncode: print('  modprobe:', r.stderr.strip())
    for _ in range(12):
        time.sleep(0.5)
        if buscar(): break
    time.sleep(1.5)
    return buscar()

def senales():
    for l in open('/proc/interrupts'):
        if l.split()[0] == '12:': return sum(int(x) for x in l.split()[1:] if x.isdigit())

def apoyados(fd):   # dedos que el controlador cree que siguen puestos, aunque esten quietos
    try:
        b = fcntl.ioctl(fd, (2 << 30) | (24 << 16) | (0x45 << 8) | 0x0a, struct.pack('I', 0x39) + bytes(20))
        return sum(v >= 0 for v in struct.unpack('I5i', b)[1:])
    except OSError: return '-'

def medir(dev):
    fd = os.open(dev, os.O_RDONLY | os.O_NONBLOCK)
    try: fcntl.ioctl(fd, 0x40044590, 1)      # EVIOCGRAB: los toques falsos no llegan al escritorio
    except OSError: pass
    inf = toques = mov = clics = 0; s0 = senales(); fin = time.time() + SEG
    while time.time() < fin:
        if not select.select([fd], [], [], 0.3)[0]: continue
        d = os.read(fd, 24 * 64)
        for o in range(0, len(d), 24):
            _, _, t, c, v = struct.unpack_from('qqHHi', d, o)
            if t == 0 and c == 0: inf += 1
            elif t == 3 and c == 0x39 and v >= 0: toques += 1
            elif t == 2 and c in (0, 1): mov += abs(v)
            elif t == 1 and 0x110 <= c <= 0x112 and v == 1: clics += 1
    ap = apoyados(fd); sps = round((senales() - s0) / SEG); os.close(fd)
    return sps, ap, inf, toques, mov, clics

if os.geteuid(): sys.exit('Ejecuta: sudo python3 -I ' + sys.argv[0])
limpio = None
try:
    for nombre, op in MODOS:
        d = cargar(op)
        if not d: print(f'{nombre}: el touchpad no aparece en este modo'); continue
        sps, ap, inf, toq, mov, cl = medir(d[0])
        print(f'{nombre}: {d[1]} | SEÑALES/s {sps} | dedos apoyados {ap} | informes {inf} | toques falsos {toq} | movimiento {mov} | clics {cl}', flush=True)
        if sps <= 5 and limpio is None: limpio = (nombre, op)
finally:
    d = cargar(limpio[1] if limpio else [])
    if not d: limpio = None; d = cargar([])
    print('queda cargado:', limpio[0] if limpio else 'normal', '|', d)
