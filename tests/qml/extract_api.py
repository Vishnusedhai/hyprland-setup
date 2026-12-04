#!/usr/bin/env python3
"""Build a JSON API database of Quickshell QML types from its C++ headers."""
import json, os, re, sys
root = sys.argv[1]
out = {}
mods = {}
for dp, dn, fn in os.walk(os.path.join(root, "src")):
    if "module.md" in fn:
        txt = open(os.path.join(dp, "module.md")).read()
        m = re.search(r'name\s*=\s*"([^"]+)"', txt)
        hs = re.findall(r'"([^"]+\.hpp)"', txt.split("-----")[0])
        if m:
            for h in hs:
                mods[os.path.normpath(os.path.join(dp, h))] = m.group(1)

classes = {}
def strip_comments(s):
    s = re.sub(r'//[^\n]*', '', s)
    return re.sub(r'/\*.*?\*/', '', s, flags=re.S)

for dp, dn, fn in os.walk(os.path.join(root, "src")):
    for f in fn:
        if not f.endswith(".hpp"): continue
        p = os.path.normpath(os.path.join(dp, f))
        src = strip_comments(open(p, errors="replace").read())
        mod = mods.get(p)
        # classes
        for m in re.finditer(r'\bclass\s+(\w+)\s*(?:final\s*)?(?::\s*([^{]+))?\{', src):
            name = m.group(1)
            bases = []
            if m.group(2):
                for b in m.group(2).split(","):
                    b = b.strip().replace("public", "").replace("virtual","").strip()
                    b = re.sub(r'<.*', '', b).split("::")[-1].strip()
                    if b: bases.append(b)
            # body by brace matching
            i = m.end(); depth = 1
            while i < len(src) and depth:
                if src[i] == '{': depth += 1
                elif src[i] == '}': depth -= 1
                i += 1
            body = src[m.end():i]
            qmlname = None; singleton = "QML_SINGLETON" in body
            mm = re.search(r'QML_NAMED_ELEMENT\(\s*(\w+)\s*\)', body)
            if mm: qmlname = mm.group(1)
            elif re.search(r'\bQML_ELEMENT\b', body): qmlname = name
            attached = None
            ma = re.search(r'QML_ATTACHED\(\s*(\w+)\s*\)', body)
            if ma: attached = ma.group(1)
            props = re.findall(r'Q_PROPERTY\(\s*(?:[\w:<>\*,\s]+?)\s+\*?\s*(\w+)\s+(?:READ|MEMBER|BINDABLE|WRITE)', body)
            props += re.findall(r'QSDOC_PROPERTY_OVERRIDE\(\s*(?:[\w:<>\*,\s]+?)\s+\*?\s*(\w+)\s+READ', body)
            invok = re.findall(r'Q_INVOKABLE\s+(?:static\s+)?(?:[\w:<>\*&\s,]+?)\s+\*?&?(\w+)\s*\(', body)
            slots = []
            for sm in re.finditer(r'public\s+slots\s*:(.*?)(?=\n\s*(?:public|private|protected|signals)\b|\Z)', body, re.S):
                slots += re.findall(r'(\w+)\s*\(', sm.group(1))
            sigs = []
            for sm in re.finditer(r'\bsignals\s*:(.*?)(?=\n\s*(?:public|private|protected|signals)\b|\Z)', body, re.S):
                sigs += re.findall(r'void\s+(\w+)\s*\(', sm.group(1))
            enums = {}
            for em in re.finditer(r'enum\s+(?:class\s+)?(\w+)\s*(?::\s*\w+\s*)?\{([^}]*)\}', body):
                enums[em.group(1)] = [v.split("=")[0].strip() for v in em.group(2).split(",") if v.strip()]
            classes.setdefault(name, {"bases": bases, "qml": qmlname, "module": mod, "singleton": singleton,
                "props": props, "methods": invok + slots, "signals": sigs, "enums": enums, "attached": attached, "file": p})
        # QML namespaces (enums): namespace X { Q_NAMESPACE; QML_ELEMENT; enum Enum {...} }
        for m in re.finditer(r'namespace\s+(\w+)\s*\{', src):
            i = m.end(); depth = 1
            while i < len(src) and depth:
                if src[i] == '{': depth += 1
                elif src[i] == '}': depth -= 1
                i += 1
            body = src[m.end():i]
            if "Q_NAMESPACE" not in body or "QML_" not in body: continue
            mm = re.search(r'QML_NAMED_ELEMENT\(\s*(\w+)\s*\)', body)
            qn = mm.group(1) if mm else m.group(1)
            vals = []
            for em in re.finditer(r'enum\s+(?:class\s+)?(\w+)\s*(?::\s*[\w:]+\s*)?\{([^}]*)\}', body):
                vals += [v.split("=")[0].strip() for v in em.group(2).split(",") if v.strip()]
            invok = re.findall(r'Q_INVOKABLE\s+(?:[\w:<>\*&\s,]+?)\s+\*?&?(\w+)\s*\(', body)
            classes.setdefault("ns:" + qn, {"bases": [], "qml": qn, "module": mod, "singleton": False, "props": [],
                "methods": invok, "signals": [], "enums": {"_": vals}, "attached": None, "namespace": True, "file": p})
json.dump(classes, open(sys.argv[2], "w"), indent=1)
q = [c for c in classes.values() if c["qml"]]
print(len(classes), "classes,", len(q), "QML-exposed")
