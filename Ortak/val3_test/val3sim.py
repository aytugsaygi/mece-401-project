"""Küçük bir VAL3 yorumlayıcısı (yalnızca bu iki projede kullanılan komutlar).

Robota gidecek .pjx/.dtx/.pgx dosyalarını okur, sözdizimini denetler ve
programı sanal bir robot üzerinde gerçekten çalıştırır. Stäubli'nin kendi
derleyicisinin yerini TUTMAZ: son denetim SRS'te veya robotta yapılır.
Ek kütüphane gerektirmez (Python 3.9+).
"""
import math, os, re, socket, threading, time
import xml.etree.ElementTree as ET

P = "{http://www.staubli.com/robotics/VAL3/Program/2}"
PM = "{http://www.staubli.com/robotics/VAL3/Param/1}"
D = "{http://www.staubli.com/robotics/VAL3/Data/2}"
PJ = "{http://www.staubli.com/robotics/VAL3/Project/3}"


class Val3Error(Exception):
    pass


# ---------------------------------------------------------------- geometri
def mat(t):
    """trsf {x,y,z,rx,ry,rz} -> 4x4 (Rx*Ry*Rz)"""
    x, y, z, a, b, c = t
    a, b, c = (math.radians(v) for v in (a, b, c))
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return [[cb * cc, -cb * sc, sb, x],
            [ca * sc + sa * sb * cc, ca * cc - sa * sb * sc, -sa * cb, y],
            [sa * sc - ca * sb * cc, sa * cc + ca * sb * sc, ca * cb, z], [0, 0, 0, 1]]


def unmat(m):
    b = math.asin(max(-1, min(1, m[0][2])))
    a, c = math.atan2(-m[1][2], m[2][2]), math.atan2(-m[0][1], m[0][0])
    return [m[0][3], m[1][3], m[2][3], math.degrees(a), math.degrees(b), math.degrees(c)]


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def inv(m):
    r = [[m[j][i] for j in range(3)] for i in range(3)]
    return [r[i] + [-sum(r[i][k] * m[k][3] for k in range(3))] for i in range(3)] + [[0, 0, 0, 1]]


class Struct(dict):
    def copy(self):
        return Struct({k: (v.copy() if isinstance(v, (Struct, list)) else v) for k, v in self.items()})


TR = ["x", "y", "z", "rx", "ry", "rz"]
FIELDS = {"trsf": set(TR), "pointRx": {"trsf", "config"}, "frame": {"trsf"}, "jointRx": {"j%d" % i for i in range(1, 7)},
          "tool": {"trsf", "gripper", "otime", "ctime"},
          "mdesc": {"accel", "vel", "decel", "tvel", "rvel", "blend", "leave", "reach"}}


def default(typ):
    if typ == "num": return 0.0
    if typ == "bool": return False
    if typ == "string": return ""
    if typ == "trsf": return Struct({k: 0.0 for k in TR})
    if typ in ("pointRx", "frame"): return Struct(trsf=default("trsf"), ref=None)
    if typ == "jointRx": return Struct({"j%d" % i: 0.0 for i in range(1, 7)}, cart=None)
    if typ == "tool": return Struct(trsf=default("trsf"), otime=0.0, ctime=0.0)
    if typ == "mdesc": return Struct(accel=100, vel=100, decel=100, tvel=9999, rvel=9999, blend="joint", leave=50, reach=50)
    if typ == "sio": return Struct(link=None)
    raise Val3Error("unknown type " + typ)


