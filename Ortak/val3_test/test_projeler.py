"""Robota gidecek iki VAL3 uygulamasını sanal robotta dener.

    python test_projeler.py

Denenenler: sözdizimi, 8 yuva ve kule hesabı, rastgele seçim, üç bitiş koşulu,
STOP, taşınan parçanın hiçbir yere çarpmaması, hatalı öğretmede hareket
edilmemesi, bilgisayarla TCP haberleşmesi, A ve B harflerinin ölçüsü.
"""
import math, os, random, socket, threading, time
from val3sim import App, Machine, Val3Error

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P2 = App(os.path.join(ROOT, "Proje 2", "robot", "MECE401_P2"))
P3 = App(os.path.join(ROOT, "Proje 3", "robot", "MECE401_P3"))
F1, F2, F3, F5, F8, ESC = 271, 272, 273, 275, 278, 255
H, R, GRASP = 40.0, 15.0, 25.0          # parça boyu, yarıçapı, tutma yüksekliği


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0)); return s.getsockname()[1]


# ------------------------------------------------------------------ Proje 2
class Cell2:
    """Masa, palet, kuleler ve parçalar. angle: paletin masadaki dönüklüğü."""
    def __init__(self, angle=0.0, mirror=False):
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        ux, uy = (c, s), ((s, -c) if mirror else (-s, c))
        at = lambda i, j: (600 + 60 * i * ux[0] + 70 * j * uy[0], 100 + 60 * i * ux[1] + 70 * j * uy[1], 0.0)
        self.slot = {i: at(i - 1, 0) for i in range(1, 5)}
        self.slot.update({9 - i: at(i - 1, 1) for i in range(1, 5)})
        self.tower = {1: (550.0, -250.0, 0.0), 2: (550.0, -340.0, 0.0)}
        self.held, self.drops = None, 0

    def fill(self, A, B):
        self.parts = [list(self.slot[i + 1]) for i in range(8) if A[i]]
        self.parts += [[*self.tower[t + 1][:2], H * k] for t in (0, 1) for k in range(B[t])]

    def teach(self, m):
        g = lambda p: (p[0], p[1], p[2] + GRASP)
        m.teach("jStart", (500, 0, 450))
        for n, p in (("pSlot1", self.slot[1]), ("pSlot4", self.slot[4]), ("pSlot8", self.slot[8]),
                     ("pTower1", self.tower[1]), ("pTower2", self.tower[2])):
            m.teach(n, g(p))
        m.g["nPartH"][0] = H

    def on_grip(self, m, opened):
        x, y, z = m.tcp[:3]
        if opened:
            if self.held is not None:
                p = self.held; self.held = None; self.drops += 1
                below = [q[2] + H for q in self.parts if q is not p and math.dist(q[:2], p[:2]) < 1]
                floor = max(below, default=0.0)
                assert -0.01 <= p[2] - floor <= 1.5, "part released %.1f mm above its support" % (p[2] - floor)
                p[2] = floor
        else:
            near = [p for p in self.parts if math.dist((x, y, z - GRASP), p) < 0.5]
            assert len(near) == 1, "gripper closed on nothing at %s" % ([round(v) for v in m.tcp[:3]],)
            self.held = near[0]

    def on_move(self, m, tcp, kind):
        x, y, z = tcp[:3]
        if self.held is not None: self.held[:] = [x, y, z - GRASP]
        for p in self.parts:
            if p is self.held: continue
            d = math.dist(p[:2], (x, y))
            if self.held is not None and d < 2 * R - 0.01:
                assert self.held[2] > p[2] + H - 0.01, "carried part hits another part"
            if d > 0.5 and d < R + 12:      # boş/dolu tutucunun parmakları
                assert z - 12 > p[2] + H - 0.01, "gripper hits a part"
        assert z - GRASP > -0.01, "gripper hits the table"

    def state(self):
        A = [int(any(math.dist(p, self.slot[i]) < 0.6 for p in self.parts)) for i in range(1, 9)]
        B = [sum(math.dist(p[:2], self.tower[t][:2]) < 0.6 for p in self.parts) for t in (1, 2)]
        return A, B


def manual_keys(A, B): return [F2] + [F1 if a else F2 for a in A] + [F1 + b for b in B]


def run2(A, B, cell=None, keys=None, **kw):
    cell = cell or Cell2(); cell.fill(A, B)
    m = Machine(P2, keys if keys is not None else manual_keys(A, B) + [F1], on_move=cell.on_move, on_grip=cell.on_grip, **kw)
    cell.teach(m)
    return m, cell


def result(m): return [int(v) for v in m.g["nA"][1:]], [int(v) for v in m.g["nB"][1:]]


