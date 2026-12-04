#!/usr/bin/env python3
"""Light Lua syntax sanity check: tokenizes, checks bracket balance and block keywords (no real Lua available)."""
import os, re, sys, tempfile
def check(path):
    src = open(path).read(); i = 0; toks = []; line = 1
    while i < len(src):
        c = src[i]
        if c == '\n': line += 1; i += 1; continue
        if src.startswith('--', i):
            m = re.match(r'--\[(=*)\[', src[i:])
            if m:
                end = src.find(']' + m.group(1) + ']', i); line += src[i:end].count('\n'); i = end + len(m.group(1)) + 2
            else:
                j = src.find('\n', i); i = len(src) if j < 0 else j
            continue
        m = re.match(r'\[(=*)\[', src[i:])
        if m:
            end = src.find(']' + m.group(1) + ']', i); line += src[i:end].count('\n'); i = end + len(m.group(1)) + 2; toks.append(('str', line)); continue
        if c in '"\'':
            j = i + 1
            while j < len(src) and src[j] != c:
                if src[j] == '\\': j += 1
                if src[j] == '\n': return f"{path}:{line}: unterminated string"
                j += 1
            i = j + 1; toks.append(('str', line)); continue
        m = re.match(r'[A-Za-z_]\w*', src[i:])
        if m: toks.append((m.group(0), line)); i += len(m.group(0)); continue
        toks.append((c, line)); i += 1
    stack = []
    pairs = {')': '(', ']': '[', '}': '{'}
    prev = None
    for t, ln in toks:
        if t in '([{': stack.append((t, ln))
        elif t in ')]}':
            if not stack or stack[-1][0] != pairs[t]: return f"{path}:{ln}: unbalanced {t} (open {stack[-1] if stack else None})"
            stack.pop()
        elif t in ('function', 'if', 'do'):
            if t == 'do' and prev == 'while_for': prev = None; continue
            stack.append((t, ln))
        elif t in ('for', 'while'): stack.append((t, ln)); prev = None
        elif t == 'repeat': stack.append((t, ln))
        elif t == 'until':
            if not stack or stack[-1][0] != 'repeat': return f"{path}:{ln}: bad until"
            stack.pop()
        elif t == 'end':
            if not stack or stack[-1][0] not in ('function', 'if', 'for', 'while', 'do'): return f"{path}:{ln}: stray end (top {stack[-1] if stack else None})"
            stack.pop()
        if t == 'do' and stack and stack[-1][0] in ('for', 'while') and False: pass
    # for/while consume their "do"
    return f"{path}: unclosed {stack[-1]}" if stack else None
def fix_loops(path):
    pass
bad = 0
for p in sys.argv[1:]:
    # treat "for ... do" / "while ... do" as one block: drop the 'do' that follows for/while
    r = None
    src = open(p).read()
    src2 = re.sub(r'\b(for|while)\b(.*?)\bdo\b', lambda m: m.group(1) + m.group(2), src, flags=re.S)
    fd, tmp = tempfile.mkstemp(suffix='.lua'); os.write(fd, src2.encode()); os.close(fd)
    r = check(tmp); os.unlink(tmp)
    if r: print(p, '→', r.replace(tmp, '')); bad += 1
    else: print('ok', p)
sys.exit(1 if bad else 0)