# -------------------------------------------------------------- komut imzaları
# parametre türleri; '&' = referans (değişken olmalı)
SIG = {
    "movej": [["pointRx|jointRx", "tool", "mdesc"]], "movel": [["pointRx", "tool", "mdesc"]],
    "movec": [["pointRx", "pointRx", "tool", "mdesc"]], "waitEndMove": [[]], "open": [["tool"]], "close": [["tool"]],
    "resetMotion": [[]], "compose": [["pointRx", "frame", "trsf"]], "appro": [["pointRx", "trsf"]],
    "distance": [["pointRx", "pointRx"]], "setFrame": [["pointRx", "pointRx", "pointRx", "frame&"]],
    "jointToPoint": [["tool", "frame", "jointRx"]], "pointToJoint": [["tool", "jointRx", "pointRx", "jointRx&"]],
    "userPage": [[]], "cls": [[]], "title": [["string"]], "put": [["num"], ["string"]],
    "putln": [["num"], ["string"]], "gotoxy": [["num", "num"]], "get": [[]], "getKey": [[]],
    "popUpMsg": [["string"]], "delay": [["num"]], "clock": [[]], "roundDown": [["num"]], "roundUp": [["num"]],
    "abs": [["num"]], "chr": [["num"]], "toString": [["string", "num"]], "taskKill": [["string"]],
    "sioGet": [["sio", "num&"]], "sioSet": [["sio", "num&"]], "clearBuffer": [["sio"]],
}
RET = {"compose": "pointRx", "appro": "pointRx", "distance": "num", "setFrame": "num", "jointToPoint": "pointRx",
       "pointToJoint": "bool", "get": "num", "getKey": "num", "clock": "num", "roundDown": "num", "roundUp": "num",
       "abs": "num", "chr": "string", "toString": "string", "sioGet": "num", "sioSet": "num", "clearBuffer": "num",
       "movej": "num", "movel": "num", "movec": "num"}
TOK = re.compile(r'\s*(?:(\d+\.?\d*)|("[^"]*")|([A-Za-z_]\w*)|(<=|>=|==|!=|[-+*/%<>()\[\]{},.!&=]))')


def tokenize(s):
    out, p = [], 0
    s = s.rstrip()
    while p < len(s):
        m = TOK.match(s, p)
        if not m:
            raise Val3Error("bad character at: " + s[p:])
        out.append(("num", float(m[1])) if m[1] else ("str", m[2][1:-1]) if m[2] else ("id", m[3]) if m[3] else ("op", m[4]))
        p = m.end()
    return out + [("end", None)]