def test_p2_runs():
    ends, procs, moves, slots, towers = {}, [0, 0], 0, set(), set()
    for seed in range(120):
        rnd = random.Random(seed)
        while True:
            A = [rnd.randint(0, 1) for _ in range(8)]; B = [rnd.randint(0, 4), rnd.randint(0, 4)]
            if 5 <= sum(A) + sum(B) <= 9 and sum(A) < 6 and sum(B) < 7: break
        m, c = run2(A, B, Cell2(rnd.uniform(-40, 40)))
        orig = m.call

        def spy(name, args, fr, orig=orig, m=m):
            if name in ("pickNplace", "pickNback"):
                procs[name == "pickNback"] += 1
                slots.add(int(m.g["nSlot"][0])); towers.add(int(m.g["nTower"][0]))
            orig(name, args, fr)
        m.call = spy
        m.run()
        a, b = result(m)
        assert (a, b) == c.state(), "program and table disagree"
        assert sum(a) + sum(b) == sum(A) + sum(B)
        why = m.g["sReason"][0]
        ok = {"Sektor B = 7 parca": sum(b) == 7, "Kule 1 = 5 parca": b[0] == 5, "Kule 2 = 5 parca": b[1] == 5,
              "Sektor A = 6 parca": sum(a) == 6}[why]
        assert ok; ends[why] = ends.get(why, 0) + 1; moves += c.drops
    assert len(ends) == 4 and slots == set(range(1, 9)) and towers == {1, 2}
    assert 0.4 < procs[0] / sum(procs) < 0.6, procs
    print("ok  P2: 120 kosu, %d tasima, carpisma yok, islem 1/2 = %d/%d, bitis: %s" % (moves, *procs, ends))


def test_p2_random():
    m = Machine(P2); m.call("init", [], {})
    for n in range(1, 9):
        cnt = [0] * n
        for _ in range(4000):
            out = [0.0]
            m.run_block(P2.progs["randInt"].code, {"x_nMax": [float(n)], "x_nOut": out, "l_nU": [0.0]})
            cnt[int(out[0]) - 1] += 1
        assert max(cnt) - min(cnt) < 6 * math.sqrt(4000 / n) + 1, cnt
    print("ok  P2: rastgele sayi 1..n duzgun dagiliyor (n = 1..8)")


def test_p2_stop():
    for key in (F8, ESC):
        A, B = [1, 1, 0, 0, 0, 0, 0, 0], [1, 1]       # 4 parça: kendiliğinden bitemez
        m, c = run2(A, B, realtime=0.004)

        def press():
            while c.held is None or c.drops < 2: time.sleep(0.001)
            m.pressed.append(key)                       # parça havadayken basılır
        threading.Thread(target=press, daemon=True).start()
        m.run()
        assert m.g["sReason"][0] == "STOP tusuna basildi" and c.held is None
        assert result(m) == c.state() and m.moves[-1][0] == "jstart"
    print("ok  P2: F8 / Esc -> elindeki islemi bitirip durdu")


def test_p2_guards():
    def broken(change, text, cell=None):
        m, c = run2([1, 1, 1, 0, 0, 0, 0, 0], [2, 1], cell); change(m); m.run()
        assert not m.moves, "robot moved although teaching is wrong"
        assert text in m.text(), m.text()
    broken(lambda m: m.g["nPartH"].__setitem__(0, 0.0), "nPartH")
    broken(lambda m: m.teach("pSlot4", (600, 100, GRASP)), "pSlot1/pSlot4/pSlot8")
    broken(lambda m: m.teach("pSlot8", (690, 100, GRASP)), "ayni hizada")
    broken(lambda m: m.teach("pTower2", (550, -250, GRASP)), "pTower1/pTower2")
    broken(lambda m: m.teach("jStart", (500, 0, 200)), "jStart cok alcak")
    broken(lambda m: m.teach("pTower2", (1440, -100, GRASP)), "kule 2")
    broken(lambda m: m.teach("pSlot4", (1445, 100, GRASP)), "yuva")
    m, c = run2([1] * 3 + [0] * 5, [1, 1], keys=manual_keys([1] * 3 + [0] * 5, [1, 1]) + [F2]); m.run()
    assert not m.moves                                      # F1 dışında tuş: iptal
    for A, B in (([1] * 8, [0, 0]), ([0] * 8, [0, 0]), ([0] * 8, [5, 0])):
        m, c = run2(A, B); m.run(); assert c.drops == 0
    for cell in (Cell2(mirror=True), Cell2(170), Cell2(90)):    # ters/dönük palet
        m, c = run2([1, 0, 1, 0, 1, 0, 1, 0], [2, 1], cell); m.run(); assert result(m) == c.state()
    print("ok  P2: hatali ogretmede robot kipirdamadi; donuk palet dogru")


def exchange(port, data, n):
    for _ in range(100):
        try: s = socket.create_connection(("127.0.0.1", port), 3); break
        except OSError: time.sleep(0.05)
    with s:
        s.sendall(data); got = b""
        while len(got) < n:
            x = s.recv(n - len(got))
            if not x: break
            got += x
    return got


