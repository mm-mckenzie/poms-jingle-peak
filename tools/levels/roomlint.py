"""Lists rooms whose rows differ in width: python3 roomlint.py w3_1.py …"""
import re, sys
for f in sys.argv[1:]:
    for name, art in re.findall(r'(\w+) = """\n(.*?)"""', open(f).read(), re.S):
        ls = [len(l) for l in art.strip('\n').split('\n')]
        if len(set(ls)) > 1: print(f, name, [(i, n) for i, n in enumerate(ls) if n != max(set(ls), key=ls.count)])
