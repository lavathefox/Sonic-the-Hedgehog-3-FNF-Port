#!/usr/bin/env python3
import sys
p = sys.argv[1] if len(sys.argv) > 1 else "source/gens/GensFrame.hx"
s = open(p, encoding="utf-8").read()

old1 = "\t\tFlxG.drawFramerate = Std.int(Math.min(draw, FlxG.updateFramerate));\n\t\tFlxG.updateFramerate = upd;\n\t\tFlxG.drawFramerate = draw;\n"
new1 = "\t\tFlxG.updateFramerate = upd;\n\t\tFlxG.drawFramerate = draw;\n"

old2 = """		var fa = File.read(a, true);
		var fb = File.read(b, true);
		var ba = Bytes.alloc(n);
		var bb = Bytes.alloc(n);
		var la = fa.readBytes(ba, 0, n);
		var lb = fb.readBytes(bb, 0, n);
		fa.close();
		fb.close();
		return la == lb && ba.compare(bb) == 0;
"""
new2 = """		var fa = File.read(a, true);
		var fb:sys.io.FileInput = null;
		var ok = false;
		try
		{
			fb = File.read(b, true);
			var ba = Bytes.alloc(n);
			var bb = Bytes.alloc(n);
			var la = fa.readBytes(ba, 0, n);
			var lb = fb.readBytes(bb, 0, n);
			ok = la == lb && ba.compare(bb) == 0;
		}
		catch (e:Dynamic) {}
		fa.close();
		if (fb != null) fb.close();
		return ok;
"""
for name, o, n in (("applyFps", old1, new1), ("sameHead", old2, new2)):
    if o not in s:
        sys.exit("snippet '%s' not found (file changed?)" % name)
    s = s.replace(o, n, 1)
open(p, "w", encoding="utf-8").write(s)
print("ok: 2 fixes applied to", p)
