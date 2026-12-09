#!/usr/bin/env python3
"""Zamienia metadane skopiowanego motywu Breeze Dark na metadane motywu Zenit."""
import json, os, sys

lnf = sys.argv[1]
js = os.path.join(lnf, "metadata.json")
desk = os.path.join(lnf, "metadata.desktop")
if os.path.exists(js):
    with open(js, encoding="utf-8") as f:
        data = json.load(f)
    kp = data.setdefault("KPlugin", {})
    for k in list(kp):
        if k.startswith("Name") or k.startswith("Description"):
            del kp[k]
    kp["Id"] = "org.zenit.desktop"
    kp["Name"] = "Zenit"
    kp["Description"] = "Domyślny wygląd Zenit OS"
    kp["Authors"] = [{"Name": "Zenit OS"}]
    with open(js, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=4)
if os.path.exists(desk):
    out = []
    with open(desk, encoding="utf-8") as f:
        for line in f:
            key = line.split("=", 1)[0]
            if key.startswith("Name") or key.startswith("Comment"):
                continue
            if key == "X-KDE-PluginInfo-Name":
                line = "X-KDE-PluginInfo-Name=org.zenit.desktop\n"
            out.append(line)
    i = next((n for n, l in enumerate(out) if l.strip() == "[Desktop Entry]"), 0)
    out.insert(i + 1, "Name=Zenit\nComment=Domyślny wygląd Zenit OS\n")
    with open(desk, "w", encoding="utf-8") as f:
        f.writelines(out)
if not os.path.exists(js) and not os.path.exists(desk):
    sys.exit("Brak metadanych motywu w " + lnf)
print("Metadane motywu Zenit gotowe")
