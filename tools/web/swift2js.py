#!/usr/bin/env python3
"""Rough Swift → JavaScript converter for the art code (enums of drawing functions).
It does the mechanical part of the port; what it can't do (switch, if-case, classes) is fixed by hand afterwards.
Calling convention it produces (and the hand-written JS follows): labelled arguments named in OPTS go into a trailing
options object; other labels are dropped; a trailing closure comes last."""
import re, sys

OPTS = {'fill', 'stroke', 'width', 'color', 'alpha', 'size', 'anchor', 'outline', 'anchorY'}
POSITIONAL = {'P', 'S', 'R', 'V', 'hex', 'rgb', 'white', 'stride', 'rnd', 'range'}
MATH = ['sin', 'cos', 'tan', 'abs', 'min', 'max', 'floor', 'ceil', 'sqrt', 'atan2', 'pow', 'hypot', 'round', 'exp', 'log']

def match_close(s, i):
    """s[i] is an opener; return index of its closer (skips strings)."""
    pairs = {'(': ')', '[': ']', '{': '}'}
    stack = [pairs[s[i]]]; j = i + 1; n = len(s)
    while j < n:
        ch = s[j]
        if ch == '"' or ch == '`':
            q = ch; j += 1
            while j < n and s[j] != q:
                if s[j] == '\\': j += 1
                j += 1
        elif ch == '/' and s[j:j+2] == '//':
            while j < n and s[j] != '\n': j += 1
            continue
        elif ch in pairs: stack.append(pairs[ch])
        elif ch in ')]}':
            if not stack or ch != stack[-1]: raise ValueError(f'unbalanced at {j}: {s[max(0,j-60):j+20]!r}')
            stack.pop()
            if not stack: return j
        j += 1
    raise ValueError('no closer')

def split_top(s):
    out, depth, cur, i = [], 0, '', 0
    while i < len(s):
        ch = s[i]
        if ch in '"`':
            k = i + 1
            while k < len(s) and s[k] != ch:
                if s[k] == '\\': k += 1
                k += 1
            cur += s[i:k+1]; i = k + 1; continue
        if ch in '([{': depth += 1
        elif ch in ')]}': depth -= 1
        if ch == ',' and depth == 0: out.append(cur); cur = ''
        else: cur += ch
        i += 1
    if cur.strip(): out.append(cur)
    return out

def interp(s):
    def rep(m):
        body = m.group(1)
        if '\\(' not in body: return m.group(0)
        out, i = '', 0
        while i < len(body):
            if body.startswith('\\(', i):
                j = match_close(body, i + 1)
                out += '${' + body[i+2:j] + '}'; i = j + 1
            else:
                out += body[i]; i += 1
        return '`' + out + '`'
    return re.sub(r'"((?:[^"\\\n]|\\.)*)"', rep, s)

LABEL = re.compile(r'^\s*([A-Za-z_]\w*)\s*:(?!:)\s*(.*)$', re.S)

def convert_closure(body):
    """'{ a, b in stmts }' or '{ expr with $0 }' (without braces) → JS arrow."""
    m = re.match(r'\s*(?:\[[^\]]*\]\s*)?(\(?[\w, ]*\)?)\s+in\b(.*)$', body, re.S)
    if m and re.fullmatch(r'\(?\s*\w+(\s*,\s*\w+)*\s*\)?', m.group(1).strip()):
        params, rest = m.group(1).strip().strip('()'), m.group(2)
    else:
        params, rest = ('$0, $1' if '$1' in body else '$0') if '$0' in body else '', body
    rest = walk(rest)
    if '\n' not in rest.strip() and ';' not in rest and not re.match(r'\s*(return|let|var|if|for|guard)\b', rest):
        return f'(({params}) => {rest.strip()})'
    return f'(({params}) => {{{implicit_return(rest)}}})'

KEYWORD = re.compile(r'\s*(return|let|const|var|if|for|while|guard|switch|case|default|break|continue|//|\})')
def statements(body):
    out, depth, cur, i = [], 0, '', 0
    while i < len(body):
        ch = body[i]
        if ch in '"`':
            k = i + 1
            while k < len(body) and body[k] != ch:
                if body[k] == '\\': k += 1
                k += 1
            cur += body[i:k+1]; i = k + 1; continue
        if body.startswith('//', i):
            k = body.find('\n', i); k = len(body) if k < 0 else k; i = k; continue
        if ch in '([{': depth += 1
        elif ch in ')]}': depth -= 1
        if depth == 0 and ch in '\n;':
            if cur.strip(): out.append(cur)
            cur = ''
        else: cur += ch
        i += 1
    if cur.strip(): out.append(cur)
    return out