class Expr:
    """İfadeyi (tür, düğüm) ağacına çevirir ve türleri denetler."""
    PREC = [["or"], ["and"], ["==", "!=", "<", ">", "<=", ">="], ["+", "-"], ["*", "/", "%"]]

    def __init__(self, text, scope):
        self.t, self.i, self.scope, self.text = tokenize(text), 0, scope, text

    def peek(self): return self.t[self.i][1] if self.t[self.i][0] in ("op", "id") else None

    def eat(self, v=None):
        k = self.t[self.i]
        if v is not None and k[1] != v:
            raise Val3Error("expected '%s' in: %s" % (v, self.text))
        self.i += 1
        return k

    def done(self, r):
        if self.t[self.i][0] != "end":
            raise Val3Error("unexpected '%s' in: %s" % (self.t[self.i][1], self.text))
        return r

    def full(self): return self.done(self.binary(0))

    def binary(self, l):
        if l == len(self.PREC): return self.unary()
        a = self.binary(l + 1)
        while self.t[self.i][0] in ("op", "id") and self.t[self.i][1] in self.PREC[l]:
            op = self.eat()[1]
            b = self.binary(l + 1)
            ta, tb = a[0], b[0]
            if op in ("and", "or"): ok, r = ta == tb == "bool", "bool"
            elif op in ("==", "!="): ok, r = ta == tb, "bool"
            elif op in ("<", ">", "<=", ">="): ok, r = ta == tb == "num", "bool"
            elif op == "+": ok, r = ta == tb and ta in ("num", "string"), ta
            else: ok, r = ta == tb == "num", "num"
            if not ok: raise Val3Error("type error: %s %s %s in: %s" % (ta, op, tb, self.text))
            a = (r, "bin", op, a, b)
        return a

    def unary(self):
        if self.peek() == "!":
            self.eat(); a = self.unary()
            if a[0] != "bool": raise Val3Error("'!' needs bool: " + self.text)
            return ("bool", "not", a)
        if self.peek() == "-":
            self.eat(); a = self.unary()
            if a[0] != "num": raise Val3Error("'-' needs num: " + self.text)
            return ("num", "neg", a)
        return self.primary()

    def args(self, close):
        out = []
        if self.peek() != close:
            out.append(self.binary(0))
            while self.peek() == ",":
                self.eat(); out.append(self.binary(0))
        self.eat(close)
        return out

    def primary(self):
        k, v = self.eat()
        if k == "num": return ("num", "const", v)
        if k == "str": return ("string", "const", v)
        if v == "(":
            a = self.binary(0); self.eat(")"); return a
        if v == "{":
            a = self.args("}")
            if len(a) != 6 or any(x[0] != "num" for x in a): raise Val3Error("trsf needs 6 numbers: " + self.text)
            return ("trsf", "trsf", a)
        if k != "id": raise Val3Error("unexpected '%s' in: %s" % (v, self.text))
        if v in ("true", "false"): return ("bool", "const", v == "true")
        if v in ("off", "joint", "Cartesian"): return ("blend", "const", v)
        if v == "world": return ("frame", "world")
        if self.peek() == "(":
            self.eat(); return self.call(v, self.args(")"))
        if v not in self.scope: raise Val3Error("undeclared variable '%s' in: %s" % (v, self.text))
        typ, size = self.scope[v]
        node = (typ, "var", v, None)
        if self.peek() == "[":
            self.eat(); ix = self.binary(0); self.eat("]")
            if ix[0] != "num": raise Val3Error("index must be num: " + self.text)
            node = (typ, "var", v, ix)
        while self.peek() == ".":
            self.eat(); f = self.eat()[1]
            if f not in FIELDS.get(node[0], ()): raise Val3Error("%s has no field '%s': %s" % (node[0], f, self.text))
            node = ("trsf" if f == "trsf" else "blend" if f == "blend" else "num", "field", node, f)
        return node

    def call(self, name, args):
        if name not in SIG: raise Val3Error("unknown instruction '%s': %s" % (name, self.text))
        for sig in SIG[name]:
            if len(sig) == len(args) and all(a[0] in s.rstrip("&").split("|") and (s[-1] != "&" or a[1] == "var")
                                             for a, s in zip(args, sig)):
                return (RET.get(name, "void"), "call", name, args)
        raise Val3Error("wrong arguments for %s: %s" % (name, self.text))


# -------------------------------------------------------------- uygulama
class Program:
    def __init__(self, name, params, locs, lines):
        self.name, self.params, self.locals, self.lines = name, params, locs, lines


class App:
    def __init__(self, folder):
        self.name = os.path.basename(os.path.normpath(folder))
        pj = ET.parse(os.path.join(folder, self.name + ".pjx")).getroot()
        files = [e.get("file") for e in pj.iter(PJ + "Program")]
        on_disk = sorted(f for f in os.listdir(folder) if f.endswith(".pgx"))
        if sorted(files) != on_disk: raise Val3Error("pjx and folder differ")
        self.types, self.init = {}, {}
        for d in ET.parse(os.path.join(folder, self.name + ".dtx")).getroot().iter(D + "Data"):
            n, t, size = d.get("name"), d.get("type"), int(d.get("size"))
            vals = [default(t) for _ in range(size)]
            for v in d.findall(D + "Value"):
                k = int(v.get("key"))
                if t in ("num", "bool", "string"):
                    x = v.get("value"); vals[k] = float(x) if t == "num" else x == "true" if t == "bool" else x
                if t == "sio": vals[k]["link"] = v.get("link")
                if t in ("pointRx", "frame"): vals[k]["ref"] = v.get("fatherId")
            self.types[n], self.init[n] = (t, size), vals
        self.progs = {}
        for f in files:
            r = ET.parse(os.path.join(folder, f)).getroot().find(P + "Program")
            prm = [(e.get("name"), e.get("type"), e.get("use") == "reference") for e in r.iter(PM + "Parameter")]
            loc = [(e.get("name"), e.get("type"), int(e.get("size"))) for e in r.iter(P + "Local")]
            self.progs[r.get("name")] = Program(r.get("name"), prm, loc, r.find(P + "Code").text.split("\n"))
            if r.get("name") + ".pgx" != f: raise Val3Error("file name differs from program name: " + f)
        self.check()

    def check(self):
        for n in list(self.types) + list(self.progs):
            if len(n) > 15 or not re.fullmatch(r"[A-Za-z_]\w*", n): raise Val3Error("bad name (max 15 characters): " + n)
        for p in self.progs.values():
            scope = dict(self.types)
            for x in [(n, t, 1) for n, t, _ in p.params] + p.locals:
                if len(x[0]) > 15: raise Val3Error("name too long: " + x[0])
                scope[x[0]] = (x[1], x[2])
            try:
                p.code = Compiler(self, scope, p.lines).run()
            except Val3Error as e:
                raise Val3Error("%s.pgx: %s" % (p.name, e)) from None


