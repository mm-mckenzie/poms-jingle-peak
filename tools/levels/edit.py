"""Small helpers for touching up room pictures from the command line (row 0 = bottom)."""
import re
class File:
    def __init__(self, path): self.path, self.s = path, open(path).read()
    def rows(self, name):
        m = re.search(r'^' + name + r' = """\n(.*?)"""', self.s, re.S | re.M); assert m, name
        return m, [list(r) for r in m[1].rstrip("\n").split("\n")][::-1]
    def store(self, m, rows): self.s = self.s[:m.start(1)] + "\n".join("".join(r) for r in rows[::-1]) + "\n" + self.s[m.end(1):]
    def put(self, name, *cells):
        m, rows = self.rows(name)
        for r, k, t in cells:
            while len(rows[r]) < k + len(t): rows[r].append(".")
            rows[r][k:k + len(t)] = list(t)
        self.store(m, rows)
    def clear(self, name, row, chars):
        m, rows = self.rows(name); rows[row] = ["." if c in chars else c for c in rows[row]]; self.store(m, rows)
    def sub(self, a, b): assert a in self.s, a; self.s = self.s.replace(a, b)
    def save(self): open(self.path, "w").write(self.s)