def implicit_return(body):
    st = statements(body)
    if len(st) == 1 and not KEYWORD.match(st[0]) and not re.match(r'\s*[\w.\[\]]+\s*[-+*/]?=[^=]', st[0]):
        k = body.find(st[0].lstrip()[:20])
        return body[:k] + 'return ' + body[k:]
    return body

def walk(s):
    """Rewrites calls (labels), tuples and trailing closures, recursively."""
    out, i, n = '', 0, len(s)
    while i < n:
        ch = s[i]
        if ch in '"`':
            k = i + 1
            while k < n and s[k] != ch:
                if s[k] == '\\': k += 1
                k += 1
            out += s[i:k+1]; i = k + 1; continue
        if s.startswith('//', i):
            k = s.find('\n', i); k = n if k < 0 else k
            out += s[i:k]; i = k; continue
        if ch == '(':
            j = match_close(s, i)
            inner = s[i+1:j]
            before = out.rstrip()
            m = re.search(r'([A-Za-z_]\w*)\s*$', before)
            is_call = bool(m) and m.group(1) not in ('if', 'while', 'return', 'in', 'for', 'switch', 'case', 'guard', 'else', 'let', 'var') or before.endswith((')', ']', '?', '!'))
            callee = m.group(1) if m else ''
            args = split_top(inner)
            if not is_call and len(args) >= 2:          # tuple → array
                out += '[' + ', '.join(walk(a).strip() for a in args) + ']'; i = j + 1; continue
            pos, opts = [], []
            for a in args:
                lm = LABEL.match(a)
                if lm and is_call:
                    label, val = lm.group(1), walk(lm.group(2)).strip()
                    if label in OPTS and callee not in POSITIONAL: opts.append(f'{label}: {val}')
                    else: pos.append(val)
                else: pos.append(walk(a).strip())
            parts = pos + (['{ ' + ', '.join(opts) + ' }'] if opts else [])
            # trailing closure after the call?
            k = j + 1
            while k < n and s[k] in ' \t': k += 1
            if is_call and k < n and s[k] == '{' and not out.endswith('@@'):
                e = match_close(s, k)
                parts.append(convert_closure(s[k+1:e]))
                out += '(' + ', '.join(parts) + ')'; i = e + 1; continue
            out += '(' + ', '.join(parts) + ')'; i = j + 1; continue
        # `.map { … }`-style trailing closure with no parentheses
        if ch == '{':
            m = re.search(r'\.(map|filter|compactMap|flatMap|forEach|first|contains|allSatisfy|sorted|reduce|min|max)\s*$', out)
            if m:
                e = match_close(s, i)
                out = out.rstrip() + '(' + convert_closure(s[i+1:e]) + ')'; i = e + 1; continue
        out += ch; i += 1
    return out

def convert_switches(s):
    out, i = '', 0
    while True:
        m = re.compile(r'\bswitch\s+(?!\()(.+?)\s*\{').search(s, i)
        if not m: out += s[i:]; return out
        a = m.end() - 1; e = match_close(s, a)
        body = convert_switches(s[a+1:e])
        lines = body.split('\n'); res = []; open_case = False
        for ln in lines:
            cm = re.match(r'(\s*)(case\s+(.+?)|default)\s*:(?!:)(.*)$', ln)
            if cm and not cm.group(2).startswith('case let') and '(let' not in ln:
                ind = cm.group(1)
                if open_case: res.append(ind + '  break; }')
                if cm.group(2) == 'default': head = 'default:'
                else: head = ' '.join(f'case {x.strip()}:' for x in split_top(cm.group(3)))
                res.append(ind + head + ' {' + cm.group(4)); open_case = True
            else: res.append(ln)
        if open_case: res.append('  break; }')
        out += s[i:m.start()] + f'switch ({m.group(1)}) {{' + '\n'.join(res) + '}'; i = e + 1