class Compiler:
    """Satırları komut ağacına çevirir: her satırda bir komut."""
    def __init__(self, app, scope, lines):
        self.app, self.scope = app, scope
        self.l = [(i + 1, re.sub(r"//.*", "", s) if '"' not in s else self.strip(s)) for i, s in enumerate(lines)]
        self.l = [(i, s.strip()) for i, s in self.l if s.strip()]
        self.i = 0

    @staticmethod
    def strip(s):
        q = False
        for i, c in enumerate(s):
            if c == '"': q = not q
            if not q and s[i:i + 2] == "//": return s[:i]
        return s

    def run(self):
        if self.l[0][1] != "begin" or self.l[-1][1] != "end": raise Val3Error("begin/end missing")
        self.l = self.l[1:-1]
        body = self.block(())
        return body

    def ex(self, s, want=None):
        r = Expr(s, self.scope).full()
        if want and r[0] != want: raise Val3Error("%s expected: %s" % (want, s))
        return r

    def block(self, stop):
        out = []
        while self.i < len(self.l):
            no, s = self.l[self.i]
            w = re.match(r"\w+", s)
            if (w and w[0]) in stop: return out
            self.i += 1
            try:
                out.append((no, s) + (self.stmt(s, w and w[0]),))
            except Val3Error as e:
                raise Val3Error("line %d: %s" % (no, e) if "line " not in str(e) else str(e)) from None
        if stop: raise Val3Error("missing " + "/".join(stop))
        return out

    def expect(self, word):
        s = self.l[self.i][1]
        self.i += 1
        return s[len(word):].strip()

    def paren(self, s):
        if not (s.startswith("(") and s.endswith(")")): raise Val3Error("condition needs parentheses: " + s)
        return self.ex(s, "bool")

    def progcall(self, s):
        m = re.fullmatch(r"(\w+)\s*\((.*)\)", s)
        if not m or m[1] not in self.app.progs: raise Val3Error("unknown program: " + s)
        e = Expr(m[2] + ")", self.scope)
        a, prm = e.done(e.args(")")), self.app.progs[m[1]].params
        if len(a) != len(prm) or any(x[0] != t or (ref and x[1] != "var") for x, (_, t, ref) in zip(a, prm)):
            raise Val3Error("wrong parameters: call " + s)
        return ("call", m[1], a)

    def stmt(self, s, w):
        if w == "if":
            arms, els = [(self.paren(s[2:].strip()), self.block(("elseIf", "else", "endIf")))], []
            while self.l[self.i][1].startswith("elseIf"):
                arms.append((self.paren(self.expect("elseIf")), self.block(("elseIf", "else", "endIf"))))
            if self.l[self.i][1] == "else":
                self.i += 1; els = self.block(("endIf",))
            self.i += 1
            return ("if", arms, els)
        if w == "while":
            c = self.paren(s[5:].strip()); b = self.block(("endWhile",)); self.i += 1
            return ("while", c, b)
        if w == "do":
            b = self.block(("until",)); return ("do", b, self.paren(self.expect("until")))
        if w == "for":
            m = re.fullmatch(r"for (\w+)=(.+?) to (.+?)(?: step (.+))?", s)
            if not m: raise Val3Error("bad for: " + s)
            v = self.ex(m[1], "num"); b = self.block(("endFor",)); self.i += 1
            return ("for", v, self.ex(m[2], "num"), self.ex(m[3], "num"), self.ex(m[4] or "1", "num"), b)
        if w == "switch":
            v, cases, dflt = self.ex(s[6:].strip()), [], []
            while self.l[self.i][1] != "endSwitch":
                h = self.l[self.i][1]; self.i += 1
                b = self.block(("break",)); self.i += 1
                if h == "default": dflt = b
                else: cases.append(([self.ex(x, v[0]) for x in h[4:].split(",")], b))
            self.i += 1
            return ("switch", v, cases, dflt)
        if w == "return" and s == "return": return ("return",)
        if w == "call": return self.progcall(s[4:].strip())
        if w == "taskCreate":
            m = re.fullmatch(r'taskCreate "(\w{1,15})",(\d+),(.+)', s)
            if not m: raise Val3Error("bad taskCreate: " + s)
            return ("task", m[1], self.progcall(m[3]))
        m = re.match(r'([A-Za-z_][\w.\[\]+\-* ]*?)=(?!=)(.*)$', s)
        if m:
            a, b = self.ex(m[1]), self.ex(m[2])
            if a[1] not in ("var", "field"): raise Val3Error("cannot assign: " + s)
            if a[0] != b[0]: raise Val3Error("type error %s = %s: %s" % (a[0], b[0], s))
            return ("set", a, b)
        e = self.ex(s)
        if e[1] != "call": raise Val3Error("not an instruction: " + s)
        return ("exec", e)


