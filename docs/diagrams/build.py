#!/usr/bin/env python3
"""Gera os diagramas Excalidraw (.excalidraw) e imprime as URLs Kroki para o README.

Uso: python3 docs/diagrams/build.py
"""
import base64
import json
import pathlib
import zlib

HERE = pathlib.Path(__file__).parent
_seed = 1


def _base(kind, x, y, w, h, **kw):
    global _seed
    _seed += 1
    el = {
        "id": f"{kind}-{_seed}", "type": kind, "x": x, "y": y, "width": w, "height": h,
        "angle": 0, "strokeColor": "#1e1e1e", "backgroundColor": "transparent",
        "fillStyle": "hachure", "strokeWidth": 2, "strokeStyle": "solid", "roughness": 1,
        "opacity": 100, "groupIds": [], "frameId": None, "roundness": {"type": 3},
        "seed": _seed, "version": 1, "versionNonce": _seed, "isDeleted": False,
        "boundElements": None, "updated": 1, "link": None, "locked": False,
    }
    el.update(kw)
    return el


def text(x, y, s, size=20, color="#1e1e1e", w=None):
    lines = s.split("\n")
    w = w or max(len(l) for l in lines) * size * 0.55
    h = len(lines) * size * 1.25
    return _base("text", x, y, w, h, text=s, originalText=s, fontSize=size, fontFamily=1,
                 textAlign="center", verticalAlign="middle", baseline=int(size * 0.9),
                 containerId=None, lineHeight=1.25, strokeColor=color, roundness=None)


def box(x, y, w, h, label, bg, size=20, shape="rectangle"):
    r = _base(shape, x, y, w, h, backgroundColor=bg)
    t = text(x, y, label, size, w=w)
    t["y"] = y + (h - t["height"]) / 2
    return [r, t]


def arrow(x1, y1, x2, y2, label=None, dashed=False):
    a = _base("arrow", x1, y1, x2 - x1, y2 - y1, points=[[0, 0], [x2 - x1, y2 - y1]],
              startArrowhead=None, endArrowhead="arrow", roundness={"type": 2},
              strokeStyle="dashed" if dashed else "solid", lastCommittedPoint=None,
              startBinding=None, endBinding=None)
    out = [a]
    if label:
        t = text(0, 0, label, 16, color="#495057")
        t["x"] = (x1 + x2) / 2 - t["width"] / 2
        t["y"] = (y1 + y2) / 2 - t["height"] - 6
        out.append(t)
    return out


def scene(elements):
    return {"type": "excalidraw", "version": 2, "source": "build.py",
            "elements": elements, "appState": {"viewBackgroundColor": "#ffffff", "gridSize": None},
            "files": {}}


def deploy():
    """Da esquerda para a direita: fontes do repo -> tofu apply -> o que fica no servidor."""
    e = []
    e += box(20, 40, 220, 90, "terraform.tfvars\n(nome da rede)", "#ffec99", size=18)
    e += box(20, 190, 220, 90, "scripts/\nwifi_watchdog.sh", "#ffec99", size=18)
    e += box(340, 110, 180, 100, "tofu apply", "#a5d8ff", size=22)
    e += box(620, 0, 260, 90, "build/\nwifi_watchdog_runner.sh", "#b2f2bb", size=18)
    e += box(620, 115, 260, 90, "crontab\n*/5 * * * *", "#b2f2bb", size=18)
    e += box(620, 230, 260, 90, "NetworkManager\nautoconnect-retries=0", "#b2f2bb", size=18)
    e += box(980, 115, 240, 90, "watchdog.log\n(só falhas)", "#e9ecef", size=18)
    e += arrow(240, 85, 340, 140)
    e += arrow(240, 235, 340, 180)
    e += arrow(520, 140, 620, 45, "gera")
    e += arrow(520, 160, 620, 160, "instala")
    e += arrow(520, 180, 620, 275, "ajusta")
    e += arrow(880, 160, 980, 160, "escreve")
    e.append(text(330, 340, "destroy: remove a linha do cron e volta retries=-1", 16, color="#495057"))
    return scene(e)


def escalonamento():
    """Linha do tempo de uma queda, verificada a cada 5 minutos."""
    e = []
    y = 120
    e += box(20, y, 210, 110, "a cada 5 min\nping gateway,\n1.1.1.1, 8.8.8.8", "#a5d8ff", size=17)
    e += box(310, y, 190, 110, "falha 1\n(0 min)\nsó registra", "#fff3bf", size=17)
    e += box(580, y, 210, 110, "falha 2\n(~10 min)\nreconecta a rede", "#ffd8a8", size=17)
    e += box(870, y, 210, 110, "falha 3\n(~15 min)\ndesliga/liga\no rádio Wi-Fi", "#ffc9c9", size=17)
    e += box(1160, y, 210, 110, "a cada +6\n(~30 min)\nrepete o rádio", "#ffc9c9", size=17)
    e += arrow(230, y + 55, 310, y + 55, "sem\nresposta")
    e += arrow(500, y + 55, 580, y + 55)
    e += arrow(790, y + 55, 870, y + 55)
    e += arrow(1080, y + 55, 1160, y + 55)
    e += box(580, 340, 500, 80, "algum host respondeu → zera o contador\ne registra quanto tempo ficou fora", "#b2f2bb", size=17)
    e += arrow(405, y + 110, 600, 340, "voltou", dashed=True)
    e += arrow(1265, y + 110, 1080, 370, "voltou", dashed=True)
    e.append(text(560, 20, "queda rápida (ex.: 03:11 diário) volta antes da falha 2: nenhuma ação", 16, color="#495057"))
    return scene(e)


def kroki_url(kind, source):
    data = base64.urlsafe_b64encode(zlib.compress(source.encode(), 9)).decode()
    return f"https://kroki.io/{kind}/svg/{data}"


if __name__ == "__main__":
    for name, fn in {"deploy": deploy, "escalonamento": escalonamento}.items():
        src = json.dumps(fn(), ensure_ascii=False, indent=1)
        (HERE / f"{name}.excalidraw").write_text(src + "\n")
        print(f"{name}: {kroki_url('excalidraw', src)}")