def convert(src):
    s = src
    s = re.sub(r'^import .*\n', '', s, flags=re.M)
    s = re.sub(r'@discardableResult\s*', '', s)
    s = re.sub(r'\b(private|fileprivate|public|final|override|lazy)\s+(?=(static |func |var |let |class |enum |init))', '', s)
    s = re.sub(r'\b(private|fileprivate)\((set)\)\s+', '', s)
    s = interp(s)
    # constructors
    s = re.sub(r'\bCGPoint\(', 'P(', s); s = re.sub(r'\bCGSize\(', 'S(', s); s = re.sub(r'\bCGRect\(', 'R(', s); s = re.sub(r'\bCGVector\(', 'V(', s)
    s = re.sub(r'\bSKColor\(hex:', 'hex(', s); s = re.sub(r'\bSKColor\(white:', 'Color.white(', s)
    s = re.sub(r'\bSKColor\(red:', 'Color.rgb(', s)
    s = re.sub(r'\bCGMutablePath\(\)', 'new CGPath()', s)
    s = re.sub(r'\bCGPath\(ellipseIn:\s*', 'CGPath.ellipseIn(', s)
    s = re.sub(r'\bCGPath\(roundedRect:\s*', 'CGPath.roundedRect(', s)
    s = re.sub(r'\bCGPath\(rect:\s*', 'CGPath.rectPath(', s)
    s = re.sub(r',\s*transform:\s*nil\)', ')', s)
    s = re.sub(r'\bCGGradient\(colorsSpace:\s*\w+,\s*', 'new CGGradient(', s)
    s = re.sub(r'\s+as CFArray', '', s)
    s = re.sub(r'let cs = CGColorSpaceCreateDeviceRGB\(\)\s*;?\s*', '', s)
    s = re.sub(r'\.cgColor\b', '', s)
    s = re.sub(r'\.withAlphaComponent\(', '.withAlpha(', s)
    s = re.sub(r'\bSKColor\.(white|clear|black|yellow|red)\b', lambda m: 'Color.' + m.group(1).upper() if m.group(1) in ('white', 'clear', 'black') else 'Color.' + m.group(1), s)
    s = re.sub(r'(?<![\w)\]])\.(white|clear|black)\b', lambda m: 'Color.' + m.group(1).upper(), s)
    s = re.sub(r'\(\.(round|butt|square|miter|bevel)\)', r"('\1')", s)
    s = re.sub(r'\bCGFloat\.pi\b|\bDouble\.pi\b|(?<![\w)\]])\.pi\b', 'Math.PI', s)
    s = re.sub(r'\b(CGFloat|Double|Float)\(', '(', s)
    s = re.sub(r'\bInt\(', 'Math.trunc(', s)
    s = re.sub(r'\b(CGFloat|Double)\.random\(in:\s*', 'rnd(', s)
    s = re.sub(r'\bBool\.random\(\)', '(Math.random() < 0.5)', s)
    s = re.sub(r'(\S+?)\.\.\.(\S+?)\)', r'\1, \2)', s)          # a...b inside rnd( … )
    s = re.sub(r'(?<=[\w)\]])!(?=[\s.,)\];])', '', s)          # force unwraps
    s = re.sub(r'\b(let|var)\s+(\w+)\s*:\s*[\w\[\]<>?.:, ()]+?\s*=(?!=)', r'\1 \2 =', s)
    s = re.sub(r'\bvar\b', 'let', s)
    s = re.sub(r'\blet\s*\(', 'let [', s)  # tuple pattern: closer fixed below
    s = re.sub(r'let \[([\w, ]+)\)', r'let [\1]', s)
    # for loops
    def forrep(m): return forjs(m.group(1), m.group(2).strip(), m.group(3).strip())
    def forjs(ind, pat, seq):
        wm = re.match(r'(.+?)\s+where\s+(.+)$', seq)
        if wm: return forjs(ind, pat, wm.group(1).strip()) + f' if (!({wm.group(2)})) continue;'
        pat_js = '[' + pat.strip('()') + ']' if pat.startswith('(') else pat
        st = re.match(r'stride\(from:\s*(.+?),\s*(to|through):\s*(.+?),\s*by:\s*(.+)\)$', seq)
        if st:
            a, rel, b, by = st.groups(); neg = by.strip().startswith('-')
            op = ('>' if neg else '<') + ('=' if rel == 'through' else '')
            return f'{ind}for (let {pat} = {a}; {pat} {op} {b}; {pat} += {by}) {{'
        if seq.startswith('(') and match_close(seq, 0) == len(seq) - 1 and '..' in seq: seq = seq[1:-1]
        rg = re.match(r'(.+?)(\.\.<|\.\.\.)(.+)$', seq)
        if rg and '[' not in seq:
            a, op, b = rg.groups()
            return f'{ind}for (let {pat} = {a}; {pat} {"<" if op == "..<" else "<="} {b}; {pat}++) {{'
        if seq.endswith('.enumerated()'):
            return f'{ind}for (const {pat_js} of {seq[:-len(".enumerated()")]}.entries()) {{'
        return f'{ind}for (const {pat_js} of {seq}) {{'
    s = re.sub(r'^(\s*)for\s+(\(?[\w, ]+\)?)\s+in\s+(.+?)\s*\{', forrep, s, flags=re.M)
    s = re.sub(r'(?<=[\s;{])for\s+(\(?[\w, ]+\)?)\s+in\s+(.+?)\s*\{', lambda m: forjs('', m.group(1).strip(), m.group(2).strip()), s)
    # if / while / guard
    s = re.sub(r'\b(if|while)\s+(?!\()(.+?)\s*\{', lambda m: f'{m.group(1)} ({m.group(2)}) {{', s)
    s = re.sub(r'\bguard\s+(.+?)\s+else\s*\{', lambda m: f'if (!({m.group(1)})) {{', s)
    # functions
    def funcrep(m):
        static, name, params = m.group(1) or '', m.group(2), m.group(3)
        pos, opts, closure = [], [], None
        for p in split_top(params):
            p = p.strip()
            if not p: continue
            pm = re.match(r'(?:(_|\w+)\s+)?(\w+)\s*:\s*([^=]+?)(?:\s*=\s*(.+))?$', p, re.S)
            ext, nm, typ, dflt = pm.groups()
            if '->' in typ: closure = nm; continue
            if ext != '_' and (ext or nm) in OPTS: opts.append(nm + (f' = {dflt}' if dflt else ''))
            else: pos.append(nm + (f' = {dflt}' if dflt else ''))
        ps = pos + (['{ ' + ', '.join(opts) + ' } = {}'] if opts else []) + ([closure] if closure else [])
        return f'{"static " if static else ""}{name}({", ".join(ps)}) @@{{'
    s = re.sub(r'(static\s+)?func\s+(\w+)\s*\(((?:[^()]|\([^()]*\))*)\)\s*(?:throws\s*)?(?:->\s*[^{]+?)?\s*\{', funcrep, s)
    s = walk(s)
    # functions: implicit return of a single expression
    out, i = '', 0
    while True:
        k = s.find('@@{', i)
        if k < 0: out += s[i:]; break
        e = match_close(s, k + 2)
        out += s[i:k] + '{' + implicit_return(s[k+3:e]) + '}'; i = e + 1
    s = out
    s = re.sub(r'\bstatic\s+let\s+tc\s*=\s*TextureCache\.shared\s*\n', '', s)
    s = re.sub(r'\bstatic\s+let\s+', 'static ', s)
    s = re.sub(r'\.(\w+)\(\)\.entries\(\)', r'.\1().entries()', s)
    s = convert_switches(s)
    s = re.sub(r'\bnil\b', 'null', s)
    s = re.sub(r'\.isEmpty\b', '.length === 0', s)
    s = re.sub(r'\.count\b', '.length', s)
    s = re.sub(r'\.closeSubpath\(\)', '.close()', s)
    s = re.sub(r'\benum\s+(\w+)\s*\{', r'export class \1 {', s)
    # qualify references to a class's own statics
    for m in list(re.finditer(r'export class (\w+) \{', s)):
        pass
    res, pos = '', 0
    for m in re.finditer(r'export class (\w+) \{', s):
        a = m.end() - 1; e = match_close(s, a); name = m.group(1)
        block = s[a:e]
        members = set(re.findall(r'^\s*static\s+(?:get\s+)?(\w+)', block, re.M))
        for mem in members:
            block = re.sub(r'(?<![\w.$])(?<!static )(?<!static get )' + mem + r'\b(?!\s*:(?!:))(?!\s*\([^)]*\)\s*\{)', name + '.' + mem, block)
        res += s[pos:a] + block; pos = e
    s = res + s[pos:]
    return s

if __name__ == '__main__':
    src = open(sys.argv[1]).read()
    print(convert(src))