class Return(Exception): pass


class Stopped(Exception): pass


class Machine:
    """Sanal kontrolör: ekran, tuşlar, soket, robot kolu, tutucu."""
    REACH = 1450.0            # TX90XL erişimi, mm

    def __init__(self, app, keys=(), port=None, speed=2000.0, on_move=None, on_grip=None, realtime=0.0):
        self.app, self.g = app, {k: [x.copy() if isinstance(x, Struct) else x for x in v] for k, v in app.init.items()}
        self.keys, self.pressed = list(keys), []
        self.on_move, self.on_grip = on_move, on_grip
        self.tcp, self.path, self.t0 = None, [], time.time()
        self.screen, self.cur, self.log = [[" "] * 40 for _ in range(14)], [0, 0], []
        self.port, self.srv, self.con = port, None, None
        self.tasks, self.realtime, self.error, self.moves = {}, realtime, None, []
        self.kill = False

    # ---- değişkenler
    def cell(self, n, fr):
        c = fr[n[2]] if n[2] in fr else self.g[n[2]]
        i = 0 if n[3] is None else int(self.ev(n[3], fr))
        lst, off = c if isinstance(c, tuple) else (c, 0)
        if not 0 <= i + off < len(lst): raise Val3Error("index out of range: %s[%d]" % (n[2], i))
        return lst, i + off

    def ev(self, n, fr):
        k = n[1]
        if k == "const": return n[2]
        if k == "world": return Struct(trsf=default("trsf"), ref="world[0]", world=True)
        if k == "var":
            l, i = self.cell(n, fr); return l[i]
        if k == "field": return self.ev(n[2], fr)[n[3]]
        if k == "trsf": return Struct(zip(TR, (self.ev(x, fr) for x in n[2])))
        if k == "not": return not self.ev(n[2], fr)
        if k == "neg": return -self.ev(n[2], fr)
        if k == "bin":
            a, b, o = self.ev(n[3], fr), self.ev(n[4], fr), n[2]
            if o in "/%" and b == 0: raise Val3Error("division by zero")
            return {"or": lambda: a or b, "and": lambda: a and b, "==": lambda: a == b, "!=": lambda: a != b,
                    "<": lambda: a < b, ">": lambda: a > b, "<=": lambda: a <= b, ">=": lambda: a >= b,
                    "+": lambda: a + b, "-": lambda: a - b, "*": lambda: a * b, "/": lambda: a / b,
                    "%": lambda: math.fmod(a, b)}[o]()
        return getattr(self, "i_" + n[2])(n[3], fr)

    def run_block(self, b, fr):
        for no, src, s in b:
            if self.kill: raise Stopped()
            k = s[0]
            if k == "set":
                v = self.ev(s[2], fr); v = v.copy() if isinstance(v, Struct) else v
                if s[1][1] == "var":
                    l, i = self.cell(s[1], fr); l[i] = v
                else: self.ev(s[1][2], fr)[s[1][3]] = v
            elif k == "exec": self.ev(s[1], fr)
            elif k == "call": self.call(s[1], s[2], fr)
            elif k == "if":
                for c, body in s[1]:
                    if self.ev(c, fr): self.run_block(body, fr); break
                else: self.run_block(s[2], fr)
            elif k == "while":
                while self.ev(s[1], fr): self.run_block(s[2], fr)
            elif k == "do":
                while True:
                    self.run_block(s[1], fr)
                    if self.ev(s[2], fr): break
            elif k == "for":
                l, i = self.cell(s[1], fr); l[i] = self.ev(s[2], fr); end, st = self.ev(s[3], fr), self.ev(s[4], fr)
                while (l[i] <= end) if st > 0 else (l[i] >= end):
                    self.run_block(s[5], fr); l[i] += st
            elif k == "switch":
                v = self.ev(s[1], fr)
                self.run_block(next((b for c, b in s[2] if any(self.ev(x, fr) == v for x in c)), s[3]), fr)
            elif k == "return": raise Return()
            elif k == "task":
                t = threading.Thread(target=self.guard, args=(s[2][1], s[2][2], fr), daemon=True)
                self.tasks[s[1]] = t; t.start()

    def call(self, name, args, fr):
        p, new = self.app.progs[name], {}
        for (n, t, ref), a in zip(p.params, args):
            if ref: new[n] = self.cell(a, fr)
            else:
                v = self.ev(a, fr); new[n] = [v.copy() if isinstance(v, Struct) else v]
        for n, t, size in p.locals: new[n] = [default(t) for _ in range(size)]
        try: self.run_block(p.code, new)
        except Return: pass

    def guard(self, name, args, fr):
        try: self.call(name, args, fr)
        except Stopped: pass
        except Exception as e: self.error = "%s: %s" % (name, e)

    def run(self):
        try: self.call("start", [], {})
        finally:
            self.kill = True
            for s in (self.con, self.srv):
                if s: s.close()
        if self.error: raise Val3Error(self.error)

    # ---- hareket
    def go(self, p, kind):
        if p.get("ref") is None: raise Val3Error("point without reference frame")
        q = [p["trsf"][k] for k in TR]
        if math.dist(q[:3], (0, 0, 0)) > self.REACH: raise Val3Error("out of reach")
        a = self.tcp or q
        n = max(1, int(math.dist(a[:3], q[:3]) / 2))
        for i in range(1, n + 1):
            f = i / n
            self.tcp = [u + (v - u) * f for u, v in zip(a, q)]
            if self.on_move: self.on_move(self, self.tcp, kind)
        self.moves.append((kind, q))
        if self.realtime: time.sleep(self.realtime)

    def i_movej(self, a, fr):
        v = self.ev(a[0], fr)
        if a[0][0] == "jointRx":
            if v.get("cart") is None: raise Val3Error("joint position not taught")
            self.tcp = list(v["cart"]); self.moves.append(("jstart", self.tcp)); return 0
        self.go(v, "movej"); return 0

    def i_movel(self, a, fr): self.go(self.ev(a[0], fr), "movel"); return 0

    def i_movec(self, a, fr):
        A, B, C = self.tcp[:3], *[[self.ev(x, fr)["trsf"][k] for k in TR[:3]] for x in a[:2]]
        # üç noktadan geçen çember
        u, v = [B[i] - A[i] for i in range(3)], [C[i] - A[i] for i in range(3)]
        uu, vv, uv = (sum(x * y for x, y in zip(p, q)) for p, q in ((u, u), (v, v), (u, v)))
        d = 2 * (uu * vv - uv * uv)
        if d < 1e-6: raise Val3Error("movec: points on a line")
        s, t = vv * (uu - uv) / d, uu * (vv - uv) / d
        O = [A[i] + s * u[i] + t * v[i] for i in range(3)]
        r = math.dist(O, A)
        e1 = [(A[i] - O[i]) / r for i in range(3)]
        w = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
        nw = math.hypot(*w); w = [x / nw for x in w]
        e2 = [w[1] * e1[2] - w[2] * e1[1], w[2] * e1[0] - w[0] * e1[2], w[0] * e1[1] - w[1] * e1[0]]
        ang = lambda p: math.atan2(sum((p[i] - O[i]) * e2[i] for i in range(3)), sum((p[i] - O[i]) * e1[i] for i in range(3))) % (2 * math.pi)
        end, rot = ang(C), self.tcp[3:]
        for i in range(1, 61):
            th = end * i / 60
            self.tcp = [O[j] + r * (math.cos(th) * e1[j] + math.sin(th) * e2[j]) for j in range(3)] + rot
            if self.on_move: self.on_move(self, self.tcp, "movec")
        self.moves.append(("movec", self.tcp)); return 0

    def i_waitEndMove(self, a, fr): pass
    def i_resetMotion(self, a, fr): pass

    def i_open(self, a, fr):
        if self.on_grip: self.on_grip(self, True)

    def i_close(self, a, fr):
        if self.on_grip: self.on_grip(self, False)

    # ---- geometri komutları
    @staticmethod
    def m(p): return mat([p["trsf"][k] for k in TR])

    def i_compose(self, a, fr):
        p, f, t = (self.ev(x, fr) for x in a)
        F = self.m(f)
        r = p.copy(); r["trsf"] = Struct(zip(TR, unmat(mul(mul(F, mat([t[k] for k in TR])), mul(inv(F), self.m(p))))))
        return r

    def i_appro(self, a, fr):
        p, t = (self.ev(x, fr) for x in a)
        r = p.copy(); r["trsf"] = Struct(zip(TR, unmat(mul(self.m(p), mat([t[k] for k in TR]))))); return r

    def i_distance(self, a, fr):
        p, q = (self.ev(x, fr)["trsf"] for x in a)
        return math.dist([p[k] for k in TR[:3]], [q[k] for k in TR[:3]])

    def i_setFrame(self, a, fr):
        o, x, y = ([self.ev(q, fr)["trsf"][k] for k in TR[:3]] for q in a[:3])
        u, v = [b - c for b, c in zip(x, o)], [b - c for b, c in zip(y, o)]
        nu = math.hypot(*u)
        if nu < 1: return -1
        u = [c / nu for c in u]; d = sum(b * c for b, c in zip(u, v)); v = [b - d * c for b, c in zip(v, u)]
        nv = math.hypot(*v)
        if nv < 1: return -2
        v = [c / nv for c in v]
        z = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
        l, i = self.cell(a[3], fr)
        l[i] = Struct(trsf=Struct(zip(TR, unmat([[u[k], v[k], z[k], o[k]] for k in range(3)] + [[0, 0, 0, 1]]))), ref="world[0]")
        return 0

    def i_jointToPoint(self, a, fr):
        j = self.ev(a[2], fr)
        return Struct(trsf=Struct(zip(TR, j.get("cart") or [0, 0, 0, 0, 0, 0])), ref="world[0]")

    def i_pointToJoint(self, a, fr):
        p = self.ev(a[2], fr)
        if p.get("ref") is None: raise Val3Error("point without reference frame")
        c = [p["trsf"][k] for k in TR]
        if math.dist(c[:3], (0, 0, 0)) > self.REACH: return False
        l, i = self.cell(a[3], fr); l[i] = default("jointRx"); l[i]["cart"] = c
        return True

    # ---- ekran ve tuşlar
    def i_userPage(self, a, fr): pass
    def i_title(self, a, fr): pass
    def i_cls(self, a, fr): self.screen, self.cur = [[" "] * 40 for _ in range(14)], [0, 0]
    def i_gotoxy(self, a, fr): self.cur = [int(self.ev(a[0], fr)) % 40, int(self.ev(a[1], fr)) % 14]

    def write(self, s):
        for ch in s:
            if self.cur[0] == 40: self.nl()
            self.screen[self.cur[1]][self.cur[0]] = ch; self.cur[0] += 1

    def nl(self):
        self.cur = [0, self.cur[1] + 1]
        if self.cur[1] == 14: self.screen, self.cur[1] = self.screen[1:] + [[" "] * 40], 13

    def fmt(self, v): return v if isinstance(v, str) else ("%.3f" % v).rstrip("0").rstrip(".")

    def i_put(self, a, fr):
        s = self.fmt(self.ev(a[0], fr)); self.log.append(s); self.write(s)

    def i_putln(self, a, fr): self.i_put(a, fr); self.log.append("\n"); self.nl()
    def text(self): return "\n".join("".join(r).rstrip() for r in self.screen).rstrip()

    def i_get(self, a, fr):
        if not self.keys: raise Val3Error("program waits for a key but the test sends none; screen:\n" + self.text())
        k = self.keys.pop(0)
        return k(self) if callable(k) else k

    def i_getKey(self, a, fr): return self.pressed.pop(0) if self.pressed else -1
    def i_popUpMsg(self, a, fr): self.log.append(self.ev(a[0], fr))

    # ---- sayılar, zaman, görevler
    def i_delay(self, a, fr): time.sleep(min(self.ev(a[0], fr), 0.02))
    def i_clock(self, a, fr): return time.time() - self.t0 + 4321.0 + (id(self) % 9973)
    def i_roundDown(self, a, fr): return float(math.floor(self.ev(a[0], fr)))
    def i_roundUp(self, a, fr): return float(math.ceil(self.ev(a[0], fr)))
    def i_abs(self, a, fr): return abs(self.ev(a[0], fr))
    def i_chr(self, a, fr): return chr(int(self.ev(a[0], fr)))
    def i_toString(self, a, fr): return self.fmt(self.ev(a[1], fr))
    def i_taskKill(self, a, fr): self.g_kill = self.ev(a[0], fr)

    # ---- TCP soketi (kontrolörde: Control panel > I/O > Socket > TCP Servers)
    def i_sioGet(self, a, fr):
        if not self.ev(a[0], fr)["link"]: raise Val3Error("sio not linked")
        if not self.srv:
            self.srv = socket.create_server(("127.0.0.1", self.port)); self.srv.settimeout(0.2)
        if not self.con:
            try: self.con = self.srv.accept()[0]; self.con.settimeout(0.2)
            except OSError: return -1
        l, i = self.cell(a[1], fr)
        try: b = self.con.recv(len(l) - i)
        except socket.timeout: return -1
        except OSError: b = b""
        if not b: self.con.close(); self.con = None; return -1
        for k, x in enumerate(b): l[i + k] = float(x)
        return len(b)

    def i_sioSet(self, a, fr):
        l, i = self.cell(a[1], fr)
        if not self.con: return -1
        self.con.sendall(bytes(int(x) % 256 for x in l[i:])); return len(l) - i

    def i_clearBuffer(self, a, fr):
        if self.con: self.con.close(); self.con = None; return 0
        return -1

    # ---- testlerin "öğretme" işlemi (kumandadaki Here)
    def teach(self, name, xyz, rot=(180, 0, 0)):
        t, c = self.app.types[name][0], [float(v) for v in tuple(xyz) + tuple(rot)]
        if t == "jointRx": self.g[name][0]["cart"] = c
        else: self.g[name][0]["trsf"] = Struct(zip(TR, c))