def test_p2_tcp():
    port, A, B, got = free_port(), [1, 0, 1, 1, 0, 0, 0, 1], [2, 1], []
    m, c = run2(A, B, keys=[F1, F1], port=port)

    def pc():
        for bad in (b"P1011000129\r"[:12], b"X10110001" + b"21\r", b"P1\r"):
            got.append(exchange(port, bad, 12)[:1]); time.sleep(0.1)
        got.append(exchange(port, b"P1011000121\r", 12))
    t = threading.Thread(target=pc, daemon=True); t.start(); m.run(); t.join(5)
    assert got == [b"E", b"E", b"E", b"P1011000121\r"], got
    assert result(m) == c.state() and c.drops > 0
    print("ok  P2: kamera mesaji alindi, 3 hatali mesaj reddedildi")


# ------------------------------------------------------------------ Proje 3
def paper(m, ang=0.0, o=(700.0, -50.0, 12.0), flip=False):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    X, Y = (o[0] + 100 * c, o[1] + 100 * s, o[2]), (o[0] - 120 * s, o[1] + 120 * c, o[2])
    m.teach("jStart", (600, 0, 300)); m.teach("pOrigin", o)
    m.teach("pPaperX", Y if flip else X); m.teach("pPaperY", X if flip else Y)
    return lambda p: ((p[0] - o[0]) * c + (p[1] - o[1]) * s, -(p[0] - o[0]) * s + (p[1] - o[1]) * c, p[2] - o[2])


def draw(keys, ang=0.0, port=None, **kw):
    ink = []
    m = Machine(P3, keys, port=port, on_move=lambda m, t, k: ink.append(tuple(t[:3])))
    loc = paper(m, ang, **kw); m.run()
    return m, [loc(p) for p in ink]


def test_p3_letters():
    for ang in (0, 30, -75):
        for key, w in ((F2, 60), (F3, 35)):
            m, pts = draw([key, F1, F8], ang)                     # açılışta: havada deneme
            assert min(p[2] for p in pts) > 19.99, "pen touched the paper in the rehearsal"
            m, pts = draw([F5, key, F1, F8], ang)
            down = [p for p in pts if abs(p[2]) < 0.01]
            assert min(p[2] for p in pts) > -0.01
            box = [f(p[i] for p in down) for i in (0, 1) for f in (min, max)]
            assert all(abs(a - b) < 0.1 for a, b in zip(box, (0, w, 0, 80))), box
            assert m.moves[-1][0] == "jstart"
            if key == F3:   # yaylar: merkez (15,60) ve (15,20), yarıçap 20
                for cy in (60, 20):
                    arc = [p for p in down if p[0] > 15.5 and abs(p[1] - cy) < 19.9]
                    assert len(arc) > 30 and all(abs(math.hypot(p[0] - 15, p[1] - cy) - 20) < 0.05 for p in arc)
    print("ok  P3: A 60x80 mm, B 35x80 mm, yaylar R20; havada denemede kalem degmedi")


def test_p3_guards():
    for change, text in ((dict(flip=True), "kagit yonu ters"),):
        m, pts = draw([F8], **change); assert not m.moves and text in m.text(), m.text()
    m, _ = draw([F2, F3, F8]); assert not m.moves                 # onay verilmedi
    m = Machine(P3, [F8]); paper(m); m.teach("jStart", (600, 0, 30)); m.run()
    assert not m.moves and "jStart cok alcak" in m.text()
    m = Machine(P3, [F8]); m.teach("jStart", (600, 0, 300)); m.run(); assert "ogretin" in m.text()
    m, _ = draw([F8], o=(1400.0, 100.0, 0.0)); assert not m.moves and "erisim disinda" in m.text()
    print("ok  P3: ters kagit, dusuk jStart, ogretilmemis nokta, erisim disi -> hareket yok")


def test_p3_tcp():
    port, got = free_port(), []
    th = threading.Thread(target=lambda: [got.append(exchange(port, d, 2)) or time.sleep(0.1)
                                          for d in (b"C\r", b"AB\r", b"B\r", b"A\r")], daemon=True)
    th.start()
    m, pts = draw([F1, F1, F1, F1, F8], port=port); th.join(5)
    assert got == [b"?\r", b"?\r", b"B\r", b"A\r"], got
    assert "A bitti." in m.g["sMsg"][0]
    print("ok  P3: A ve B harfi TCP ile alindi, gecersizler reddedildi")


if __name__ == "__main__":
    print("ok  sozdizimi: %s (%d program), %s (%d program)" % (P2.name, len(P2.progs), P3.name, len(P3.progs)))
    for f in (test_p2_random, test_p2_runs, test_p2_stop, test_p2_guards, test_p2_tcp, test_p3_letters, test_p3_guards, test_p3_tcp):
        f()
    print("TUM TESTLER GECTI")
