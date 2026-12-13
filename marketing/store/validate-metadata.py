#!/usr/bin/env python3
"""Checks marketing/store/localized-metadata.json against App Store Connect field limits."""
import json, sys, pathlib
path = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).with_name("localized-metadata.json"))
data = json.loads(path.read_text())
EXPECTED = ["zh-Hans","ja","ru","pl","es-ES","it","fr-FR","uk","vi","de-DE","da","sv","no","hi"]
FIELDS = ["name","subtitle","description","keywords","promotionalText","whatsNew"]
LIMITS = {"name": 30, "subtitle": 30, "promotionalText": 170, "description": 4000, "whatsNew": 4000}
ok = True
missing = [l for l in EXPECTED if l not in data]
if missing: ok = False; print("MISSING locales:", missing)
print(f"{'locale':8} {'name':>5} {'sub':>4} {'kwB':>4} {'promo':>5} {'desc':>5} {'new':>4}  status")
for loc, m in data.items():
    errs = [f for f in FIELDS if not m.get(f)]
    for f, lim in LIMITS.items():
        if len(m.get(f, "")) > lim: errs.append(f"{f}>{lim}")
    kw = m.get("keywords", "")
    kwb = len(kw.encode("utf-8"))
    if kwb > 100: errs.append("keywords>100B")
    if any(not t.strip() or t != t.strip() for t in kw.split(",")): errs.append("keywords spacing/empty")
    if "Blob Camera" not in m.get("name", ""): errs.append("name lacks 'Blob Camera'")
    ok &= not errs
    print(f"{loc:8} {len(m['name']):5} {len(m['subtitle']):4} {kwb:4} {len(m['promotionalText']):5} {len(m['description']):5} {len(m['whatsNew']):4}  {'OK' if not errs else 'FAIL ' + ', '.join(errs)}")
print("ALL OK" if ok else "ERRORS FOUND")
sys.exit(0 if ok else 1)
