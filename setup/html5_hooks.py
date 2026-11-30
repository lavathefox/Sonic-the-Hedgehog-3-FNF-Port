#!/usr/bin/env python3
import sys
from pathlib import Path

target = Path(sys.argv[1] if len(sys.argv) > 1 else "source/funkin/states/PlayState.hx")
marker = "[html5-lua]"

edits = [
    (
        "callOnLuas",
        "callOnLuas(funcToCall:String, args:Array<Dynamic> = null, ignoreStops = false, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {\n"
        "\t\tvar returnVal:Dynamic = LuaUtils.Function_Continue;\n",
        "callOnLuas(funcToCall:String, args:Array<Dynamic> = null, ignoreStops = false, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {\n"
        "\t\tvar returnVal:Dynamic = LuaUtils.Function_Continue;\n"
        "\t\t#if html5 // [html5-lua]\n"
        "\t\tif (psychlua.WebLua.available())\n"
        "\t\t\treturn psychlua.WebLua.callAll(funcToCall, args, ignoreStops);\n"
        "\t\t#end\n",
    ),
    (
        "setOnLuas",
        "\tpublic function setOnLuas(variable:String, arg:Dynamic, exclusions:Array<String> = null) {\n",
        "\tpublic function setOnLuas(variable:String, arg:Dynamic, exclusions:Array<String> = null) {\n"
        "\t\t#if html5 // [html5-lua]\n"
        "\t\tpsychlua.WebLua.setOnAll(variable, arg);\n"
        "\t\t#end\n",
    ),
    (
        "load scripts",
        "\t\tnoteTypes = null;\n\t\teventsPushed = null;\n",
        "\t\t#if html5 // [html5-lua]\n"
        "\t\tpsychlua.WebLua.loadGameScripts(songName, curStage, noteTypes, eventsPushed);\n"
        "\t\t#end\n"
        "\t\tnoteTypes = null;\n\t\teventsPushed = null;\n",
    ),
    (
        "destroy",
        "\toverride function destroy() {\n",
        "\toverride function destroy() {\n"
        "\t\t#if html5 // [html5-lua]\n"
        "\t\tpsychlua.WebLua.callAll('onDestroy');\n"
        "\t\tpsychlua.WebLua.closeAll();\n"
        "\t\t#end\n",
    ),
]

if not target.is_file():
    sys.exit("html5_hooks: " + str(target) + " not found")

text = target.read_text(encoding="utf-8", newline="")

if marker in text:
    print("html5_hooks: " + target.name + " is already patched")
    sys.exit(0)

if "\r\n" in text:
    sys.exit("html5_hooks: " + target.name + " uses CRLF line endings, fix the anchors first")

for name, old, new in edits:
    n = text.count(old)
    if n != 1:
        sys.exit("html5_hooks: anchor '" + name + "' matched " + str(n) + " times in " + target.name + " (expected 1)")
    text = text.replace(old, new)

target.write_text(text, encoding="utf-8", newline="")
print("html5_hooks: patched " + target.name + " (" + str(len(edits)) + " hooks)")
