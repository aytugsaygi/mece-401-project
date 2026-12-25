"""Evde prova: robota gidecek VAL3 programını sanal robotta çalıştırır.

    python sanal_robot.py 2        Proje 2
    python sanal_robot.py 3        Proje 3 (Aytug_P3)
    python sanal_robot.py 3y       Proje 3, yedek program (MECE401_P3)

Siyah pencere kumandanın ekranıdır. Program tuş beklediğinde F1, F2, ..., F8
ya da ESC yazıp Enter'a basın. Hareket sırasında F8 yerine klavyeden 'd'
tuşuna basın (dur). Bilgisayar programlarını denemek için ayarlar.m içinde
robotIP = "127.0.0.1" yapın.
"""
import sys, time
from test_projeler import P2, P3, PA, Cell2, paper, teach_letters
from val3sim import Machine, Val3Error

try:
    import msvcrt
except ImportError:
    msvcrt = None
CODES = {"F%d" % i: 270 + i for i in range(1, 9)}
CODES["ESC"] = 255


class Console(Machine):
    auto, last = None, ""

    def show(self):
        t = self.text()
        if t != self.last and t.strip():
            self.last = t
            print("\n+" + "-" * 40 + "+\n" + "\n".join("|%-40s|" % l for l in t.split("\n")) + "\n+" + "-" * 40 + "+", flush=True)

    def i_get(self, a, fr):
        self.show()
        while True:
            k = self.auto.pop(0) if self.auto else input("Tuş (F1..F8, ESC): ")
            if k.strip().upper() in CODES: return CODES[k.strip().upper()]

    def i_getKey(self, a, fr):
        if msvcrt and not self.auto_mode and msvcrt.kbhit():
            c = msvcrt.getwch()
            if c == "\x1b": return 255
            if c.lower() == "d": return 278
        return -1

    def i_sioGet(self, a, fr): self.show(); return super().i_sioGet(a, fr)
    def i_open(self, a, fr): super().i_open(a, fr); self.show()
    def i_close(self, a, fr): super().i_close(a, fr); self.show()


def main():
    which, port = sys.argv[1] if len(sys.argv) > 1 else "", 5000
    auto = sys.argv[2].split(",") if len(sys.argv) > 2 else []
    if which == "2":
        c = Cell2(); m = Console(P2, port=port, realtime=0 if auto else 0.15, on_grip=lambda *_: None)
        c.teach(m)
    elif which == "3":
        m = Console(PA, port=port, realtime=0 if auto else 0.4); teach_letters(m)
    elif which == "3y":
        m = Console(P3, port=port, realtime=0 if auto else 0.4); paper(m)
    else:
        print(__doc__); return
    m.auto, m.auto_mode = auto, bool(auto)
    m.run(); m.show()


if __name__ == "__main__":
    main()
