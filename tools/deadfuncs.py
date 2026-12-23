#!/usr/bin/env python3
"""List (or remove with -x) functions of the installer that nothing calls.
Heuristic: a function starts at column 0 with `type name (` and ends at the
first `}` in column 0; a name used nowhere outside its own body is dead."""
import re, sys, glob
KEEP = {'doPrintCallback'}   # called from the library (QUILIB)
files = sorted(glob.glob('*.C'))
src = {f: open(f, 'rb').read().decode('latin-1') for f in files}
DEF = re.compile(r'^(?:[A-Za-z_][\w \t\*]*?[ \t\*])?(\w+)[ \t]*\([^;{}]*?\)?[ \t]*(?://[^\n]*)?\r?\n(?:[ \t]*[\w \*,\[\]]+;\r?\n)*\{', re.M)
def funcs(text):
    out = []
    for m in DEF.finditer(text):
        name = m.group(1)
        if name in ('if', 'while', 'for', 'switch', 'main'): continue
        start = m.start()
        end = re.compile(r'^\}[^\n]*\n', re.M).search(text, m.end())
        if not end: continue
        out.append((name, start, end.end()))
    return out
def strip_comments(t):
    """comments and string/character literals replaced by blanks"""
    return re.sub(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'',
                  lambda m: ' ' * 0 + ' ', t, flags=re.S)
def dead():
    res = {}
    allc = {f: strip_comments(t) for f, t in src.items()}
    asm = ' '.join(open(f, 'rb').read().decode('latin-1') for f in glob.glob('*.ASM'))
    for f, t in src.items():
        for name, s, e in funcs(t):
            own = strip_comments(t[s:e])
            total = sum(len(re.findall(r'\b%s\b' % name, c)) for c in allc.values()) + len(re.findall(r'\b%s\b' % name, asm))
            inside = len(re.findall(r'\b%s\b' % name, own))
            if total - inside == 0 and name not in KEEP:
                res[(f, name)] = (s, e)
    return res
if __name__ == '__main__':
    rounds = 0
    while True:
        d = dead()
        if not d: break
        for (f, name), (s, e) in sorted(d.items(), key=lambda kv: -kv[1][0]):
            print('%s: %s' % (f, name))
            if '-x' in sys.argv:
                t = src[f]
                # take the banner comment above, too
                b = t.rfind('\n\n', 0, s)
                head = t[b + 1:s]
                if head.strip().startswith(('//', '/*')) and '*/' in head or head.strip().startswith('//'):
                    s = b + 1
                src[f] = t[:s] + t[e:]
        rounds += 1
        if '-x' not in sys.argv: break
    if '-x' in sys.argv:
        for f, t in src.items(): open(f, 'wb').write(t.encode('latin-1'))
