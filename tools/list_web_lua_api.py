#!/usr/bin/env python3
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB_DIR = ROOT / "source_html5" / "psychlua"
NATIVE_DIR = ROOT / "source" / "funkin" / "psychlua"
OUT = ROOT / "docs" / "LUA_HTML5_API.md"

REGISTER = re.compile(r'vm\.register\(\s*"([A-Za-z0-9_]+)"')
REGISTER_PREFIX = re.compile(r'vm\.register\(\s*"([A-Za-z0-9_]+)"\s*\+')
NATIVE = re.compile(r'(?:Lua_helper\.add_callback|set_callback|addCallback)\(\s*(?:lua\s*,\s*)?"([A-Za-z0-9_]+)"')

TITLES = {
    "WebLua": "Núcleo",
    "WebLuaSprites": "Sprites",
    "WebLuaText": "Texto",
    "WebLuaTweens": "Tweens e timers",
    "WebLuaCamera": "Câmera e eventos",
    "WebLuaInput": "Input e áudio",
    "WebLuaSonic": "Sonic / Opções / Stats / Log",
}

def collect_web():
    """Retorna {módulo: [funções]}. Os loops `doTween` + X/Y/Angle/Alpha são expandidos à mão."""
    result = {}
    for path in sorted(WEB_DIR.glob("WebLua*.hx")):
        text = path.read_text(encoding="utf-8")
        names = REGISTER.findall(text)
        if path.stem == "WebLuaTweens":
            names = [n for n in names if n != "doTween"]
            names += ["doTween" + p for p in ("X", "Y", "Angle", "Alpha")]
        if names:
            result[path.stem] = sorted(set(names))
    return result

def collect_native():
    names = set()
    for path in NATIVE_DIR.glob("*.hx"):
        names.update(NATIVE.findall(path.read_text(encoding="utf-8", errors="ignore")))
    return names

def render(web):
    total = sum(len(v) for v in web.values())
    lines = [
        "# API Lua para HTML5 (gerado)",
        "",
        "Gerado por `tools/list_web_lua_api.py`. Não edite à mão.",
        "",
        f"Total: **{total}** funções.",
        "",
    ]
    for mod, names in web.items():
        lines.append(f"## {TITLES.get(mod, mod)} (`{mod}.hx`, {len(names)})")
        lines.append("")
        lines.append(", ".join(f"`{n}`" for n in names))
        lines.append("")
    return "\n".join(lines)

def main():
    web = collect_web()
    if "--compare" in sys.argv:
        have = {n for names in web.values() for n in names}
        missing = sorted(collect_native() - have)
        print(f"{len(missing)} funções do desktop ainda sem versão HTML5:")
        for n in missing:
            print("  " + n)
        return 0

    text = render(web)
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("docs/LUA_HTML5_API.md está desatualizado. Rode: python3 tools/list_web_lua_api.py")
            return 1
        print("ok")
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    print(f"escrito {OUT} ({sum(len(v) for v in web.values())} funções)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
