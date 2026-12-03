package states.editors.sonic;

import flash.net.FileFilter;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import haxe.Json;
import haxe.Timer;
import haxe.io.Path;
import openfl.geom.Rectangle;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
#if sys
import sys.FileSystem;
import sys.io.File;
#end
import states.editors.content.FileDialogHandler;
import states.editors.content.Prompt;

typedef CamKey =
{
	var t:Float;
	var x:Float;
	var y:Float;
	var zoom:Float;
	var angle:Float;
	var ease:String;
	var focus:String;
}

typedef CamSection =
{
	var start:Float;
	var end:Float;
	var mustHit:Bool;
	var gf:Bool;
	var bpm:Float;
	var alt:Bool;
}

typedef RawNote =
{
	var t:Float;
	var lane:Int;
	var len:Float;
	var ntype:String;
	var sec:Int;
}

typedef NoteMark =
{
	var t:Float;
	var who:Int;
	var len:Float;
}

typedef NoteEv =
{
	var t:Float;
	var who:Int;
	var anim:String;
	var end:Float;
	var tick:Bool;
}

typedef CharAnim =
{
	var name:String;
	var fps:Float;
	var loop:Bool;
	var ox:Float;
	var oy:Float;
	var frames:Int;
}

typedef CharRt =
{
	var key:String;
	var spr:FlxSprite;
	var anims:Map<String, CharAnim>;
	var singDur:Float;
	var danceIdle:Bool;
	var first:String;
	var evs:Array<NoteEv>;
	var curName:String;
	var curFrame:Int;
}

typedef CharPose =
{
	var name:String;
	var frame:Int;
}

typedef LayerOp =
{
	var tag:String;
	var group:String;
	var delta:Int;
}

typedef LuaEv =
{
	var pos:Int;
	var kind:Int;
	var tag:String;
	var front:Bool;
	var group:String;
	var delta:Int;
	var image:String;
	var x:Float;
	var y:Float;
}

typedef LuaWrapper =
{
	var name:String;
	var params:Array<String>;
	var tag:String;
	var image:String;
	var x:String;
	var y:String;
	var add:Bool;
	var front:String;
}

typedef LSprite =
{
	var tag:String;
	var spr:FlxSprite;
	var blank:Bool;
	var made:Bool;
}

typedef CamMenuItem =
{
	var label:String;
	var cb:Void->Void;
}

typedef CamValue =
{
	var x:Float;
	var y:Float;
	var zoom:Float;
	var angle:Float;
}

class CameraEditorState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	static inline var PX:Int = 20;
	static inline var PY:Int = 34;
	static inline var PW:Int = 640;
	static inline var PH:Int = 360;

	static inline var TLX:Int = 20;
	static inline var TLY:Int = 404;
	static inline var RULER_H:Int = 22;
	static inline var SEC_Y:Int = 22;
	static inline var SEC_H:Int = 20;
	static inline var NOTE_Y:Int = 44;
	static inline var NOTE_H:Int = 24;
	static inline var KEY_Y:Int = 70;
	static inline var KEY_H:Int = 34;
	static inline var CURVE_Y:Int = 106;
	static inline var CURVE_H:Int = 38;
	static inline var TL_H:Int = 258;

	static inline var MENU_W:Int = 80;
	static inline var DROP_W:Int = 270;

	static final EASES:Array<String> = [
		'linear', 'quadIn', 'quadOut', 'quadInOut', 'cubeIn', 'cubeOut', 'cubeInOut', 'sineIn', 'sineOut', 'sineInOut', 'expoOut', 'backOut', 'elasticOut',
		'bounceOut', 'CUT'
	];
	static final FOCUS:Array<String> = ['free', 'bf', 'dad', 'gf'];
	static final LANES:Array<String> = ['Cam X', 'Cam Y', 'Zoom', 'Angle'];
	static final NOTE_COL:Array<Int> = [0xFF00C8FF, 0xFFFF4060, 0xFFFFD800];
	static final NOTE_DIM:Array<Int> = [0xFF006A88, 0xFF8A2036, 0xFF8A7500];
	static final SING_DIRS:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];
	static final CHAR_KEYS:Array<String> = ['BF', 'DAD', 'GF'];

	static inline var NO_CHART_TEXT:String = 'No chart loaded.\nUse "Open Chart..." to load a Psych .json chart.';

	var bfPos:Array<Float> = [880, 400];
	var dadPos:Array<Float> = [360, 400];
	var gfPos:Array<Float> = [620, 330];
	var defView:CamValue = {x: 640, y: 360, zoom: 1, angle: 0};
	var stageZoom:Float = 1;
	var worldGrid:FlxSprite;
	var worldLayer:FlxGroup;
	var charGroups:Map<String, FlxGroup> = new Map();
	var fallbackBox:Map<String, FlxSprite> = new Map();
	var fallbackLabel:Map<String, FlxText> = new Map();
	var stageObjs:Array<FlxSprite> = [];
	var realChars:Array<FlxSprite> = [];
	var charRt:Map<String, CharRt> = new Map();
	var luaTags:Map<String, FlxSprite> = new Map();
	var luaConsts:Map<String, String> = new Map();
	var rawNotes:Array<RawNote> = [];
	var noteMarks:Array<NoteMark> = [];
	var charAnims:Bool = true;
	var snapBeats:Bool = false;

	var luaEngine:CLEngine;
	var luaLive:Bool = true;
	var luaRun:Bool = false;
	var luaRuntime:Bool = false;
	var lSprites:Map<String, LSprite> = new Map();
	var lMem:Array<FlxBasic> = [];
	var lFront:Array<FlxBasic> = [];
	var lRoot:String = null;
	var luaLog:Array<String> = [];
	var luaInfo:String = '';

	var keys:Array<CamKey> = [];
	var sel:Int = -1;
	var unsaved:Bool = false;
	var askEnabled:Bool = true;
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];

	var chartName:String = '';
	var stageName:String = '-';
	var p1Name:String = '-';
	var p2Name:String = '-';
	var gfName:String = '-';
	var bpm:Float = 100;
	var sections:Array<CamSection> = [];
	var beats:Array<Float> = [];
	var songLen:Float = 120;

	var inst:FlxSound;
	var voices:FlxSound;
	var playing:Bool = false;
	var curTime:Float = 0;
	var speed:Float = 1;

	var viewCam:FlxCamera;
	var overlayCam:FlxCamera;
	var hud:FlxText;
	var safeFrame:FlxSprite;
	var statusText:FlxText;
	var timeText:FlxText;

	var tl:FlxSprite;
	var tlBmp:openfl.display.BitmapData;
	var head:FlxSprite;
	var rc:Rectangle = new Rectangle();
	var rulerLabels:Array<FlxText> = [];
	var laneLabels:Array<FlxText> = [];
	var tlW:Int = 1240;
	var tlOff:Float = 0;
	var tlPps:Float = 80;
	var tlDirty:Bool = true;

	var showBeats:Bool = true;
	var showSections:Bool = true;
	var showSafe:Bool = true;
	var followHead:Bool = true;

	var fileDialog:FileDialogHandler;
	var uiBox:PsychUIBox;
	var transportGroup:FlxGroup;
	var stTime:PsychUINumericStepper;
	var stX:PsychUINumericStepper;
	var stY:PsychUINumericStepper;
	var stZoom:PsychUINumericStepper;
	var stAngle:PsychUINumericStepper;
	var ddEase:PsychUIDropDownMenu;
	var ddFocus:PsychUIDropDownMenu;
	var chartInfo:FlxText;
	var loading:Bool = false;

	var menuNames:Array<String> = ['File', 'Edit', 'View', 'Playback', 'Help'];
	var menuX:Array<Float> = [];
	var openMenu:Int = -1;
	var dropItems:Array<CamMenuItem> = [];
	var dropGroup:FlxGroup;
	var dropHL:FlxSprite;
	var menuHL:FlxSprite;

	var popup:FlxGroup;
	var popupMsg:FlxText;
	var modal:Bool = false;
	var popupClosing:Bool = false;

	var dragKey:Int = -1;
	var dragGrab:Float = 0;
	var dragMoved:Bool = false;
	var scrubbing:Bool = false;
	var panning:Bool = false;
	var panMoved:Bool = false;
	var lastClick:Float = 0;
	var pending:Bool = false;
	var pendingReason:String = '';
	var commitTimer:Float = 0;
	var editSnapped:Bool = false;

	override function create()
	{
		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Camera Editor', null);
		#end

		initPsychCamera();

		tlW = FlxG.width - 40;

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF1A1A26);
		bg.scrollFactor.set();
		add(bg);

		var border:FlxSprite = new FlxSprite(PX - 4, PY - 4).makeGraphic(PW + 8, PH + 8, 0xFF000000);
		add(border);

		viewCam = new FlxCamera(PX, PY, PW, PH);
		viewCam.bgColor = 0xFF000000;
		FlxG.cameras.add(viewCam, false);

		overlayCam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		overlayCam.bgColor = 0x00000000;
		FlxG.cameras.add(overlayCam, false);

		buildWorld();
		buildOverlayHud();
		buildTimeline();
		buildTransport();
		buildInspector();

		fileDialog = new FileDialogHandler();
		add(fileDialog);

		statusText = new FlxText(20, FlxG.height - 24, FlxG.width - 40, '', 14);
		statusText.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		add(statusText);
		setStatus('Open a Psych chart: File > Open Chart  |  SPACE play  |  K add keyframe  |  drag the video to move the camera');

		buildMenuBar();
		buildPopup();

		FlxG.mouse.visible = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();

		refreshAll();
		super.create();
	}

	function ov<T:FlxBasic>(o:T):T
	{
		o.cameras = [overlayCam];
		add(o);
		return o;
	}

	function buildWorld()
	{
		worldGrid = new FlxSprite().makeGraphic(1200, 700, 0xFF1B2236, true);
		var bm = worldGrid.pixels;
		var gx:Int = 0;
		while (gx < 1200)
		{
			rc.setTo(gx, 0, 1, 700);
			bm.fillRect(rc, 0xFF242E4A);
			gx += 80;
		}
		var gy:Int = 0;
		while (gy < 700)
		{
			rc.setTo(0, gy, 1200, 1);
			bm.fillRect(rc, 0xFF242E4A);
			gy += 80;
		}
		rc.setTo(0, 430, 1200, 270);
		bm.fillRect(rc, 0xFF2E2A40);
		worldGrid.dirty = true;
		worldGrid.scale.set(2, 2);
		worldGrid.updateHitbox();
		worldGrid.setPosition(-560, -340);
		worldGrid.antialiasing = false;
		worldGrid.cameras = [viewCam];
		add(worldGrid);

		worldLayer = new FlxGroup();
		add(worldLayer);

		makeChar('GF', gfPos, 0xFFFFD800);
		makeChar('DAD', dadPos, 0xFFFF4060);
		makeChar('BF', bfPos, 0xFF00C8FF);
		for (n in ['GF', 'DAD', 'BF'])
			worldLayer.add(charGroups.get(n));
	}

	function makeChar(name:String, pos:Array<Float>, color:Int)
	{
		var w:Int = name == 'GF' ? 110 : 130;
		var h:Int = name == 'GF' ? 190 : 220;
		var box:FlxSprite = new FlxSprite(pos[0] - w / 2, pos[1] - h / 2).makeGraphic(w, h, color, true);
		box.alpha = 0.85;
		box.cameras = [viewCam];

		var label:FlxText = new FlxText(pos[0] - 60, pos[1] - 12, 120, name, 24);
		label.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.BLACK, CENTER);
		label.cameras = [viewCam];

		var grp:FlxGroup = new FlxGroup();
		grp.add(box);
		grp.add(label);
		charGroups.set(name, grp);
		fallbackBox.set(name, box);
		fallbackLabel.set(name, label);
		charRt.set(name, newRt(name));
	}

	function newRt(key:String):CharRt
	{
		return {
			key: key,
			spr: null,
			anims: new Map(),
			singDur: 4,
			danceIdle: false,
			first: 'idle',
			evs: [],
			curName: null,
			curFrame: -1
		};
	}

	function placeFallback(name:String, pos:Array<Float>)
	{
		var box:FlxSprite = fallbackBox.get(name);
		var label:FlxText = fallbackLabel.get(name);
		box.setPosition(pos[0] - box.width / 2, pos[1] - box.height / 2);
		label.setPosition(pos[0] - 60, pos[1] - 12);
	}

	function setBasePos(name:String, mid:Array<Float>)
	{
		switch (name)
		{
			case 'BF': bfPos = mid;
			case 'DAD': dadPos = mid;
			default: gfPos = mid;
		}
	}

	function clearStage()
	{
		worldLayer.clear();
		for (o in stageObjs)
			o.destroy();
		stageObjs = [];
		for (c in realChars)
		{
			for (g in charGroups)
				g.remove(c, true);
			c.destroy();
		}
		realChars = [];
		luaTags = new Map();
		luaEngine = null;
		luaRun = false;
		luaRuntime = false;
		lSprites = new Map();
		lMem = [];
		lFront = [];
		luaInfo = '';

		bfPos = [880, 400];
		dadPos = [360, 400];
		gfPos = [620, 330];
		for (n in ['GF', 'DAD', 'BF'])
		{
			fallbackBox.get(n).visible = true;
			fallbackBox.get(n).alpha = 0.85;
			fallbackLabel.get(n).visible = true;
			fallbackLabel.get(n).text = n;
			charGroups.get(n).visible = true;
			charRt.set(n, newRt(n));
		}
		placeFallback('GF', gfPos);
		placeFallback('DAD', dadPos);
		placeFallback('BF', bfPos);

		stageZoom = 1;
		defView = {x: 640, y: 360, zoom: 1, angle: 0};
		worldGrid.visible = true;
		for (n in ['GF', 'DAD', 'BF'])
			worldLayer.add(charGroups.get(n));
	}

	function findModRoot(path:String):String
	{
		#if sys
		if (path == null) return null;
		var dir:String = Path.directory(path.split('\\').join('/'));
		for (i in 0...8)
		{
			if (dir == '') break;
			if (FileSystem.exists(dir + '/stages') && FileSystem.isDirectory(dir + '/stages')) return dir;
			var up:String = Path.directory(dir);
			if (up == dir) break;
			dir = up;
		}
		#end
		return null;
	}

	function makeStageSprite(root:String, image:String, x:Float, y:Float):FlxSprite
	{
		#if sys
		var png:String = root + '/images/' + image + '.png';
		if (!FileSystem.exists(png)) return null;
		try
		{
			var gr:FlxGraphic = FlxG.bitmap.get(png);
			if (gr == null) gr = FlxGraphic.fromBitmapData(openfl.display.BitmapData.fromFile(png), false, png);
			var spr:FlxSprite = new FlxSprite(x, y);
			var xml:String = root + '/images/' + image + '.xml';
			if (FileSystem.exists(xml)) spr.frames = FlxAtlasFrames.fromSparrow(gr, File.getContent(xml));
			else spr.loadGraphic(gr);
			spr.cameras = [viewCam];
			return spr;
		}
		catch (e:Dynamic) {}
		#end
		return null;
	}

	function readPair(d:Dynamic, field:String, def:Array<Float>):Array<Float>
	{
		if (d == null) return def;
		var v:Array<Dynamic> = Reflect.field(d, field);
		if (v == null || v.length < 2) return def;
		return [nz(v[0], def[0]), nz(v[1], def[1])];
	}

	function loadCharSprite(root:String, name:String, base:Array<Float>, isPlayer:Bool, rt:CharRt):FlxSprite
	{
		#if sys
		if (name == null || name == '-') return null;
		var jp:String = root + '/characters/' + name + '.json';
		if (!FileSystem.exists(jp)) return null;
		try
		{
			var j:Dynamic = Json.parse(File.getContent(jp));
			var spr:FlxSprite = makeStageSprite(root, Std.string(j.image), 0, 0);
			if (spr == null) return null;
			rt.spr = spr;

			var sc:Float = nz(j.scale, 1);
			spr.scale.set(sc, sc);
			spr.updateHitbox();
			rt.singDur = nz(j.sing_duration, 4);

			var anims:Array<Dynamic> = j.animations == null ? [] : j.animations;
			var gotFirst:Bool = false;
			for (a in anims)
			{
				if (a.anim == null || a.name == null) continue;
				var an:String = Std.string(a.anim);
				var pre:String = Std.string(a.name);
				var fps:Float = nz(a.fps, 24);
				var lp:Bool = a.loop == true;
				var idx:Array<Dynamic> = a.indices;
				if (idx != null && idx.length > 0)
				{
					var ids:Array<Int> = [];
					for (v in idx)
						ids.push(Std.int(nz(v, 0)));
					spr.animation.addByIndices(an, pre, ids, '', fps, lp);
				}
				else
					spr.animation.addByPrefix(an, pre, fps, lp);

				var fa = spr.animation.getByName(an);
				if (fa == null || fa.numFrames <= 0) continue;
				var off:Array<Dynamic> = a.offsets;
				rt.anims.set(an, {
					name: an,
					fps: fps,
					loop: lp,
					ox: off != null && off.length >= 2 ? nz(off[0], 0) : 0,
					oy: off != null && off.length >= 2 ? nz(off[1], 0) : 0,
					frames: fa.numFrames
				});
				if (!gotFirst)
				{
					rt.first = an;
					gotFirst = true;
				}
			}
			rt.danceIdle = rt.anims.exists('danceLeft') && rt.anims.exists('danceRight');
			setPose(rt, restName(rt), 0);

			var flip:Bool = j.flip_x == true;
			spr.flipX = isPlayer ? !flip : flip;

			var pa:Array<Dynamic> = j.position;
			var ox:Float = pa != null && pa.length >= 2 ? nz(pa[0], 0) : 0;
			var oy:Float = pa != null && pa.length >= 2 ? nz(pa[1], 0) : 0;
			spr.setPosition(base[0] + ox, base[1] + oy);
			return spr;
		}
		catch (e:Dynamic)
		{
			rt.spr = null;
		}
		#end
		return null;
	}

	function applyChar(name:String, spr:FlxSprite, base:Array<Float>)
	{
		var box:FlxSprite = fallbackBox.get(name);
		var label:FlxText = fallbackLabel.get(name);
		charRt.get(name).spr = spr;
		if (spr != null)
		{
			box.visible = false;
			label.visible = false;
			charGroups.get(name).add(spr);
			realChars.push(spr);
			var m = spr.getMidpoint();
			setBasePos(name, [m.x, m.y]);
			m.put();
		}
		else
		{
			box.setPosition(base[0], base[1]);
			label.setPosition(base[0] + box.width / 2 - 60, base[1] + box.height / 2 - 12);
			setBasePos(name, [base[0] + box.width / 2, base[1] + box.height / 2]);
		}
	}

	function jsonObjectSprite(root:String, o:Dynamic):FlxSprite
	{
		if (o.image == null) return null;
		var s:FlxSprite = makeStageSprite(root, Std.string(o.image), nz(o.x, 0), nz(o.y, 0));
		if (s == null) return null;

		var sc:Array<Dynamic> = o.scale;
		if (sc != null && sc.length >= 2)
		{
			s.scale.set(nz(sc[0], 1), nz(sc[1], 1));
			s.updateHitbox();
		}
		s.flipX = o.flipX == true;
		s.flipY = o.flipY == true;
		s.angle = nz(o.angle, 0);
		s.alpha = nz(o.alpha, 1);
		s.antialiasing = o.antialiasing != false;
		var scr:Array<Dynamic> = o.scroll;
		if (scr != null && scr.length >= 2) s.scrollFactor.set(nz(scr[0], 1), nz(scr[1], 1));
		if (o.color != null)
		{
			var c:Null<Int> = Std.parseInt('0x' + Std.string(o.color));
			if (c != null) s.color = 0xFF000000 | c;
		}
		stageObjs.push(s);
		return s;
	}

	function eachMatch(re:EReg, text:String, fn:EReg->Void)
	{
		var pos:Int = 0;
		while (re.matchSub(text, pos))
		{
			var mp = re.matchedPos();
			pos = mp.pos + mp.len;
			fn(re);
		}
	}

	function stripLuaComments(s:String):String
	{
		var out:StringBuf = new StringBuf();
		var i:Int = 0;
		var q:String = '';
		while (i < s.length)
		{
			var c:String = s.charAt(i);
			if (q != '')
			{
				out.add(c);
				if (c == '\\' && i + 1 < s.length)
				{
					out.add(s.charAt(i + 1));
					i++;
				}
				else if (c == q) q = '';
				i++;
				continue;
			}
			if (c == "'" || c == '"')
			{
				q = c;
				out.add(c);
				i++;
				continue;
			}
			if (c == '-' && s.charAt(i + 1) == '-')
			{
				if (s.substr(i + 2, 2) == '[[')
				{
					var e:Int = s.indexOf(']]', i + 4);
					i = e < 0 ? s.length : e + 2;
				}
				else
				{
					while (i < s.length && s.charAt(i) != '\n')
						i++;
				}
				continue;
			}
			out.add(c);
			i++;
		}
		return out.toString();
	}

	function splitArgs(text:String, start:Int):Array<String>
	{
		var out:Array<String> = [];
		var depth:Int = 0;
		var q:String = '';
		var cur:StringBuf = new StringBuf();
		var i:Int = start;
		while (i < text.length)
		{
			var c:String = text.charAt(i);
			if (q != '')
			{
				cur.add(c);
				if (c == q) q = '';
			}
			else if (c == "'" || c == '"')
			{
				q = c;
				cur.add(c);
			}
			else if (c == '(' || c == '{' || c == '[')
			{
				depth++;
				cur.add(c);
			}
			else if (c == ')' || c == '}' || c == ']')
			{
				if (depth == 0)
				{
					var last:String = StringTools.trim(cur.toString());
					if (last != '' || out.length > 0) out.push(last);
					return out;
				}
				depth--;
				cur.add(c);
			}
			else if (c == ',' && depth == 0)
			{
				out.push(StringTools.trim(cur.toString()));
				cur = new StringBuf();
			}
			else
				cur.add(c);
			i++;
		}
		return out;
	}

	function isQuoted(s:String):Bool
	{
		var e:String = StringTools.trim(s);
		return e.length >= 2 && (e.charAt(0) == "'" || e.charAt(0) == '"') && e.charAt(e.length - 1) == e.charAt(0);
	}

	function strVal(expr:String, env:Map<String, String>):String
	{
		var e:String = StringTools.trim(expr);
		if (env != null && env.exists(e)) return strVal(env.get(e), null);
		if (luaConsts.exists(e)) return strVal(luaConsts.get(e), null);
		if (isQuoted(e)) return e.substr(1, e.length - 2);
		return e;
	}

	function numVal(expr:String, env:Map<String, String>, def:Float):Float
		return nz(strVal(expr, env), def);

	function boolVal(expr:String, env:Map<String, String>):Bool
	{
		var e:String = StringTools.trim(expr);
		var eq:EReg = ~/^(\w+)\s*==\s*true$/;
		if (eq.match(e)) return strVal(eq.matched(1), env) == 'true';
		var ne:EReg = ~/^(\w+)\s*~=\s*false$/;
		if (ne.match(e)) return strVal(ne.matched(1), env) != 'false';
		return strVal(e, env) == 'true';
	}

	function layerRef(name:String):FlxBasic
	{
		switch (name)
		{
			case 'dadGroup', 'dad':
				return charGroups.get('DAD');
			case 'boyfriendGroup', 'boyfriend':
				return charGroups.get('BF');
			case 'gfGroup', 'gf':
				return charGroups.get('GF');
			default:
				return luaTags.get(name);
		}
	}

	function layerName(o:FlxBasic):String
	{
		for (k in charGroups.keys())
			if (charGroups.get(k) == o) return k;
		for (k in luaTags.keys())
			if (luaTags.get(k) == o) return k;
		return '?';
	}

	function trimList(l:Array<String>):String
	{
		if (l.length <= 12) return l.join(' > ');
		return l.slice(0, 12).join(' > ') + ' > ... (+' + (l.length - 12) + ')';
	}

	function layerReport(mem:Array<FlxBasic>, fg:Array<FlxBasic>):String
	{
		var s:String = 'Layers: ' + trimList([for (o in mem) layerName(o)]);
		if (fg.length > 0) s += '\nFront: ' + trimList([for (o in fg) layerName(o)]);
		return s;
	}

	function mkEv(pos:Int, kind:Int, tag:String):LuaEv
	{
		return {
			pos: pos,
			kind: kind,
			tag: tag,
			front: false,
			group: '',
			delta: 0,
			image: '',
			x: 0,
			y: 0
		};
	}

	function parseStageLua(root:String, lua:String, back:Array<FlxBasic>, front:Array<FlxBasic>, ops:Array<LayerOp>):Int
	{
		var cut:Int = lua.length;
		var from:Int = Std.int(Math.max(0, lua.indexOf('function onCreate')));
		for (m in [
			'function onStepHit', 'function onBeatHit', 'function onSectionHit', 'function onUpdate', 'function onEvent', 'function onTimerCompleted',
			'function onTweenCompleted'
		])
		{
			var i:Int = lua.indexOf(m, from);
			if (i >= 0 && i < cut) cut = i;
		}
		var text:String = stripLuaComments(lua.substr(0, cut).split('\r').join(''));

		luaConsts = new Map();
		eachMatch(new EReg("^[ \\t]*(?:local[ \\t]+)?(\\w+)[ \\t]*=[ \\t]*(-?[0-9.]+|'[^']*'|\"[^\"]*\"|true|false)[ \\t]*$", 'm'), text,
			function(r:EReg) luaConsts.set(r.matched(1), r.matched(2)));

		var wrappers:Map<String, LuaWrapper> = new Map();
		eachMatch(new EReg("function[ \\t]+(\\w+)[ \\t]*\\(([^)]*)\\)", ''), text, function(r:EReg)
		{
			var fname:String = r.matched(1);
			if (~/^on[A-Z]/.match(fname)) return;
			var params:Array<String> = [for (p in r.matched(2).split(',')) StringTools.trim(p)];
			var mp = r.matchedPos();
			var bodyStart:Int = mp.pos + mp.len;
			var bodyEnd:Int = text.indexOf('\nend', bodyStart);
			if (bodyEnd < 0) bodyEnd = text.length;
			var body:String = text.substring(bodyStart, bodyEnd);

			var kwA:String = 'makeAnimatedLuaSprite(';
			var kwB:String = 'makeLuaSprite(';
			var ia:Int = body.indexOf(kwA);
			var ib:Int = body.indexOf(kwB);
			var mk:Array<String> = null;
			if (ia >= 0 && (ib < 0 || ia < ib)) mk = splitArgs(body, ia + kwA.length);
			else if (ib >= 0) mk = splitArgs(body, ib + kwB.length);
			if (mk == null || mk.length < 2) return;

			var kwC:String = 'addLuaSprite(';
			var ic:Int = body.indexOf(kwC);
			var ad:Array<String> = ic >= 0 ? splitArgs(body, ic + kwC.length) : null;
			wrappers.set(fname, {
				name: fname,
				params: params,
				tag: mk[0],
				image: mk[1],
				x: mk.length > 2 ? mk[2] : '0',
				y: mk.length > 3 ? mk[3] : '0',
				add: ad != null,
				front: ad != null && ad.length > 1 ? ad[1] : 'false'
			});
		});

		var evs:Array<LuaEv> = [];

		eachMatch(new EReg("\\bmake(?:Animated)?LuaSprite\\(", ''), text, function(r:EReg)
		{
			var mp = r.matchedPos();
			var a:Array<String> = splitArgs(text, mp.pos + mp.len);
			if (a.length < 2 || !isQuoted(a[0])) return;
			var e:LuaEv = mkEv(mp.pos, 0, strVal(a[0], null));
			e.image = strVal(a[1], null);
			e.x = a.length > 2 ? numVal(a[2], null, 0) : 0;
			e.y = a.length > 3 ? numVal(a[3], null, 0) : 0;
			evs.push(e);
		});

		for (w in wrappers)
		{
			eachMatch(new EReg("\\b" + w.name + "[ \\t]*\\(", ''), text, function(r:EReg)
			{
				var mp = r.matchedPos();
				var pre:String = text.substr(Std.int(Math.max(0, mp.pos - 12)), Std.int(Math.min(12, mp.pos)));
				if (StringTools.endsWith(StringTools.rtrim(pre), 'function')) return;
				var a:Array<String> = splitArgs(text, mp.pos + mp.len);
				var env:Map<String, String> = new Map();
				for (i in 0...w.params.length)
					if (i < a.length) env.set(w.params[i], a[i]);
				var tag:String = strVal(w.tag, env);
				var e:LuaEv = mkEv(mp.pos, 0, tag);
				e.image = strVal(w.image, env);
				e.x = numVal(w.x, env, 0);
				e.y = numVal(w.y, env, 0);
				evs.push(e);
				if (w.add)
				{
					var e2:LuaEv = mkEv(mp.pos + 1, 1, tag);
					e2.front = boolVal(w.front, env);
					evs.push(e2);
				}
			});
		}

		eachMatch(new EReg("\\(\\s*['\"]([^'\"]+)['\"]\\s*,\\s*['\"]([^'\"]+)['\"]\\s*,\\s*(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)", ''), text, function(r:EReg)
		{
			var e:LuaEv = mkEv(r.matchedPos().pos, 0, r.matched(1));
			e.image = r.matched(2);
			e.x = nz(r.matched(3), 0);
			e.y = nz(r.matched(4), 0);
			evs.push(e);
		});

		eachMatch(new EReg("\\baddLuaSprite\\(", ''), text, function(r:EReg)
		{
			var mp = r.matchedPos();
			var a:Array<String> = splitArgs(text, mp.pos + mp.len);
			if (a.length < 1 || !isQuoted(a[0])) return;
			var e:LuaEv = mkEv(mp.pos, 1, strVal(a[0], null));
			e.front = a.length > 1 && boolVal(a[1], null);
			evs.push(e);
		});

		eachMatch(new EReg("setObjectOrder\\(\\s*['\"]([^'\"]+)['\"]\\s*,\\s*getObjectOrder\\(\\s*['\"]([^'\"]+)['\"]\\s*\\)\\s*(?:([+-])\\s*([0-9]+))?", ''),
			text, function(r:EReg)
		{
			var e:LuaEv = mkEv(r.matchedPos().pos, 2, r.matched(1));
			e.group = r.matched(2);
			var n:Int = 0;
			if (r.matched(4) != null) n = Std.parseInt(r.matched(4));
			e.delta = r.matched(3) == '-' ? -n : n;
			evs.push(e);
		});

		evs.sort(function(a:LuaEv, b:LuaEv):Int return a.pos - b.pos);

		var sprites:Map<String, FlxSprite> = new Map();
		var order:Array<String> = [];
		var added:Array<String> = [];
		var addedFront:Map<String, Bool> = new Map();
		for (e in evs)
		{
			switch (e.kind)
			{
				case 0:
					if (sprites.exists(e.tag)) continue;
					var spr:FlxSprite = makeStageSprite(root, e.image, e.x, e.y);
					if (spr == null) continue;
					sprites.set(e.tag, spr);
					order.push(e.tag);
				case 1:
					if (!sprites.exists(e.tag) || addedFront.exists(e.tag)) continue;
					addedFront.set(e.tag, e.front);
					added.push(e.tag);
				default:
					ops.push({tag: e.tag, group: e.group, delta: e.delta});
			}
		}

		eachMatch(new EReg("setScrollFactor\\(\\s*['\"]([^'\"]+)['\"]\\s*,\\s*(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)", ''), text, function(r:EReg)
		{
			var s:FlxSprite = sprites.get(r.matched(1));
			if (s != null) s.scrollFactor.set(nz(r.matched(2), 1), nz(r.matched(3), 1));
		});

		eachMatch(new EReg("scaleObject\\(\\s*['\"]([^'\"]+)['\"]\\s*,\\s*(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)", ''), text, function(r:EReg)
		{
			var s:FlxSprite = sprites.get(r.matched(1));
			if (s == null) return;
			s.scale.set(nz(r.matched(2), 1), nz(r.matched(3), 1));
			s.updateHitbox();
		});

		var alphaFn:EReg->Void = function(r:EReg)
		{
			var s:FlxSprite = sprites.get(r.matched(1));
			if (s != null) s.alpha = nz(r.matched(2), 1);
		};
		eachMatch(new EReg("['\"](\\w+)\\.alpha['\"]\\s*,\\s*(-?[0-9.]+)", ''), text, alphaFn);
		eachMatch(new EReg("[Aa]lpha\\w*\\(\\s*['\"](\\w+)['\"]\\s*,\\s*(-?[0-9.]+)\\s*\\)", ''), text, alphaFn);

		eachMatch(new EReg("['\"](\\w+)\\.flipX['\"]\\s*,\\s*true", ''), text, function(r:EReg)
		{
			var s:FlxSprite = sprites.get(r.matched(1));
			if (s != null) s.flipX = true;
		});

		for (tag in order)
		{
			var s:FlxSprite = sprites.get(tag);
			stageObjs.push(s);
			luaTags.set(tag, s);
		}

		var placed:Map<String, Bool> = new Map();
		for (tag in added)
		{
			var s:FlxSprite = sprites.get(tag);
			if (addedFront.get(tag)) front.push(s);
			else back.push(s);
			placed.set(tag, true);
		}
		for (tag in order)
			if (!placed.exists(tag)) back.push(sprites.get(tag));

		return order.length;
	}

	function loadStage(root:String, stageId:String, p1:String, p2:String, gf:String):String
	{
		clearStage();
		#if sys
		if (root == null) return 'Stage files: mod folder not found';

		var data:Dynamic = null;
		var jp:String = root + '/stages/' + stageId + '.json';
		if (FileSystem.exists(jp))
		{
			try
			{
				data = Json.parse(File.getContent(jp));
			}
			catch (e:Dynamic) {}
		}
		var lp:String = root + '/stages/' + stageId + '.lua';
		var luaText:String = FileSystem.exists(lp) ? File.getContent(lp) : null;
		if (data == null && luaText == null) return 'Stage files: "' + stageId + '" not found';

		var bfBase:Array<Float> = readPair(data, 'boyfriend', [770, 100]);
		var dadBase:Array<Float> = readPair(data, 'opponent', [100, 100]);
		var gfBase:Array<Float> = readPair(data, 'girlfriend', [400, 130]);
		stageZoom = data != null && data.defaultZoom != null ? nz(data.defaultZoom, 0.9) : 0.9;

		applyChar('GF', loadCharSprite(root, gf, gfBase, false, charRt.get('GF')), gfBase);
		applyChar('DAD', loadCharSprite(root, p2, dadBase, false, charRt.get('DAD')), dadBase);
		applyChar('BF', loadCharSprite(root, p1, bfBase, true, charRt.get('BF')), bfBase);
		if (data != null && data.hide_girlfriend == true) charGroups.get('GF').visible = false;

		var mid:Array<FlxBasic> = [];
		var placed:Map<String, Bool> = new Map();
		var count:Int = 0;
		var objs:Array<Dynamic> = data != null && data.objects != null ? data.objects : null;
		if (objs != null)
			for (o in objs)
			{
				var t:String = Std.string(o.type);
				if (t == 'gf' || t == 'dad' || t == 'boyfriend')
				{
					var n:String = t == 'gf' ? 'GF' : (t == 'dad' ? 'DAD' : 'BF');
					mid.push(charGroups.get(n));
					placed.set(n, true);
				}
				else if (t == 'sprite' || t == 'animatedSprite')
				{
					var s:FlxSprite = jsonObjectSprite(root, o);
					if (s != null)
					{
						mid.push(s);
						luaTags.set('json' + count, s);
						count++;
					}
				}
			}
		for (n in ['GF', 'DAD', 'BF'])
			if (!placed.exists(n)) mid.push(charGroups.get(n));

		var front:Array<FlxBasic> = [];
		var mem:Array<FlxBasic> = null;
		var mode:String = '';
		var luaCount:Int = -1;
		if (luaText != null) luaCount = runStageScript(root, luaText, mid);
		if (luaCount > 0)
		{
			mem = lMem;
			front = lFront;
			count += luaCount;
			mode = ' [script]';
		}
		else
		{
			var back:Array<FlxBasic> = [];
			var ops:Array<LayerOp> = [];
			if (luaText != null)
			{
				count += parseStageLua(root, luaText, back, front, ops);
				mode = ' [basic parser]';
			}
			mem = back.concat(mid);
			for (op in ops)
			{
				var obj:FlxBasic = luaTags.get(op.tag);
				var ref:FlxBasic = layerRef(op.group);
				if (obj == null || ref == null) continue;
				var gi:Int = mem.indexOf(ref);
				if (gi < 0) continue;
				var at:Int = Std.int(Math.max(0, Math.min(mem.length, gi + op.delta)));
				mem.remove(obj);
				front.remove(obj);
				at = Std.int(Math.min(at, mem.length));
				mem.insert(at, obj);
			}
		}

		worldLayer.clear();
		for (o in mem.concat(front))
			worldLayer.add(o);
		worldGrid.visible = count == 0;

		defView = {x: (bfPos[0] + dadPos[0]) / 2, y: (bfPos[1] + dadPos[1]) / 2, zoom: stageZoom, angle: 0};
		var extra:String = '';
		if (luaLog.length > 0) extra += '\nLua: ' + luaLog.slice(0, 3).join(' | ');
		if (luaInfo != '') extra += '\n' + luaInfo;
		return 'Stage "' + stageId + '": ' + count + ' objects' + mode + ', zoom ' + stageZoom
			+ (realChars.length < 3 ? '\nCharacters shown as boxes: ' + (3 - realChars.length) : '') + '\n' + layerReport(mem, front) + extra;
		#end
		return 'Stage files: not supported on this platform';
	}

	function runStageScript(root:String, luaText:String, mid:Array<FlxBasic>):Int
	{
		luaEngine = null;
		luaRun = false;
		luaRuntime = false;
		lSprites = new Map();
		lMem = mid.copy();
		lFront = [];
		lRoot = root;
		luaLog = [];
		luaInfo = '';

		var engine:CLEngine = new CLEngine(luaApi);
		try
		{
			engine.load(luaText);
		}
		catch (err:Dynamic)
		{
			luaLog.push('Lua parse error: ' + err);
			luaCleanup();
			return -1;
		}
		engine.callTolerant('onCreate', 6000000);

		var dead:Array<String> = [];
		for (tag in lSprites.keys())
		{
			var e:LSprite = lSprites.get(tag);
			if (e.spr == null) continue;
			var listed:Bool = lMem.indexOf(e.spr) >= 0 || lFront.indexOf(e.spr) >= 0;
			if (!listed || e.spr.alpha <= 0 || (e.blank && !e.made)) dead.push(tag);
		}
		for (tag in dead)
			luaDrop(tag, true);

		var kept:Int = 0;
		for (tag in lSprites.keys())
		{
			var s:FlxSprite = lSprites.get(tag).spr;
			if (s == null) continue;
			stageObjs.push(s);
			luaTags.set(tag, s);
			kept++;
		}
		if (engine.errors > 0) luaInfo = 'Script errors: ' + engine.errors + ' (' + engine.lastError + ')';
		if (kept == 0)
		{
			luaCleanup();
			return -1;
		}
		luaEngine = engine;
		luaRun = true;
		return kept;
	}

	function luaCleanup()
	{
		for (e in lSprites)
			if (e.spr != null && stageObjs.indexOf(e.spr) < 0) e.spr.destroy();
		lSprites = new Map();
		lMem = [];
		lFront = [];
		luaEngine = null;
		luaRun = false;
	}

	function runStageUpdate(elapsed:Float)
	{
		if (luaEngine == null || !luaRun || !luaLive) return;
		luaRuntime = true;
		var ok:Bool = luaEngine.call('onUpdate', [elapsed], 150000);
		luaRuntime = false;
		if (!ok) luaRun = false;
	}

	function luaStr(v:Dynamic):String
		return v == null ? '' : Std.string(v);

	function luaColor(v:Dynamic):Int
	{
		if (v == null) return 0xFFFFFFFF;
		if (Std.isOfType(v, Float)) return Std.int(nz(v, 0));
		var s:String = StringTools.trim(Std.string(v));
		if (s.charAt(0) == '#') s = s.substr(1);
		if (s.toLowerCase().indexOf('0x') == 0) s = s.substr(2);
		if (s.length == 6) s = 'FF' + s;
		var c:Null<Int> = Std.parseInt('0x' + s);
		if (c == null) return 0xFFFFFFFF;
		return c;
	}

	function charInsertIndex():Int
	{
		var best:Int = lMem.length;
		for (n in CHAR_KEYS)
		{
			var i:Int = lMem.indexOf(charGroups.get(n));
			if (i >= 0 && i < best) best = i;
		}
		return best;
	}

	function luaObj(tag:String):FlxBasic
	{
		var e:LSprite = lSprites.get(tag);
		if (e != null) return e.spr;
		switch (tag)
		{
			case 'dadGroup', 'dad':
				return charGroups.get('DAD');
			case 'boyfriendGroup', 'boyfriend':
				return charGroups.get('BF');
			case 'gfGroup', 'gf':
				return charGroups.get('GF');
			default:
				return null;
		}
	}

	function luaDrop(tag:String, destroy:Bool)
	{
		var e:LSprite = lSprites.get(tag);
		if (e == null) return;
		lSprites.remove(tag);
		if (e.spr == null) return;
		lMem.remove(e.spr);
		lFront.remove(e.spr);
		if (luaRuntime)
		{
			worldLayer.remove(e.spr, true);
			stageObjs.remove(e.spr);
			luaTags.remove(tag);
		}
		if (destroy) e.spr.destroy();
	}

	function luaMake(tag:String, image:Dynamic, x:Float, y:Float)
	{
		luaDrop(tag, true);
		if (luaRuntime)
		{
			lSprites.set(tag, {tag: tag, spr: null, blank: false, made: false});
			return;
		}
		var img:String = '';
		if (image != null && Std.isOfType(image, String)) img = cast image;
		var spr:FlxSprite = null;
		var blank:Bool = false;
		if (img != '') spr = makeStageSprite(lRoot, img, x, y);
		else
		{
			spr = new FlxSprite(x, y);
			spr.cameras = [viewCam];
			blank = true;
		}
		lSprites.set(tag, {tag: tag, spr: spr, blank: blank, made: false});
	}

	function luaGet(path:String):Dynamic
	{
		var parts:Array<String> = path.split('.');
		if (parts[0] == 'camGame')
		{
			if (viewCam == null) return null;
			if (parts.length == 3 && parts[1] == 'scroll')
			{
				if (parts[2] == 'x') return viewCam.scroll.x;
				if (parts[2] == 'y') return viewCam.scroll.y;
				return null;
			}
			if (parts.length == 2 && parts[1] == 'zoom') return viewCam.zoom * 2;
			return null;
		}
		var e:LSprite = lSprites.get(parts[0]);
		if (e == null || e.spr == null) return null;
		var cur:Dynamic = e.spr;
		for (i in 1...parts.length)
		{
			if (cur == null) return null;
			cur = Reflect.getProperty(cur, parts[i]);
		}
		return cur;
	}

	function luaSet(path:String, v:Dynamic)
	{
		var parts:Array<String> = path.split('.');
		if (parts.length != 2) return;
		var e:LSprite = lSprites.get(parts[0]);
		if (e == null || e.spr == null) return;
		var f:String = parts[1];
		try
		{
			switch (f)
			{
				case 'x', 'y', 'angle', 'alpha':
					Reflect.setProperty(e.spr, f, nz(v, 0));
				case 'visible', 'antialiasing', 'flipX', 'flipY':
					Reflect.setProperty(e.spr, f, v == true);
			}
		}
		catch (err:Dynamic) {}
	}

	function luaApi(name:String, a:Array<Dynamic>):Dynamic
	{
		switch (name)
		{
			case 'makeLuaSprite', 'makeAnimatedLuaSprite':
				luaMake(luaStr(a[0]), a[1], nz(a[2], 0), nz(a[3], 0));
				return null;
			case 'makeGraphic':
				var eg:LSprite = lSprites.get(luaStr(a[0]));
				if (eg != null && eg.spr != null && eg.blank)
				{
					var gw:Int = Std.int(Math.max(1, Math.min(8192, nz(a[1], 1))));
					var gh:Int = Std.int(Math.max(1, Math.min(8192, nz(a[2], 1))));
					if (gw * gh <= 16000000)
					{
						eg.spr.makeGraphic(gw, gh, luaColor(a[3]));
						eg.made = true;
					}
				}
				return null;
			case 'addLuaSprite':
				var ea:LSprite = lSprites.get(luaStr(a[0]));
				if (ea != null && ea.spr != null)
				{
					lMem.remove(ea.spr);
					lFront.remove(ea.spr);
					if (a[1] == true) lFront.push(ea.spr);
					else lMem.insert(charInsertIndex(), ea.spr);
				}
				return null;
			case 'removeLuaSprite':
				luaDrop(luaStr(a[0]), a[1] != false);
				return null;
			case 'luaSpriteExists':
				return lSprites.exists(luaStr(a[0]));
			case 'scaleLuaSprite', 'scaleObject':
				var es:LSprite = lSprites.get(luaStr(a[0]));
				if (es != null && es.spr != null)
				{
					es.spr.scale.set(nz(a[1], 1), nz(a[2], 1));
					if (a[3] != false) es.spr.updateHitbox();
				}
				return null;
			case 'setScrollFactor':
				var ef:LSprite = lSprites.get(luaStr(a[0]));
				if (ef != null && ef.spr != null) ef.spr.scrollFactor.set(nz(a[1], 1), nz(a[2], 1));
				return null;
			case 'setObjectOrder':
				var ob:FlxBasic = luaObj(luaStr(a[0]));
				if (ob == null) return null;
				lMem.remove(ob);
				lFront.remove(ob);
				var at:Int = Std.int(Math.max(0, Math.min(lMem.length, nz(a[1], 0))));
				lMem.insert(at, ob);
				return null;
			case 'getObjectOrder':
				var og:FlxBasic = luaObj(luaStr(a[0]));
				if (og == null) return -1;
				var gi:Int = lMem.indexOf(og);
				if (gi >= 0) return gi;
				var fi:Int = lFront.indexOf(og);
				return fi >= 0 ? lMem.length + fi : -1;
			case 'getProperty':
				return luaGet(luaStr(a[0]));
			case 'setProperty':
				luaSet(luaStr(a[0]), a[1]);
				return null;
			case 'addAnimationByPrefix':
				var ep:LSprite = lSprites.get(luaStr(a[0]));
				if (ep != null && ep.spr != null && ep.spr.frames != null)
					ep.spr.animation.addByPrefix(luaStr(a[1]), luaStr(a[2]), nz(a[3], 24), a[4] != false);
				return null;
			case 'playAnim':
				var ey:LSprite = lSprites.get(luaStr(a[0]));
				if (ey != null && ey.spr != null && ey.spr.animation.exists(luaStr(a[1]))) ey.spr.animation.play(luaStr(a[1]), true);
				return null;
			case 'checkFileExists':
				#if sys
				return lRoot != null && FileSystem.exists(lRoot + '/' + luaStr(a[0]));
				#else
				return false;
				#end
			case 'debugPrint':
				luaLog.push(luaStr(a[0]));
				return null;
			default:
				return null;
		}
	}

	function loadAudioFromDisk(root:String, chartPath:String)
	{
		#if sys
		if (root == null || chartPath == null) return;
		var folder:String = Path.withoutDirectory(Path.directory(chartPath.split('\\').join('/')));
		var base:String = root + '/songs/' + folder + '/';
		try
		{
			if (inst == null && FileSystem.exists(base + 'Inst.ogg'))
			{
				inst = FlxG.sound.load(openfl.media.Sound.fromFile(base + 'Inst.ogg'));
				inst.looped = false;
				if (inst.length > 0) songLen = Math.max(songLen, inst.length / 1000);
			}
		}
		catch (e:Dynamic) {}
		try
		{
			for (n in ['Voices.ogg', 'Voices-Player.ogg'])
				if (voices == null && FileSystem.exists(base + n)) voices = FlxG.sound.load(openfl.media.Sound.fromFile(base + n));
		}
		catch (e:Dynamic) {}
		#end
	}

	function hasAnim(rt:CharRt, n:String):Bool
		return rt.spr == null || rt.anims.exists(n);

	function restName(rt:CharRt):String
	{
		if (rt.danceIdle) return 'danceRight';
		if (rt.anims.exists('idle')) return 'idle';
		return rt.first;
	}

	function setPose(rt:CharRt, name:String, frame:Int)
	{
		if (rt.spr == null) return;
		var a:CharAnim = rt.anims.get(name);
		if (a == null) return;
		var f:Int = Std.int(Math.max(0, Math.min(frame, a.frames - 1)));
		if (rt.curName == name && rt.curFrame == f) return;
		rt.curName = name;
		rt.curFrame = f;
		rt.spr.animation.play(name, true, false, f);
		rt.spr.animation.pause();
		rt.spr.offset.set(a.ox, a.oy);
	}

	function animFrame(a:CharAnim, dt:Float):Int
	{
		if (a.frames <= 1) return 0;
		var f:Int = Std.int(Math.max(0, dt) * a.fps);
		if (a.loop) return f % a.frames;
		return Std.int(Math.min(f, a.frames - 1));
	}

	function beatIdxAt(t:Float):Int
	{
		var lo:Int = 0;
		var hi:Int = beats.length - 1;
		var res:Int = -1;
		while (lo <= hi)
		{
			var mid:Int = (lo + hi) >> 1;
			if (beats[mid] <= t)
			{
				res = mid;
				lo = mid + 1;
			}
			else
				hi = mid - 1;
		}
		return res;
	}

	function lastEvIdx(evs:Array<NoteEv>, t:Float):Int
	{
		var lo:Int = 0;
		var hi:Int = evs.length - 1;
		var res:Int = -1;
		while (lo <= hi)
		{
			var mid:Int = (lo + hi) >> 1;
			if (evs[mid].t <= t)
			{
				res = mid;
				lo = mid + 1;
			}
			else
				hi = mid - 1;
		}
		return res;
	}

	function charPose(rt:CharRt, t:Float):CharPose
	{
		if (!charAnims) return {name: restName(rt), frame: 0};

		var from:Float = -1;
		var ei:Int = lastEvIdx(rt.evs, t);
		if (ei >= 0)
		{
			var e:NoteEv = rt.evs[ei];
			if (t < e.end)
			{
				var sa:CharAnim = rt.anims.get(e.anim);
				return {name: e.anim, frame: sa == null ? 0 : animFrame(sa, t - e.t)};
			}
			from = e.end;
		}

		var de:Int = rt.danceIdle ? 1 : 2;
		var trig:Float = from;
		var tIdx:Int = from >= 0 ? Std.int(Math.max(0, beatIdxAt(from))) : 0;
		var bi:Int = beatIdxAt(t);
		if (bi >= 0)
		{
			var eb:Int = bi - (bi % de);
			if (beats[eb] >= trig)
			{
				trig = beats[eb];
				tIdx = eb;
			}
		}
		if (trig < 0) trig = 0;

		var name:String = rt.danceIdle ? ((Std.int(tIdx / de) % 2 == 0) ? 'danceRight' : 'danceLeft') : restName(rt);
		var ia:CharAnim = rt.anims.get(name);
		return {name: name, frame: ia == null ? 0 : animFrame(ia, t - trig)};
	}

	function buildCharEvents()
	{
		for (n in CHAR_KEYS)
			charRt.get(n).evs = [];
		noteMarks = [];

		for (r in rawNotes)
		{
			var s:CamSection = sections[r.sec];
			var hit:Bool = r.lane < 4 ? s.mustHit : !s.mustHit;
			var gfNote:Bool = (s.gf && r.lane < 4) || r.ntype == 'GF Sing';
			var who:Int = gfNote ? 2 : (hit ? 0 : 1);
			noteMarks.push({t: r.t, who: who, len: r.len / 1000});
			if (r.ntype == 'No Animation') continue;

			var rt:CharRt = charRt.get(CHAR_KEYS[who]);
			var step:Float = 60 / Math.max(1, s.bpm) / 4;
			if (r.ntype == 'Hey!')
			{
				if (hasAnim(rt, 'hey')) rt.evs.push({t: r.t, who: who, anim: 'hey', end: r.t + 0.6, tick: false});
				continue;
			}

			var base:String = 'sing' + SING_DIRS[r.lane % 4];
			var an:String = base;
			if (r.ntype == 'Alt Animation' || (s.alt && !hit)) an = base + '-alt';
			if (!hasAnim(rt, an)) an = base;
			if (!hasAnim(rt, an)) continue;

			var lenSec:Float = Math.max(0, r.len) / 1000;
			var end:Float = r.t + lenSec + step * 1.1 * rt.singDur;
			rt.evs.push({t: r.t, who: who, anim: an, end: end, tick: false});
			var k:Int = 1;
			while (k * step < lenSec && k < 64)
			{
				rt.evs.push({t: r.t + k * step, who: who, anim: an, end: end, tick: true});
				k++;
			}
		}

		for (n in CHAR_KEYS)
			charRt.get(n).evs.sort(function(a:NoteEv, b:NoteEv):Int return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
		noteMarks.sort(function(a:NoteMark, b:NoteMark):Int return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
	}

	function updateChars()
	{
		for (n in CHAR_KEYS)
		{
			var rt:CharRt = charRt.get(n);
			if (rt == null) continue;
			var p:CharPose = charPose(rt, curTime);
			if (rt.spr != null)
			{
				setPose(rt, p.name, p.frame);
				continue;
			}
			var singing:Bool = p.name.indexOf('sing') == 0 || p.name == 'hey';
			rt.curName = p.name;
			var lb:FlxText = fallbackLabel.get(n);
			var txt:String = singing ? n + '\n' + p.name : n;
			if (lb.text != txt) lb.text = txt;
			fallbackBox.get(n).alpha = singing ? 1 : 0.6;
		}
	}

	function hudAnims():String
	{
		var s:String = '';
		for (n in CHAR_KEYS)
		{
			var rt:CharRt = charRt.get(n);
			s += n + ':' + (rt == null || rt.curName == null ? '-' : rt.curName) + '  ';
		}
		return s;
	}

	function snapT(t:Float):Float
	{
		if (!snapBeats || beats.length == 0) return t;
		var bi:Int = beatIdxAt(t);
		var best:Float = bi >= 0 ? beats[bi] : beats[0];
		if (bi + 1 < beats.length && Math.abs(beats[bi + 1] - t) < Math.abs(best - t)) best = beats[bi + 1];
		return best;
	}

	function generateFromNotes()
	{
		if (noteMarks.length == 0)
		{
			setStatus('Open a chart with notes first');
			return;
		}
		snap();
		var focus:Array<String> = ['bf', 'dad', 'gf'];
		var lastWho:Int = -1;
		var lastKeyT:Float = -999;
		var added:Int = 0;
		for (m in noteMarks)
		{
			if (m.who == lastWho) continue;
			if (m.t - lastKeyT < 1.0) continue;
			lastWho = m.who;
			lastKeyT = m.t;
			if (findKeyNear(m.t, 0.05) >= 0) continue;
			keys.push({
				t: r2(m.t),
				x: 0,
				y: 0,
				zoom: 1,
				angle: 0,
				ease: 'quadOut',
				focus: focus[m.who]
			});
			added++;
		}
		sortKeys();
		changed('Generated ' + added + ' keyframes from notes', true);
	}

	function buildOverlayHud()
	{
		safeFrame = new FlxSprite(PX, PY).makeGraphic(PW, PH, 0x00000000, true);
		var bm = safeFrame.pixels;
		rc.setTo(PW / 2 - 8, PH / 2, 17, 1);
		bm.fillRect(rc, 0x99FFFFFF);
		rc.setTo(PW / 2, PH / 2 - 8, 1, 17);
		bm.fillRect(rc, 0x99FFFFFF);
		var m:Int = 24;
		rc.setTo(m, m, PW - m * 2, 1);
		bm.fillRect(rc, 0x55FFFFFF);
		rc.setTo(m, PH - m, PW - m * 2, 1);
		bm.fillRect(rc, 0x55FFFFFF);
		rc.setTo(m, m, 1, PH - m * 2);
		bm.fillRect(rc, 0x55FFFFFF);
		rc.setTo(PW - m, m, 1, PH - m * 2);
		bm.fillRect(rc, 0x55FFFFFF);
		safeFrame.dirty = true;
		ov(safeFrame);

		hud = new FlxText(PX + 8, PY + 6, PW - 16, '', 14);
		hud.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		ov(hud);
	}

	function buildTimeline()
	{
		tl = new FlxSprite(TLX, TLY).makeGraphic(tlW, TL_H, 0xFF12121A, true);
		tlBmp = tl.pixels;
		add(tl);

		for (i in 0...60)
		{
			var l:FlxText = new FlxText(0, TLY + 4, 80, '', 12);
			l.setFormat(Paths.font('vcr.ttf'), 12, 0xFFB0B0C8, LEFT);
			l.visible = false;
			rulerLabels.push(l);
			add(l);
		}

		var names:Array<String> = ['Sections', 'Notes', 'Keyframes'];
		var ys:Array<Int> = [SEC_Y + 4, NOTE_Y + 6, KEY_Y + 10];
		for (i in 0...3)
			addLaneLabel(names[i], TLY + ys[i]);
		for (i in 0...LANES.length)
			addLaneLabel(LANES[i], TLY + CURVE_Y + i * CURVE_H + 2);

		head = new FlxSprite(TLX, TLY).makeGraphic(2, TL_H, 0xFFFF3030);
		add(head);
	}

	function addLaneLabel(text:String, y:Float)
	{
		var t:FlxText = new FlxText(TLX + 4, y, 120, text, 11);
		t.setFormat(Paths.font('vcr.ttf'), 11, 0xFF8080A0, LEFT);
		laneLabels.push(t);
		add(t);
	}

	inline function tx(t:Float):Float
		return (t - tlOff) * tlPps;

	inline function timeAt(px:Float):Float
		return tlOff + px / tlPps;

	function fill(x:Float, y:Float, w:Float, h:Float, c:Int)
	{
		var x0:Float = Math.max(0, x);
		var x1:Float = Math.min(tlW, x + w);
		if (x1 <= x0) return;
		rc.setTo(x0, y, x1 - x0, h);
		tlBmp.fillRect(rc, c);
	}

	function redrawTimeline()
	{
		tlDirty = false;
		fill(0, 0, tlW, TL_H, 0xFF12121A);
		fill(0, 0, tlW, RULER_H, 0xFF1C1C2A);

		if (showSections)
			for (s in sections)
				fill(tx(s.start), SEC_Y + 2, (s.end - s.start) * tlPps - 1, SEC_H - 4, s.gf ? 0xFF8A7A10 : (s.mustHit ? 0xFF1F5FA8 : 0xFFA82A3F));

		fill(0, NOTE_Y, tlW, NOTE_H, 0xFF151520);
		fill(0, KEY_Y, tlW, KEY_H, 0xFF181824);
		for (i in 0...LANES.length)
			fill(0, CURVE_Y + i * CURVE_H, tlW, CURVE_H - 1, i % 2 == 0 ? 0xFF161621 : 0xFF1A1A27);

		if (showBeats)
		{
			var idx:Int = 0;
			for (b in beats)
			{
				var x:Float = tx(b);
				if (x >= 0 && x < tlW && tlPps > 25) fill(x, RULER_H, 1, TL_H - RULER_H, idx % 4 == 0 ? 0xFF2C2C44 : 0xFF202030);
				idx++;
			}
		}

		for (m in noteMarks)
		{
			var nx:Float = tx(m.t);
			if (nx > tlW) break;
			var nw:Float = m.len * tlPps;
			if (nx + nw < 0) continue;
			var ny:Float = NOTE_Y + 3 + m.who * 7;
			if (nw > 2) fill(nx + 1, ny + 2, nw, 2, NOTE_DIM[m.who]);
			fill(nx, ny, 2, 5, NOTE_COL[m.who]);
		}

		var steps:Array<Float> = [0.1, 0.25, 0.5, 1, 2, 5, 10, 15, 30, 60];
		var step:Float = 60;
		for (s in steps)
			if (s * tlPps >= 70)
			{
				step = s;
				break;
			}
		var t0:Float = Math.ceil(tlOff / step) * step;
		var n:Int = 0;
		var t:Float = t0;
		while (tx(t) < tlW && n < rulerLabels.length)
		{
			var x:Float = tx(t);
			fill(x, 0, 1, TL_H, 0xFF2A2A3C);
			var lb:FlxText = rulerLabels[n];
			lb.text = fmt(t);
			lb.x = TLX + x + 3;
			lb.visible = true;
			n++;
			t += step;
		}
		for (i in n...rulerLabels.length)
			rulerLabels[i].visible = false;

		fill(tx(songLen), 0, 2, TL_H, 0xFF666688);

		var samples:Int = Std.int(tlW / 2);
		for (lane in 0...LANES.length)
		{
			var vals:Array<Float> = [];
			var mn:Float = 1e9;
			var mx:Float = -1e9;
			for (i in 0...samples)
			{
				var v:Float = pick(evalAt(timeAt(i * 2)), lane);
				vals.push(v);
				if (v < mn) mn = v;
				if (v > mx) mx = v;
			}
			var span:Float = mx - mn;
			if (span < 0.0001) span = 1;
			var y0:Int = CURVE_Y + lane * CURVE_H;
			for (i in 0...samples)
			{
				var yy:Float = y0 + CURVE_H - 6 - ((vals[i] - mn) / span) * (CURVE_H - 12);
				fill(i * 2, yy, 2, 2, [0xFF00C8FF, 0xFF7CFF7C, 0xFFFFD800, 0xFFFF80FF][lane]);
			}
		}

		for (i in 0...keys.length)
		{
			var k:CamKey = keys[i];
			var x:Float = tx(k.t);
			if (x < -10 || x > tlW + 10) continue;
			fill(x, CURVE_Y, 1, TL_H - CURVE_Y, i == sel ? 0x88FFFF00 : 0x33FFFFFF);
			var cy:Float = KEY_Y + KEY_H / 2;
			if (i == sel) fill(x - 8, cy - 8, 17, 17, 0xFFFFFF00);
			fill(x - 6, cy - 6, 13, 13, focusColor(k.focus));
		}

		tl.dirty = true;
	}

	function focusColor(f:String):Int
	{
		return switch (f)
		{
			case 'bf': 0xFF00C8FF;
			case 'dad': 0xFFFF4060;
			case 'gf': 0xFFFFD800;
			default: 0xFFE8E8F0;
		}
	}

	function pick(v:CamValue, lane:Int):Float
	{
		return switch (lane)
		{
			case 0: v.x;
			case 1: v.y;
			case 2: v.zoom;
			default: v.angle;
		}
	}

	function fmt(t:Float):String
	{
		var cs:Int = Std.int(Math.max(0, t) * 100);
		var m:Int = Std.int(cs / 6000);
		var s:Int = Std.int((cs % 6000) / 100);
		var c:Int = cs % 100;
		return m + ':' + (s < 10 ? '0' : '') + s + '.' + (c < 10 ? '0' : '') + c;
	}

	function r2(v:Float):Float
		return Math.round(v * 100) / 100;

	function focusBase(f:String):Array<Float>
	{
		return switch (f)
		{
			case 'bf': bfPos;
			case 'dad': dadPos;
			case 'gf': gfPos;
			default: [0.0, 0.0];
		}
	}

	function rk(k:CamKey):CamValue
	{
		var b:Array<Float> = focusBase(k.focus);
		return {x: b[0] + k.x, y: b[1] + k.y, zoom: k.zoom, angle: k.angle};
	}

	function easeOf(name:String):Float->Float
	{
		if (name == null) return FlxEase.linear;
		return switch (name)
		{
			case 'quadIn': FlxEase.quadIn;
			case 'quadOut': FlxEase.quadOut;
			case 'quadInOut': FlxEase.quadInOut;
			case 'cubeIn': FlxEase.cubeIn;
			case 'cubeOut': FlxEase.cubeOut;
			case 'cubeInOut': FlxEase.cubeInOut;
			case 'sineIn': FlxEase.sineIn;
			case 'sineOut': FlxEase.sineOut;
			case 'sineInOut': FlxEase.sineInOut;
			case 'expoOut': FlxEase.expoOut;
			case 'backOut': FlxEase.backOut;
			case 'elasticOut': FlxEase.elasticOut;
			case 'bounceOut': FlxEase.bounceOut;
			default: FlxEase.linear;
		}
	}

	function nz(v:Dynamic, def:Float):Float
	{
		if (v == null) return def;
		var f:Float = Std.parseFloat(Std.string(v));
		return (Math.isNaN(f) || !Math.isFinite(f)) ? def : f;
	}

	function sanitizeKeys()
	{
		var out:Array<CamKey> = [];
		for (item in keys)
		{
			if (item == null) continue;
			var d:Dynamic = item;
			var e:String = d.ease == null ? 'linear' : Std.string(d.ease);
			var f:String = d.focus == null ? 'free' : Std.string(d.focus);
			if (EASES.indexOf(e) < 0) e = 'linear';
			if (FOCUS.indexOf(f) < 0) f = 'free';
			out.push({
				t: nz(d.t, 0),
				x: nz(d.x, 0),
				y: nz(d.y, 0),
				zoom: Math.max(0.1, nz(d.zoom, 1)),
				angle: nz(d.angle, 0),
				ease: e,
				focus: f
			});
		}
		keys = out;
		sel = Std.int(Math.min(sel, keys.length - 1));
	}

	function evalAt(t:Float):CamValue
	{
		if (keys.length == 0) return {x: defView.x, y: defView.y, zoom: defView.zoom, angle: 0};
		if (t <= keys[0].t) return rk(keys[0]);
		var last:CamKey = keys[keys.length - 1];
		if (t >= last.t) return rk(last);

		var i:Int = 0;
		while (i < keys.length - 1 && keys[i + 1].t <= t)
			i++;
		var a:CamKey = keys[i];
		var b:CamKey = keys[i + 1];
		if (b.ease == 'CUT') return rk(a);

		var span:Float = Math.max(0.0001, b.t - a.t);
		var p:Float = easeOf(b.ease)((t - a.t) / span);
		var ra:CamValue = rk(a);
		var rb:CamValue = rk(b);
		return {
			x: ra.x + (rb.x - ra.x) * p,
			y: ra.y + (rb.y - ra.y) * p,
			zoom: ra.zoom + (rb.zoom - ra.zoom) * p,
			angle: ra.angle + (rb.angle - ra.angle) * p
		};
	}

	function applyCamera()
	{
		if (viewCam == null || viewCam.scroll == null || hud == null || safeFrame == null) return;
		var v:CamValue = evalAt(curTime);
		viewCam.scroll.set(v.x - PW / 2, v.y - PH / 2);
		viewCam.zoom = Math.max(0.05, 0.5 * v.zoom);
		viewCam.angle = v.angle;

		hud.text = fmt(curTime) + (playing ? '  PLAY' : '  PAUSE') + '   x:' + Std.int(v.x) + ' y:' + Std.int(v.y) + '  zoom:' + r2(v.zoom) + '  angle:'
			+ r2(v.angle) + '\n' + hudAnims() + (keys.length == 0 ? '\nNo keyframes yet - drag the video or press K' : '');
		safeFrame.visible = showSafe;
	}

	function sortKeys()
	{
		var cur:CamKey = sel >= 0 && sel < keys.length ? keys[sel] : null;
		keys.sort(function(a:CamKey, b:CamKey):Int return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
		sel = cur == null ? -1 : keys.indexOf(cur);
	}

	function findKeyNear(t:Float, tol:Float = 0.03):Int
	{
		for (i in 0...keys.length)
			if (Math.abs(keys[i].t - t) <= tol) return i;
		return -1;
	}

	function addKeyAt(t:Float, immediate:Bool = true):Int
	{
		var existing:Int = findKeyNear(t);
		if (existing >= 0)
		{
			selectKey(existing);
			return existing;
		}
		snap();
		var v:CamValue = evalAt(t);
		var k:CamKey = {
			t: r2(t),
			x: r2(v.x),
			y: r2(v.y),
			zoom: r2(v.zoom),
			angle: r2(v.angle),
			ease: 'linear',
			focus: 'free'
		};
		keys.push(k);
		sel = keys.length - 1;
		sortKeys();
		loadInspector();
		changed('Keyframe added at ' + fmt(k.t), immediate);
		return sel;
	}

	function duplicateSel()
	{
		if (sel < 0 || sel >= keys.length) return;
		snap();
		var src:CamKey = keys[sel];
		var k:CamKey = {
			t: r2(findKeyNear(curTime) >= 0 ? src.t + 0.5 : curTime),
			x: src.x,
			y: src.y,
			zoom: src.zoom,
			angle: src.angle,
			ease: src.ease,
			focus: src.focus
		};
		keys.push(k);
		sel = keys.length - 1;
		sortKeys();
		loadInspector();
		changed('Keyframe duplicated', true);
	}

	function deleteSel()
	{
		if (sel < 0 || sel >= keys.length) return;
		snap();
		var t:Float = keys[sel].t;
		keys.splice(sel, 1);
		sel = -1;
		loadInspector();
		changed('Keyframe at ' + fmt(t) + ' deleted', true);
	}

	function selectKey(i:Int)
	{
		if (i != sel) commitPending();
		sel = i;
		editSnapped = false;
		loadInspector();
		tlDirty = true;
	}

	function generateFromSections()
	{
		if (sections.length == 0)
		{
			setStatus('Open a chart first');
			return;
		}
		snap();
		var last:String = '';
		var added:Int = 0;
		for (s in sections)
		{
			var f:String = s.gf ? 'gf' : (s.mustHit ? 'bf' : 'dad');
			if (f == last) continue;
			last = f;
			if (findKeyNear(s.start, 0.05) >= 0) continue;
			keys.push({
				t: r2(s.start),
				x: 0,
				y: 0,
				zoom: 1,
				angle: 0,
				ease: 'quadOut',
				focus: f
			});
			added++;
		}
		sortKeys();
		changed('Generated ' + added + ' keyframes from sections', true);
	}

	function clearKeys()
	{
		if (keys.length == 0) return;
		snap();
		keys = [];
		sel = -1;
		loadInspector();
		changed('All keyframes cleared', true);
	}

	function snap()
	{
		undoStack.push(Json.stringify(keys));
		if (undoStack.length > 100) undoStack.shift();
		redoStack = [];
	}

	function undo()
	{
		if (undoStack.length == 0) return;
		redoStack.push(Json.stringify(keys));
		keys = Json.parse(undoStack.pop());
		sanitizeKeys();
		sel = Std.int(Math.min(sel, keys.length - 1));
		unsaved = true;
		loadInspector();
		setStatus('Undo');
	}

	function redo()
	{
		if (redoStack.length == 0) return;
		undoStack.push(Json.stringify(keys));
		keys = Json.parse(redoStack.pop());
		sanitizeKeys();
		sel = Std.int(Math.min(sel, keys.length - 1));
		unsaved = true;
		loadInspector();
		setStatus('Redo');
	}

	function changed(reason:String, immediate:Bool)
	{
		unsaved = true;
		tlDirty = true;
		pending = true;
		pendingReason = reason;
		commitTimer = 1.2;
		if (immediate) commitPending();
	}

	function commitPending()
	{
		if (!pending || modal) return;
		pending = false;
		commitTimer = 0;
		if (askEnabled) askSave(pendingReason);
	}

	function buildPopup()
	{
		popup = new FlxGroup();

		var w:Int = 460;
		var h:Int = 170;
		var x:Float = (FlxG.width - w) / 2;
		var y:Float = (FlxG.height - h) / 2;

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xAA000000);
		var box:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, 0xFF2A2A3E);
		var bar:FlxSprite = new FlxSprite(x, y).makeGraphic(w, 26, 0xFF3C3C5C);
		var title:FlxText = new FlxText(x + 10, y + 5, w - 20, 'Camera Editor - Keyframe changed', 14);
		title.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		popupMsg = new FlxText(x + 16, y + 40, w - 32, '', 14);
		popupMsg.setFormat(Paths.font('vcr.ttf'), 14, 0xFFD8D8F0, LEFT);

		for (o in [dim, box, bar, title, popupMsg])
		{
			o.cameras = [overlayCam];
			popup.add(o);
		}

		var labels:Array<String> = ['Save now', 'Later', "Don't ask again"];
		var cbs:Array<Void->Void> = [
			function()
			{
				closePopup();
				saveFile();
			},
			closePopup,
			function()
			{
				askEnabled = false;
				closePopup();
				setStatus('Save prompts disabled for this session (Edit > Save prompts)');
			}
		];
		for (i in 0...3)
		{
			var b:PsychUIButton = new PsychUIButton(x + 20 + i * 140, y + h - 40, labels[i], cbs[i], i == 2 ? 120 : 80);
			b.cameras = [overlayCam];
			popup.add(b);
		}

		popup.visible = false;
		popup.active = false;
		add(popup);
	}

	function askSave(reason:String)
	{
		closeDrop();
		modal = true;
		popupClosing = false;
		popupMsg.text = reason + '\n\nDo you want to save your camera data now?';
		popup.visible = true;
		popup.active = true;
		setLocked(true);
	}

	function closePopup()
	{
		popupClosing = true;
	}

	function finishClosePopup()
	{
		popupClosing = false;
		popup.visible = false;
		popup.active = false;
		modal = false;
		setLocked(false);
	}

	function setLocked(v:Bool)
	{
		if (uiBox != null) uiBox.active = !v;
		if (transportGroup != null) transportGroup.active = !v;
	}

	function buildInspector()
	{
		uiBox = new PsychUIBox(PX + PW + 30, PY - 4, FlxG.width - (PX + PW + 30) - 20, 368, ['Keyframe', 'Chart']);
		uiBox.scrollFactor.set();
		var tab = uiBox.getTab('Keyframe').menu;

		tab.add(new FlxText(10, 10, 0, 'Time (seconds)'));
		stTime = new PsychUINumericStepper(10, 26, 0.01, 0, 0, 7200, 2);
		tab.add(stTime);

		tab.add(new FlxText(150, 10, 0, 'Camera X'));
		stX = new PsychUINumericStepper(150, 26, 10, 0, -9999, 9999, 1);
		tab.add(stX);

		tab.add(new FlxText(290, 10, 0, 'Camera Y'));
		stY = new PsychUINumericStepper(290, 26, 10, 0, -9999, 9999, 1);
		tab.add(stY);

		tab.add(new FlxText(10, 66, 0, 'Zoom'));
		stZoom = new PsychUINumericStepper(10, 82, 0.05, 1, 0.1, 6, 2);
		tab.add(stZoom);

		tab.add(new FlxText(150, 66, 0, 'Angle'));
		stAngle = new PsychUINumericStepper(150, 82, 1, 0, -360, 360, 1);
		tab.add(stAngle);

		tab.add(new FlxText(10, 122, 0, 'Ease (transition INTO this keyframe)'));
		tab.add(new FlxText(250, 122, 0, 'Focus'));

		var btnY:Float = 190;
		tab.add(new PsychUIButton(10, btnY, 'Add @ playhead', function() addKeyAt(curTime), 120));
		tab.add(new PsychUIButton(140, btnY, 'Duplicate', duplicateSel));
		tab.add(new PsychUIButton(230, btnY, 'Delete', deleteSel));
		tab.add(new PsychUIButton(320, btnY, 'Apply', function()
		{
			if (sel >= 0 && sel < keys.length) changed('Keyframe at ' + fmt(keys[sel].t) + ' edited', true);
		}));
		tab.add(new PsychUIButton(10, btnY + 30, 'Use current view', useCurrentView, 120));
		tab.add(new PsychUIButton(140, btnY + 30, 'Gen. from sections', generateFromSections, 140));

		ddEase = new PsychUIDropDownMenu(10, 138, EASES, function(i:Int, l:String) {}, 220);
		ddFocus = new PsychUIDropDownMenu(250, 138, FOCUS, function(i:Int, l:String) {}, 120);
		tab.add(ddEase);
		tab.add(ddFocus);

		var ct = uiBox.getTab('Chart').menu;
		ct.add(new PsychUIButton(10, 10, 'Open Chart...', openChart, 150));
		ct.add(new PsychUIButton(170, 10, 'Open Camera Data...', openData, 170));
		ct.add(new PsychUIButton(10, 40, 'Save', saveFile, 80));
		ct.add(new PsychUIButton(100, 40, 'Export Lua', exportLua, 100));

		chartInfo = new FlxText(10, 80, 360, NO_CHART_TEXT, 12);
		ct.add(chartInfo);

		add(uiBox);
	}

	function useCurrentView()
	{
		if (sel < 0 || sel >= keys.length) return;
		snap();
		var v:CamValue = evalAt(curTime);
		var k:CamKey = keys[sel];
		k.focus = 'free';
		k.x = r2(v.x);
		k.y = r2(v.y);
		k.zoom = r2(v.zoom);
		k.angle = r2(v.angle);
		loadInspector();
		changed('Keyframe values replaced by current view', true);
	}

	function loadInspector()
	{
		loading = true;
		var k:CamKey = sel >= 0 && sel < keys.length ? keys[sel] : null;
		if (k != null)
		{
			stTime.value = k.t;
			stX.value = k.x;
			stY.value = k.y;
			stZoom.value = k.zoom;
			stAngle.value = k.angle;
			ddEase.selectedLabel = k.ease;
			ddFocus.selectedLabel = k.focus;
		}
		loading = false;
		tlDirty = true;
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		if (loading || sel < 0 || sel >= keys.length) return;
		if (sender != stTime && sender != stX && sender != stY && sender != stZoom && sender != stAngle && sender != ddEase && sender != ddFocus) return;

		if (!editSnapped)
		{
			snap();
			editSnapped = true;
		}

		var k:CamKey = keys[sel];
		k.t = stTime.value;
		k.x = stX.value;
		k.y = stY.value;
		k.zoom = Math.max(0.1, stZoom.value);
		k.angle = stAngle.value;
		if (ddEase.selectedLabel != null) k.ease = ddEase.selectedLabel;
		if (ddFocus.selectedLabel != null) k.focus = ddFocus.selectedLabel;
		sortKeys();
		changed('Keyframe at ' + fmt(k.t) + ' edited', false);
	}

	function buildTransport()
	{
		var y:Float = TLY + TL_H + 8;
		transportGroup = new FlxGroup();
		transportGroup.add(new PsychUIButton(TLX, y, 'Play/Pause', togglePlay, 100));
		transportGroup.add(new PsychUIButton(TLX + 110, y, 'Stop', stop));
		transportGroup.add(new PsychUIButton(TLX + 200, y, '0.5x', function() setSpeed(0.5), 50));
		transportGroup.add(new PsychUIButton(TLX + 260, y, '1x', function() setSpeed(1), 50));
		transportGroup.add(new PsychUIButton(TLX + 320, y, '1.5x', function() setSpeed(1.5), 50));
		transportGroup.add(new PsychUIButton(TLX + 400, y, 'Zoom -', function() zoomTimeline(0.8), 70));
		transportGroup.add(new PsychUIButton(TLX + 480, y, 'Zoom +', function() zoomTimeline(1.25), 70));
		add(transportGroup);

		timeText = new FlxText(TLX + 570, y + 3, 300, '', 16);
		timeText.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		add(timeText);
	}

	function setSpeed(s:Float)
	{
		speed = s;
		if (inst != null) inst.pitch = s;
		if (voices != null) voices.pitch = s;
		setStatus('Playback speed ' + s + 'x');
	}

	function togglePlay()
	{
		if (playing) pausePlayback();
		else play();
	}

	function play()
	{
		if (playing) return;
		commitPending();
		if (curTime >= songLen - 0.05) curTime = 0;
		playing = true;
		if (inst != null)
		{
			inst.pitch = speed;
			inst.time = curTime * 1000;
			inst.play();
		}
		if (voices != null)
		{
			voices.pitch = speed;
			voices.time = curTime * 1000;
			voices.play();
		}
	}

	function pausePlayback()
	{
		playing = false;
		if (inst != null) inst.pause();
		if (voices != null) voices.pause();
	}

	function stop()
	{
		pausePlayback();
		seek(0);
		tlOff = 0;
		tlDirty = true;
	}

	function seek(t:Float)
	{
		curTime = Math.max(0, Math.min(songLen, t));
		if (inst != null) inst.time = curTime * 1000;
		if (voices != null) voices.time = curTime * 1000;
	}

	function zoomTimeline(f:Float, anchorPx:Float = -1)
	{
		if (anchorPx < 0) anchorPx = tlW / 2;
		var anchor:Float = timeAt(anchorPx);
		tlPps = Math.max(6, Math.min(600, tlPps * f));
		tlOff = Math.max(0, anchor - anchorPx / tlPps);
		tlDirty = true;
	}

	function openChart()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Open Psych Chart', [new FileFilter('Psych chart', '*.json')], function()
		{
			if (fileDialog.data == null) return;
			try
			{
				loadChart(fileDialog.data, fileDialog.path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read chart: ' + e);
			}
		});
	}

	function loadChart(raw:String, path:String)
	{
		var root:Dynamic = Json.parse(raw);
		var s:Dynamic = (root.song == null || Std.isOfType(root.song, String)) ? root : root.song;

		var nm:String = Std.isOfType(s.song, String) ? s.song : '';
		if (nm == '' && path != null) nm = Path.withoutExtension(Path.withoutDirectory(path));
		chartName = nm;
		stageName = s.stage == null ? '-' : Std.string(s.stage);
		p1Name = s.player1 == null ? '-' : Std.string(s.player1);
		p2Name = s.player2 == null ? '-' : Std.string(s.player2);
		gfName = s.gfVersion != null ? Std.string(s.gfVersion) : (s.player3 != null ? Std.string(s.player3) : '-');
		bpm = s.bpm == null ? 100 : Std.parseFloat(Std.string(s.bpm));
		if (Math.isNaN(bpm) || bpm <= 0) bpm = 100;

		sections = [];
		beats = [];
		rawNotes = [];
		var t:Float = 0;
		var curBpm:Float = bpm;
		var list:Array<Dynamic> = s.notes == null ? [] : s.notes;
		for (sec in list)
		{
			if (sec.changeBPM == true && sec.bpm != null) curBpm = Std.parseFloat(Std.string(sec.bpm));
			var nBeats:Float = sec.sectionBeats != null ? Std.parseFloat(Std.string(sec.sectionBeats)) : (sec.lengthInSteps != null ? sec.lengthInSteps / 4 : 4);
			if (Math.isNaN(nBeats) || nBeats <= 0) nBeats = 4;
			var beatLen:Float = 60 / Math.max(1, curBpm);
			sections.push({
				start: t,
				end: t + nBeats * beatLen,
				mustHit: sec.mustHitSection == true,
				gf: sec.gfSection == true,
				bpm: curBpm,
				alt: sec.altAnim == true
			});
			for (b in 0...Std.int(Math.ceil(nBeats)))
				beats.push(t + b * beatLen);

			var sn:Array<Dynamic> = sec.sectionNotes;
			if (sn != null)
				for (n in sn)
				{
					var arr:Array<Dynamic> = n;
					if (arr == null || arr.length < 2) continue;
					var lane:Int = Std.int(nz(arr[1], 0));
					if (lane < 0) continue;
					rawNotes.push({
						t: nz(arr[0], 0) / 1000,
						lane: lane,
						len: arr.length > 2 ? nz(arr[2], 0) : 0,
						ntype: arr.length > 3 && Std.isOfType(arr[3], String) ? Std.string(arr[3]) : '',
						sec: sections.length - 1
					});
				}
			t += nBeats * beatLen;
		}
		songLen = Math.max(1, t);

		loadAudio(nm);

		var modRoot:String = findModRoot(path);
		if (inst == null || voices == null) loadAudioFromDisk(modRoot, path);
		var stageInfo:String = loadStage(modRoot, s.stage == null ? '' : Std.string(s.stage), p1Name, p2Name, gfName);
		buildCharEvents();

		curTime = 0;
		tlOff = 0;
		tlPps = 80;
		chartInfo.text = 'Song:  ' + chartName + '\nBPM:   ' + bpm + '\nStage: ' + stageName + '\nBF:    ' + p1Name + '\nDad:   ' + p2Name + '\nGF:    '
			+ gfName + '\nSections: ' + sections.length + '\nLength: ' + fmt(songLen) + '\n' + stageInfo + (inst == null ? '\n\n(no audio found)' : '');
		setStatus('Chart loaded: ' + chartName + (inst == null ? '  (audio not found)' : ''));
		tlDirty = true;
	}

	function loadAudio(nm:String)
	{
		pausePlayback();
		if (inst != null)
		{
			inst.destroy();
			inst = null;
		}
		if (voices != null)
		{
			voices.destroy();
			voices = null;
		}

		try
		{
			var snd:Dynamic = Paths.inst(nm);
			if (snd != null)
			{
				inst = FlxG.sound.load(snd);
				inst.looped = false;
				if (inst.length > 0) songLen = Math.max(songLen, inst.length / 1000);
			}
		}
		catch (e:Dynamic) {}

		try
		{
			var v:Dynamic = Paths.voices(nm);
			if (v != null) voices = FlxG.sound.load(v);
		}
		catch (e:Dynamic) {}
	}

	function openData()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Open Camera Data', [new FileFilter('Camera data', '*.json')], function()
		{
			if (fileDialog.data == null) return;
			try
			{
				deserialize(fileDialog.data);
				unsaved = false;
				pending = false;
				setStatus('Loaded ' + fileDialog.path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read camera data');
			}
		});
	}

	function serialize():String
		return Json.stringify({version: 1, song: chartName, bpm: bpm, keyframes: keys}, null, '\t');

	function deserialize(raw:String)
	{
		var root:Dynamic = Json.parse(raw);
		var list:Array<Dynamic> = Std.isOfType(root, Array) ? root : root.keyframes;
		if (list == null) throw 'no keyframes';

		var out:Array<CamKey> = [];
		for (k in list)
			out.push({
				t: k.t == null ? 0 : k.t,
				x: k.x == null ? 0 : k.x,
				y: k.y == null ? 0 : k.y,
				zoom: k.zoom == null ? 1 : k.zoom,
				angle: k.angle == null ? 0 : k.angle,
				ease: k.ease == null ? 'linear' : k.ease,
				focus: k.focus == null ? 'free' : k.focus
			});
		snap();
		keys = out;
		sanitizeKeys();
		sortKeys();
		sel = keys.length > 0 ? 0 : -1;
		loadInspector();
	}

	function saveFile()
	{
		if (!fileDialog.completed) return;
		var name:String = (chartName != '' ? chartName : 'camera') + '-camera.json';
		fileDialog.save(name, serialize(), function()
		{
			unsaved = false;
			pending = false;
			setStatus('Saved ' + name);
		});
	}

	function exportLua()
	{
		if (keys.length == 0)
		{
			setStatus('Nothing to export');
			return;
		}
		if (!fileDialog.completed) return;

		var l:Array<String> = [];
		l.push('-- Generated by Camera Editor: ' + chartName);
		l.push('local keys = {');
		for (k in keys)
			l.push("    {t = " + Std.int(k.t * 1000) + ", x = " + k.x + ", y = " + k.y + ", zoom = " + k.zoom + ", angle = " + k.angle + ", ease = '" + k.ease
				+ "', focus = '" + k.focus + "'},");
		l.push('}');
		l.push('');
		l.push('local eases = {');
		l.push('    linear = function(t) return t end,');
		l.push('    quadIn = function(t) return t * t end,');
		l.push('    quadOut = function(t) return 1 - (1 - t) * (1 - t) end,');
		l.push('    quadInOut = function(t) if t < 0.5 then return 2 * t * t end return 1 - 2 * (1 - t) * (1 - t) end,');
		l.push('    cubeIn = function(t) return t ^ 3 end,');
		l.push('    cubeOut = function(t) return 1 - (1 - t) ^ 3 end,');
		l.push('    cubeInOut = function(t) if t < 0.5 then return 4 * t ^ 3 end return 1 - ((-2 * t + 2) ^ 3) / 2 end,');
		l.push('    sineIn = function(t) return 1 - math.cos(t * math.pi / 2) end,');
		l.push('    sineOut = function(t) return math.sin(t * math.pi / 2) end,');
		l.push('    sineInOut = function(t) return -(math.cos(math.pi * t) - 1) / 2 end,');
		l.push('    expoOut = function(t) if t >= 1 then return 1 end return 1 - 2 ^ (-10 * t) end,');
		l.push('    backOut = function(t) local u = t - 1 return 1 + 2.70158 * u ^ 3 + 1.70158 * u ^ 2 end,');
		l.push('    elasticOut = function(t) return 2 ^ (-10 * t) * math.sin((t - 0.1) * 2 * math.pi / 0.4) + 1 end,');
		l.push('    bounceOut = function(t)');
		l.push('        if t < 1 / 2.75 then return 7.5625 * t * t end');
		l.push('        if t < 2 / 2.75 then t = t - 1.5 / 2.75 return 7.5625 * t * t + 0.75 end');
		l.push('        if t < 2.5 / 2.75 then t = t - 2.25 / 2.75 return 7.5625 * t * t + 0.9375 end');
		l.push('        t = t - 2.625 / 2.75');
		l.push('        return 7.5625 * t * t + 0.984375');
		l.push('    end');
		l.push('}');
		l.push('');
		l.push('local function ease(name, t)');
		l.push('    local f = eases[name]');
		l.push('    if f then return f(t) end');
		l.push('    return t');
		l.push('end');
		l.push('');
		l.push('local function resolve(k)');
		l.push("    if k.focus == 'bf' then return getMidpointX('boyfriend') + k.x, getMidpointY('boyfriend') + k.y end");
		l.push("    if k.focus == 'dad' then return getMidpointX('dad') + k.x, getMidpointY('dad') + k.y end");
		l.push("    if k.focus == 'gf' then return getMidpointX('gf') + k.x, getMidpointY('gf') + k.y end");
		l.push('    return k.x, k.y');
		l.push('end');
		l.push('');
		l.push('function onUpdatePost(elapsed)');
		l.push('    local pos = getSongPosition()');
		l.push('    if pos < keys[1].t then return end');
		l.push('    local a, b = keys[#keys], nil');
		l.push('    for i = 1, #keys - 1 do');
		l.push('        if pos >= keys[i].t and pos < keys[i + 1].t then a, b = keys[i], keys[i + 1] break end');
		l.push('    end');
		l.push('    local x, y = resolve(a)');
		l.push('    local z, r = a.zoom, a.angle');
		l.push("    if b ~= nil and b.ease ~= 'CUT' then");
		l.push('        local p = ease(b.ease, (pos - a.t) / (b.t - a.t))');
		l.push('        local bx, by = resolve(b)');
		l.push('        x = x + (bx - x) * p  y = y + (by - y) * p');
		l.push('        z = z + (b.zoom - z) * p  r = r + (b.angle - r) * p');
		l.push('    end');
		l.push("    setProperty('isCameraOnForcedPos', true)");
		l.push("    setProperty('camFollow.x', x)  setProperty('camFollow.y', y)");
		l.push("    setProperty('defaultCamZoom', z)  setProperty('camGame.angle', r)");
		l.push('end');

		var name:String = (chartName != '' ? chartName : 'camera') + '-camera.lua';
		fileDialog.save(name, l.join('\n'), function() setStatus('Exported ' + name));
	}

	function exitEditor()
	{
		if (!unsaved)
		{
			if (inst != null) inst.stop();
			if (voices != null) voices.stop();
			MusicBeatState.switchState(new SonicEditorMenu());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
		}
		else openSubState(new ExitConfirmationPrompt());
	}

	function setStatus(msg:String)
	{
		if (statusText != null) statusText.text = msg;
	}

	function buildMenuBar()
	{
		var bar:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 24, 0xFF2B2B3E);
		ov(bar);

		menuHL = new FlxSprite().makeGraphic(MENU_W, 24, 0xFF44446A);
		menuHL.visible = false;
		ov(menuHL);

		for (i in 0...menuNames.length)
		{
			menuX.push(6 + i * MENU_W);
			var t:FlxText = new FlxText(6 + i * MENU_W, 4, MENU_W, menuNames[i], 14);
			t.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, CENTER);
			ov(t);
		}

		dropGroup = new FlxGroup();
		add(dropGroup);
		dropHL = new FlxSprite().makeGraphic(DROP_W, 22, 0xFF44446A);
		dropHL.visible = false;
	}

	function menuItems(i:Int):Array<CamMenuItem>
	{
		return switch (i)
		{
			case 0:
				[
					{label: 'Open Chart (Psych .json)...', cb: openChart},
					{label: 'Open Camera Data...', cb: openData},
					{label: 'Save                Ctrl+S', cb: saveFile},
					{label: 'Export Lua script', cb: exportLua},
					{label: 'Exit                Esc', cb: exitEditor}
				];
			case 1:
				[
					{label: 'Undo                Ctrl+Z', cb: undo},
					{label: 'Redo                Ctrl+Y', cb: redo},
					{label: 'Add Keyframe        K', cb: function() addKeyAt(curTime)},
					{label: 'Duplicate           Ctrl+D', cb: duplicateSel},
					{label: 'Delete              Del', cb: deleteSel},
					{label: 'Generate from sections', cb: generateFromSections},
					{label: 'Generate from notes', cb: generateFromNotes},
					{label: (snapBeats ? '[x]' : '[ ]') + ' Snap to beats', cb: function() snapBeats = !snapBeats},
					{label: 'Clear all keyframes', cb: clearKeys},
					{
						label: (askEnabled ? '[x]' : '[ ]') + ' Save prompts',
						cb: function() askEnabled = !askEnabled
					}
				];
			case 2:
				[
					{
						label: (showBeats ? '[x]' : '[ ]') + ' Beat grid',
						cb: function()
						{
							showBeats = !showBeats;
							tlDirty = true;
						}
					},
					{
						label: (showSections ? '[x]' : '[ ]') + ' Section lane',
						cb: function()
						{
							showSections = !showSections;
							tlDirty = true;
						}
					},
					{label: (showSafe ? '[x]' : '[ ]') + ' Safe frame', cb: function() showSafe = !showSafe},
					{label: (followHead ? '[x]' : '[ ]') + ' Follow playhead', cb: function() followHead = !followHead},
					{label: (charAnims ? '[x]' : '[ ]') + ' Character animations', cb: function() charAnims = !charAnims},
					{label: (luaLive ? '[x]' : '[ ]') + ' Run stage script (onUpdate)', cb: function() luaLive = !luaLive},
					{label: 'Timeline zoom in', cb: function() zoomTimeline(1.25)},
					{label: 'Timeline zoom out', cb: function() zoomTimeline(0.8)}
				];
			case 3:
				[
					{label: 'Play / Pause        Space', cb: togglePlay},
					{label: 'Stop', cb: stop},
					{label: 'Speed 0.5x', cb: function() setSpeed(0.5)},
					{label: 'Speed 1x', cb: function() setSpeed(1)},
					{label: 'Speed 1.5x', cb: function() setSpeed(1.5)},
					{label: 'Previous keyframe   [', cb: function() jumpKey(-1)},
					{label: 'Next keyframe       ]', cb: function() jumpKey(1)}
				];
			default:
				[
					{label: 'Drag video: move camera (creates keyframe)', cb: function() {}},
					{label: 'Mouse wheel on video: zoom', cb: function() {}},
					{label: 'Double-click keyframe lane: add', cb: function() {}},
					{label: 'Ctrl+wheel timeline: zoom, wheel: scroll', cb: function() {}},
					{label: 'Drag diamond: move keyframe in time', cb: function() {}},
					{label: 'Notes lane: BF/DAD/GF notes drive anims', cb: function() {}}
				];
		}
	}

	function openDrop(i:Int)
	{
		closeDrop();
		openMenu = i;
		dropItems = menuItems(i);

		var x:Float = menuX[i];
		var h:Int = dropItems.length * 22 + 6;
		var box:FlxSprite = new FlxSprite(x, 24).makeGraphic(DROP_W, h, 0xFF2B2B3E);
		box.cameras = [overlayCam];
		dropGroup.add(box);

		dropHL.cameras = [overlayCam];
		dropGroup.add(dropHL);

		for (n in 0...dropItems.length)
		{
			var t:FlxText = new FlxText(x + 10, 27 + n * 22, DROP_W - 12, dropItems[n].label, 13);
			t.setFormat(Paths.font('vcr.ttf'), 13, FlxColor.WHITE, LEFT);
			t.cameras = [overlayCam];
			dropGroup.add(t);
		}
	}

	function closeDrop()
	{
		for (m in dropGroup.members)
			if (m != null && m != dropHL) m.destroy();
		dropGroup.clear();
		dropHL.visible = false;
		openMenu = -1;
	}

	function dropIndexAt(mx:Float, my:Float):Int
	{
		if (openMenu < 0) return -1;
		var x:Float = menuX[openMenu];
		if (mx < x || mx > x + DROP_W) return -1;
		var idx:Int = Std.int((my - 27) / 22);
		return (my >= 27 && idx >= 0 && idx < dropItems.length) ? idx : -1;
	}

	function updateMenu():Bool
	{
		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		var overBar:Bool = my >= 0 && my < 24;
		var hover:Int = -1;
		if (overBar)
			for (i in 0...menuNames.length)
				if (mx >= menuX[i] && mx < menuX[i] + MENU_W) hover = i;

		menuHL.visible = hover >= 0 || openMenu >= 0;
		if (menuHL.visible) menuHL.x = menuX[hover >= 0 ? hover : openMenu];

		if (openMenu >= 0 && hover >= 0 && hover != openMenu) openDrop(hover);

		if (openMenu >= 0)
		{
			var idx:Int = dropIndexAt(mx, my);
			dropHL.visible = idx >= 0;
			if (idx >= 0) dropHL.setPosition(menuX[openMenu], 26 + idx * 22);
		}

		if (!FlxG.mouse.justPressed) return false;

		if (overBar)
		{
			if (hover >= 0 && hover != openMenu) openDrop(hover);
			else closeDrop();
			return true;
		}
		if (openMenu >= 0)
		{
			var idx:Int = dropIndexAt(mx, my);
			var items:Array<CamMenuItem> = dropItems;
			closeDrop();
			if (idx >= 0) items[idx].cb();
			return true;
		}
		return false;
	}

	function jumpKey(dir:Int)
	{
		if (keys.length == 0) return;
		var target:Int = -1;
		if (dir > 0)
		{
			for (i in 0...keys.length)
				if (keys[i].t > curTime + 0.01)
				{
					target = i;
					break;
				}
		}
		else
		{
			var i:Int = keys.length - 1;
			while (i >= 0)
			{
				if (keys[i].t < curTime - 0.01)
				{
					target = i;
					break;
				}
				i--;
			}
		}
		if (target < 0) return;
		selectKey(target);
		seek(keys[target].t);
	}

	function mouseIn(x:Float, y:Float, w:Float, h:Float):Bool
		return FlxG.mouse.x >= x && FlxG.mouse.x < x + w && FlxG.mouse.y >= y && FlxG.mouse.y < y + h;

	function refreshAll()
	{
		tlDirty = true;
		applyCamera();
	}

	override function update(elapsed:Float)
	{
		if (popupClosing) finishClosePopup();

		var typing:Bool = PsychUIInputText.focusOn != null;
		ClientPrefs.toggleVolumeKeys(!typing);

		if (modal)
		{
			super.update(elapsed);
			return;
		}

		var consumed:Bool = updateMenu();

		if (!typing)
		{
			handleKeys();
			if (!consumed && openMenu < 0)
			{
				handlePreviewMouse();
				handleTimelineMouse();
			}
		}

		if (playing)
		{
			if (inst != null)
			{
				curTime = inst.time / 1000;
				if (!inst.playing || curTime >= songLen) pausePlayback();
			}
			else
			{
				curTime += elapsed * speed;
				if (curTime >= songLen) pausePlayback();
			}

			if (followHead && tx(curTime) > tlW - 40)
			{
				tlOff = Math.max(0, curTime - 1);
				tlDirty = true;
			}
		}

		if (pending && commitTimer > 0 && !FlxG.mouse.pressed)
		{
			commitTimer -= elapsed;
			if (commitTimer <= 0) commitPending();
		}

		if (tlDirty) redrawTimeline();

		var hx:Float = tx(curTime);
		head.visible = hx >= 0 && hx < tlW;
		head.x = TLX + hx - 1;

		updateChars();
		applyCamera();
		runStageUpdate(elapsed);
		timeText.text = fmt(curTime) + ' / ' + fmt(songLen) + (unsaved ? '   * unsaved' : '') + '   keys: ' + keys.length;

		super.update(elapsed);
	}

	function handleKeys()
	{
		var ctrl:Bool = FlxG.keys.pressed.CONTROL;

		if (FlxG.keys.justPressed.ESCAPE)
		{
			if (openMenu >= 0) closeDrop();
			else exitEditor();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.S) saveFile();
		if (ctrl && FlxG.keys.justPressed.Z) undo();
		if (ctrl && FlxG.keys.justPressed.Y) redo();
		if (ctrl && FlxG.keys.justPressed.D) duplicateSel();
		if (ctrl) return;

		if (FlxG.keys.justPressed.SPACE) togglePlay();
		if (FlxG.keys.justPressed.K) addKeyAt(curTime);
		if (FlxG.keys.justPressed.DELETE) deleteSel();
		if (FlxG.keys.justPressed.LBRACKET) jumpKey(-1);
		if (FlxG.keys.justPressed.RBRACKET) jumpKey(1);
		if (FlxG.keys.justPressed.HOME) seek(0);
		if (FlxG.keys.justPressed.END) seek(songLen);

		var step:Float = FlxG.keys.pressed.SHIFT ? 1.0 : 0.1;
		if (FlxG.keys.justPressed.LEFT)
		{
			seek(curTime - step);
			tlDirty = true;
		}
		if (FlxG.keys.justPressed.RIGHT)
		{
			seek(curTime + step);
			tlDirty = true;
		}
	}

	function handlePreviewMouse()
	{
		var over:Bool = mouseIn(PX, PY, PW, PH);

		if (over && FlxG.mouse.wheel != 0 && !playing)
		{
			ensureKeyAtPlayhead();
			if (sel >= 0)
			{
				var k:CamKey = keys[sel];
				k.zoom = r2(Math.max(0.1, Math.min(6, k.zoom * (FlxG.mouse.wheel > 0 ? 1.06 : 1 / 1.06))));
				loadInspector();
				changed('Keyframe at ' + fmt(k.t) + ' zoom changed', false);
			}
		}

		if (FlxG.mouse.justPressed && over)
		{
			if (playing) setStatus('Pause the video to edit the camera');
			else
			{
				panning = true;
				panMoved = false;
			}
		}

		if (panning && FlxG.mouse.pressed)
		{
			var dx:Float = FlxG.mouse.deltaX;
			var dy:Float = FlxG.mouse.deltaY;
			if (dx != 0 || dy != 0)
			{
				if (!panMoved)
				{
					panMoved = true;
					ensureKeyAtPlayhead();
				}
				if (sel >= 0)
				{
					var k:CamKey = keys[sel];
					var scale:Float = 0.5 * Math.max(0.1, k.zoom);
					k.x = r2(k.x - dx / scale);
					k.y = r2(k.y - dy / scale);
					loadInspector();
				}
			}
		}

		if (panning && FlxG.mouse.justReleased)
		{
			panning = false;
			if (panMoved && sel >= 0 && sel < keys.length) changed('Camera position at ' + fmt(keys[sel].t) + ' changed', true);
		}
	}

	function ensureKeyAtPlayhead()
	{
		var i:Int = findKeyNear(curTime);
		if (i >= 0)
		{
			if (i != sel)
			{
				sel = i;
				loadInspector();
			}
			if (!editSnapped)
			{
				snap();
				editSnapped = true;
			}
			return;
		}
		addKeyAt(curTime, false);
		editSnapped = true;
	}

	function handleTimelineMouse()
	{
		var mx:Float = FlxG.mouse.x - TLX;
		var my:Float = FlxG.mouse.y - TLY;
		var inTl:Bool = mx >= 0 && mx < tlW && my >= 0 && my < TL_H;

		if (inTl && FlxG.mouse.wheel != 0)
		{
			if (FlxG.keys.pressed.CONTROL) zoomTimeline(FlxG.mouse.wheel > 0 ? 1.15 : 1 / 1.15, mx);
			else
			{
				tlOff = Math.max(0, tlOff - FlxG.mouse.wheel * 40 / tlPps);
				tlDirty = true;
			}
		}

		if (FlxG.mouse.justPressed && inTl)
		{
			var hit:Int = -1;
			if (my >= KEY_Y && my < KEY_Y + KEY_H)
			{
				var best:Float = 9;
				for (i in 0...keys.length)
				{
					var d:Float = Math.abs(tx(keys[i].t) - mx);
					if (d < best)
					{
						best = d;
						hit = i;
					}
				}
			}

			if (hit >= 0)
			{
				selectKey(hit);
				dragKey = hit;
				dragGrab = timeAt(mx) - keys[hit].t;
				dragMoved = false;
			}
			else
			{
				var now:Float = Timer.stamp();
				if (my >= KEY_Y && my < KEY_Y + KEY_H && now - lastClick < 0.35 && !playing)
					addKeyAt(Math.max(0, snapT(timeAt(mx))));
				else
				{
					commitPending();
					scrubbing = true;
					seek(timeAt(mx));
					tlDirty = true;
				}
				lastClick = now;
			}
		}

		if (scrubbing && FlxG.mouse.pressed) seek(timeAt(mx));

		if (dragKey >= 0 && dragKey < keys.length && FlxG.mouse.pressed)
		{
			var nt:Float = r2(Math.max(0, snapT(timeAt(mx) - dragGrab)));
			if (Math.abs(nt - keys[dragKey].t) > 0.001)
			{
				if (!dragMoved)
				{
					dragMoved = true;
					snap();
				}
				keys[dragKey].t = nt;
				sortKeys();
				dragKey = sel;
				loadInspector();
			}
		}

		if (FlxG.mouse.justReleased)
		{
			scrubbing = false;
			if (dragKey >= 0)
			{
				if (dragMoved && sel >= 0 && sel < keys.length) changed('Keyframe moved to ' + fmt(keys[sel].t), true);
				dragKey = -1;
				dragMoved = false;
			}
		}
	}

	override function destroy()
	{
		ClientPrefs.toggleVolumeKeys(true);
		if (inst != null) inst.destroy();
		if (voices != null) voices.destroy();

		super.destroy();

		if (viewCam != null) FlxG.cameras.remove(viewCam);
		if (overlayCam != null) FlxG.cameras.remove(overlayCam);
		viewCam = null;
		overlayCam = null;
	}
}

enum CLExpr
{
	ENil;
	ETrue;
	EFalse;
	ENum(v:Float);
	EStr(s:String);
	EName(n:String);
	EIndex(o:CLExpr, k:CLExpr);
	ECall(f:CLExpr, args:Array<CLExpr>);
	EMethod(o:CLExpr, name:String, args:Array<CLExpr>);
	EFunc(params:Array<String>, body:Array<CLStmt>);
	EBin(op:String, a:CLExpr, b:CLExpr);
	EUn(op:String, a:CLExpr);
	ETable(pos:Array<CLExpr>, keys:Array<CLExpr>, vals:Array<CLExpr>);
	EParen(e:CLExpr);
}

enum CLStmt
{
	SLocal(names:Array<String>, exprs:Array<CLExpr>);
	SAssign(targets:Array<CLExpr>, exprs:Array<CLExpr>);
	SCall(e:CLExpr);
	SIf(conds:Array<CLExpr>, blocks:Array<Array<CLStmt>>, els:Array<CLStmt>);
	SWhile(c:CLExpr, body:Array<CLStmt>);
	SRepeat(body:Array<CLStmt>, c:CLExpr);
	SNumFor(v:String, a:CLExpr, b:CLExpr, step:CLExpr, body:Array<CLStmt>);
	SGenFor(names:Array<String>, exprs:Array<CLExpr>, body:Array<CLStmt>);
	SReturn(exprs:Array<CLExpr>);
	SBreak;
	SLocalFunc(name:String, params:Array<String>, body:Array<CLStmt>);
	SFunc(target:CLExpr, params:Array<String>, body:Array<CLStmt>);
	SDo(body:Array<CLStmt>);
}

class CLTok
{
	public var kind:Int;
	public var s:String;
	public var n:Float;
	public var line:Int;

	public function new(kind:Int, s:String, n:Float, line:Int)
	{
		this.kind = kind;
		this.s = s;
		this.n = n;
		this.line = line;
	}
}

class CLScope
{
	public var vars:Map<String, Dynamic> = new Map();
	public var parent:CLScope;

	public function new(?parent:CLScope)
	{
		this.parent = parent;
	}
}

class CLFunc
{
	public var params:Array<String>;
	public var body:Array<CLStmt>;
	public var scope:CLScope;

	public function new(params:Array<String>, body:Array<CLStmt>, scope:CLScope)
	{
		this.params = params;
		this.body = body;
		this.scope = scope;
	}
}

class CLTable
{
	public var ints:Map<Int, Dynamic> = new Map();
	public var strs:Map<String, Dynamic> = new Map();
	public var skeys:Array<String> = [];
	public var len:Int = 0;

	public function new() {}

	public function get(k:Dynamic):Dynamic
	{
		if (k == null) return null;
		if (Std.isOfType(k, Float))
		{
			var f:Float = k;
			if (f == Math.floor(f) && Math.abs(f) < 1e9) return ints.get(Std.int(f));
			return strs.get('\u0001' + f);
		}
		if (Std.isOfType(k, String))
		{
			var s:String = k;
			return strs.get(s);
		}
		return strs.get('\u0002' + Std.string(k));
	}

	public function set(k:Dynamic, v:Dynamic):Void
	{
		if (k == null) throw 'table index is nil';
		if (Std.isOfType(k, Float))
		{
			var f:Float = k;
			if (f == Math.floor(f) && Math.abs(f) < 1e9)
			{
				var i:Int = Std.int(f);
				if (v == null)
				{
					ints.remove(i);
					if (i >= 1 && i <= len) len = i - 1;
				}
				else
				{
					ints.set(i, v);
					if (i == len + 1)
					{
						len = i;
						while (ints.exists(len + 1))
							len++;
					}
				}
				return;
			}
			setStr('\u0001' + f, v);
			return;
		}
		if (Std.isOfType(k, String))
		{
			var s:String = k;
			setStr(s, v);
			return;
		}
		setStr('\u0002' + Std.string(k), v);
	}

	function setStr(k:String, v:Dynamic):Void
	{
		if (v == null)
		{
			if (strs.exists(k))
			{
				strs.remove(k);
				skeys.remove(k);
			}
		}
		else
		{
			if (!strs.exists(k)) skeys.push(k);
			strs.set(k, v);
		}
	}

	public function keyList():Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		var ik:Array<Int> = [for (k in ints.keys()) k];
		ik.sort(function(a:Int, b:Int):Int return a - b);
		for (k in ik)
			out.push(k);
		for (k in skeys)
		{
			if (k.charAt(0) == '\u0001') out.push(Std.parseFloat(k.substr(1)));
			else if (k.charAt(0) == '\u0002') out.push(k.substr(1) == 'true');
			else out.push(k);
		}
		return out;
	}
}

class CLParser
{
	static final KEYWORDS:Array<String> = [
		'and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in', 'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true',
		'until', 'while'
	];

	var toks:Array<CLTok>;
	var p:Int = 0;

	function new(toks:Array<CLTok>)
	{
		this.toks = toks;
	}

	static inline function isDigit(c:String):Bool
		return c.length == 1 && c >= '0' && c <= '9';

	static inline function isHex(c:String):Bool
		return isDigit(c) || (c.length == 1 && ((c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')));

	static inline function isNameStart(c:String):Bool
		return c.length == 1 && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_');

	static inline function isNameChar(c:String):Bool
		return isNameStart(c) || isDigit(c);

	static function longLevel(s:String, i:Int):Int
	{
		if (s.charAt(i) != '[') return -1;
		var j:Int = i + 1;
		var lvl:Int = 0;
		while (s.charAt(j) == '=')
		{
			lvl++;
			j++;
		}
		return s.charAt(j) == '[' ? lvl : -1;
	}

	public static function parse(src:String):Array<CLStmt>
	{
		var ps:CLParser = new CLParser(lex(src));
		var body:Array<CLStmt> = ps.block();
		if (ps.cur().kind != 0) ps.fail('unexpected symbol');
		return body;
	}

	public static function lex(src:String):Array<CLTok>
	{
		var out:Array<CLTok> = [];
		var i:Int = 0;
		var line:Int = 1;
		var n:Int = src.length;
		while (i < n)
		{
			var c:String = src.charAt(i);
			if (c == '\n')
			{
				line++;
				i++;
				continue;
			}
			if (c == ' ' || c == '\t' || c == '\r')
			{
				i++;
				continue;
			}
			if (c == '-' && src.charAt(i + 1) == '-')
			{
				i += 2;
				var lvl:Int = longLevel(src, i);
				if (lvl >= 0)
				{
					var close:String = ']' + StringTools.lpad('', '=', lvl) + ']';
					var e:Int = src.indexOf(close, i);
					var stop:Int = e < 0 ? n : e + close.length;
					for (j in i...stop)
						if (src.charAt(j) == '\n') line++;
					i = stop;
				}
				else
				{
					while (i < n && src.charAt(i) != '\n')
						i++;
				}
				continue;
			}
			if (c == '[')
			{
				var lv:Int = longLevel(src, i);
				if (lv >= 0)
				{
					var cl:String = ']' + StringTools.lpad('', '=', lv) + ']';
					var st:Int = i + lv + 2;
					if (src.charAt(st) == '\r') st++;
					if (src.charAt(st) == '\n')
					{
						st++;
						line++;
					}
					var en:Int = src.indexOf(cl, st);
					if (en < 0) throw 'unfinished long string';
					var text:String = src.substring(st, en);
					for (j in 0...text.length)
						if (text.charAt(j) == '\n') line++;
					out.push(new CLTok(3, text, 0, line));
					i = en + cl.length;
					continue;
				}
			}
			if (c == '"' || c == "'")
			{
				var sb:StringBuf = new StringBuf();
				i++;
				while (i < n && src.charAt(i) != c)
				{
					var ch:String = src.charAt(i);
					if (ch == '\\')
					{
						i++;
						var esc:String = src.charAt(i);
						if (esc == 'n') sb.add('\n');
						else if (esc == 't') sb.add('\t');
						else if (esc == 'r') sb.add('\r');
						else sb.add(esc);
					}
					else
					{
						if (ch == '\n') line++;
						sb.add(ch);
					}
					i++;
				}
				i++;
				out.push(new CLTok(3, sb.toString(), 0, line));
				continue;
			}
			if (isDigit(c) || (c == '.' && isDigit(src.charAt(i + 1))))
			{
				var j:Int = i;
				if (c == '0' && (src.charAt(i + 1) == 'x' || src.charAt(i + 1) == 'X'))
				{
					j = i + 2;
					while (isHex(src.charAt(j)))
						j++;
					var hv:Null<Int> = Std.parseInt(src.substring(i, j));
					out.push(new CLTok(2, '', hv == null ? 0 : hv, line));
				}
				else
				{
					while (isDigit(src.charAt(j)))
						j++;
					if (src.charAt(j) == '.')
					{
						j++;
						while (isDigit(src.charAt(j)))
							j++;
					}
					if (src.charAt(j) == 'e' || src.charAt(j) == 'E')
					{
						var k:Int = j + 1;
						if (src.charAt(k) == '+' || src.charAt(k) == '-') k++;
						if (isDigit(src.charAt(k)))
						{
							j = k;
							while (isDigit(src.charAt(j)))
								j++;
						}
					}
					out.push(new CLTok(2, '', Std.parseFloat(src.substring(i, j)), line));
				}
				i = j;
				continue;
			}
			if (isNameStart(c))
			{
				var j2:Int = i + 1;
				while (j2 < n && isNameChar(src.charAt(j2)))
					j2++;
				var w:String = src.substring(i, j2);
				out.push(new CLTok(KEYWORDS.indexOf(w) >= 0 ? 5 : 1, w, 0, line));
				i = j2;
				continue;
			}
			var three:String = src.substr(i, 3);
			var two:String = src.substr(i, 2);
			if (three == '...')
			{
				out.push(new CLTok(4, three, 0, line));
				i += 3;
				continue;
			}
			if (two == '==' || two == '~=' || two == '<=' || two == '>=' || two == '..')
			{
				out.push(new CLTok(4, two, 0, line));
				i += 2;
				continue;
			}
			if ('+-*/%^#<>=(){}[];:,.'.indexOf(c) >= 0)
			{
				out.push(new CLTok(4, c, 0, line));
				i++;
				continue;
			}
			throw 'line ' + line + ': unexpected character ' + c;
		}
		out.push(new CLTok(0, '<eof>', 0, line));
		return out;
	}

	function cur():CLTok
		return toks[p];

	function peek():CLTok
		return toks[Std.int(Math.min(p + 1, toks.length - 1))];

	function next():CLTok
	{
		var t:CLTok = toks[p];
		if (p < toks.length - 1) p++;
		return t;
	}

	function isSym(s:String):Bool
	{
		var t:CLTok = cur();
		return t.kind == 4 && t.s == s;
	}

	function acceptSym(s:String):Bool
	{
		if (isSym(s))
		{
			next();
			return true;
		}
		return false;
	}

	function acceptKw(s:String):Bool
	{
		var t:CLTok = cur();
		if (t.kind == 5 && t.s == s)
		{
			next();
			return true;
		}
		return false;
	}

	function fail(msg:String):Void
	{
		throw 'line ' + cur().line + ': ' + msg + ' near ' + cur().s;
	}

	function expectSym(s:String):Void
	{
		if (!acceptSym(s)) fail('expected ' + s);
	}

	function expectKw(s:String):Void
	{
		if (!acceptKw(s)) fail('expected ' + s);
	}

	function name():String
	{
		var t:CLTok = cur();
		if (t.kind != 1) fail('name expected');
		next();
		return t.s;
	}

	function endsBlock(t:CLTok):Bool
		return t.kind == 0 || (t.kind == 5 && (t.s == 'end' || t.s == 'else' || t.s == 'elseif' || t.s == 'until'));

	function block():Array<CLStmt>
	{
		var out:Array<CLStmt> = [];
		while (true)
		{
			var t:CLTok = cur();
			if (endsBlock(t)) break;
			if (t.kind == 4 && t.s == ';')
			{
				next();
				continue;
			}
			if (t.kind == 5 && t.s == 'return')
			{
				next();
				var exprs:Array<CLExpr> = [];
				var c:CLTok = cur();
				if (!(endsBlock(c) || (c.kind == 4 && c.s == ';'))) exprs = exprList();
				acceptSym(';');
				out.push(CLStmt.SReturn(exprs));
				break;
			}
			out.push(statement());
		}
		return out;
	}

	function statement():CLStmt
	{
		var t:CLTok = cur();
		if (t.kind == 5)
		{
			if (t.s == 'if') return ifStmt();
			if (t.s == 'while')
			{
				next();
				var wc:CLExpr = expr();
				expectKw('do');
				var wb:Array<CLStmt> = block();
				expectKw('end');
				return CLStmt.SWhile(wc, wb);
			}
			if (t.s == 'do')
			{
				next();
				var db:Array<CLStmt> = block();
				expectKw('end');
				return CLStmt.SDo(db);
			}
			if (t.s == 'for') return forStmt();
			if (t.s == 'repeat')
			{
				next();
				var rb:Array<CLStmt> = block();
				expectKw('until');
				var rc:CLExpr = expr();
				return CLStmt.SRepeat(rb, rc);
			}
			if (t.s == 'function') return funcStmt();
			if (t.s == 'local') return localStmt();
			if (t.s == 'break')
			{
				next();
				return CLStmt.SBreak;
			}
		}
		return exprStmt();
	}

	function ifStmt():CLStmt
	{
		next();
		var conds:Array<CLExpr> = [];
		var blocks:Array<Array<CLStmt>> = [];
		var els:Array<CLStmt> = null;
		conds.push(expr());
		expectKw('then');
		blocks.push(block());
		while (true)
		{
			if (acceptKw('elseif'))
			{
				conds.push(expr());
				expectKw('then');
				blocks.push(block());
			}
			else if (acceptKw('else'))
			{
				els = block();
				expectKw('end');
				break;
			}
			else
			{
				expectKw('end');
				break;
			}
		}
		return CLStmt.SIf(conds, blocks, els);
	}

	function forStmt():CLStmt
	{
		next();
		var n1:String = name();
		if (isSym('='))
		{
			next();
			var a:CLExpr = expr();
			expectSym(',');
			var b:CLExpr = expr();
			var st:CLExpr = null;
			if (acceptSym(',')) st = expr();
			expectKw('do');
			var nb:Array<CLStmt> = block();
			expectKw('end');
			return CLStmt.SNumFor(n1, a, b, st, nb);
		}
		var names:Array<String> = [n1];
		while (acceptSym(','))
			names.push(name());
		expectKw('in');
		var exprs:Array<CLExpr> = exprList();
		expectKw('do');
		var gb:Array<CLStmt> = block();
		expectKw('end');
		return CLStmt.SGenFor(names, exprs, gb);
	}

	function paramList():Array<String>
	{
		expectSym('(');
		var out:Array<String> = [];
		if (!isSym(')'))
		{
			out.push(name());
			while (acceptSym(','))
				out.push(name());
		}
		expectSym(')');
		return out;
	}

	function funcStmt():CLStmt
	{
		next();
		var target:CLExpr = CLExpr.EName(name());
		var isMethod:Bool = false;
		while (isSym('.') || isSym(':'))
		{
			var m:Bool = isSym(':');
			next();
			target = CLExpr.EIndex(target, CLExpr.EStr(name()));
			if (m)
			{
				isMethod = true;
				break;
			}
		}
		var params:Array<String> = paramList();
		if (isMethod) params.unshift('self');
		var body:Array<CLStmt> = block();
		expectKw('end');
		return CLStmt.SFunc(target, params, body);
	}

	function localStmt():CLStmt
	{
		next();
		if (acceptKw('function'))
		{
			var fname:String = name();
			var params:Array<String> = paramList();
			var body:Array<CLStmt> = block();
			expectKw('end');
			return CLStmt.SLocalFunc(fname, params, body);
		}
		var names:Array<String> = [name()];
		while (acceptSym(','))
			names.push(name());
		var exprs:Array<CLExpr> = [];
		if (acceptSym('=')) exprs = exprList();
		return CLStmt.SLocal(names, exprs);
	}

	function exprStmt():CLStmt
	{
		var e:CLExpr = suffixed();
		if (isSym('=') || isSym(','))
		{
			var targets:Array<CLExpr> = [e];
			while (acceptSym(','))
				targets.push(suffixed());
			expectSym('=');
			var exprs:Array<CLExpr> = exprList();
			return CLStmt.SAssign(targets, exprs);
		}
		switch (e)
		{
			case CLExpr.ECall(_, _), CLExpr.EMethod(_, _, _):
				return CLStmt.SCall(e);
			default:
				fail('syntax error');
		}
		return null;
	}

	function exprList():Array<CLExpr>
	{
		var out:Array<CLExpr> = [expr()];
		while (acceptSym(','))
			out.push(expr());
		return out;
	}

	function expr():CLExpr
		return sub(0);

	function binInfo(t:CLTok):Array<Int>
	{
		if (t.kind == 5)
		{
			if (t.s == 'or') return [1, 1];
			if (t.s == 'and') return [2, 2];
			return null;
		}
		if (t.kind != 4) return null;
		switch (t.s)
		{
			case '<', '>', '<=', '>=', '~=', '==':
				return [3, 3];
			case '..':
				return [5, 4];
			case '+', '-':
				return [6, 6];
			case '*', '/', '%':
				return [7, 7];
			case '^':
				return [10, 9];
			default:
				return null;
		}
	}

	function sub(limit:Int):CLExpr
	{
		var left:CLExpr;
		var t:CLTok = cur();
		if ((t.kind == 5 && t.s == 'not') || (t.kind == 4 && (t.s == '-' || t.s == '#')))
		{
			next();
			left = CLExpr.EUn(t.s, sub(8));
		}
		else
			left = simple();
		while (true)
		{
			var o:CLTok = cur();
			var info:Array<Int> = binInfo(o);
			if (info == null || info[0] <= limit) break;
			next();
			var right:CLExpr = sub(info[1]);
			left = CLExpr.EBin(o.s, left, right);
		}
		return left;
	}

	function simple():CLExpr
	{
		var t:CLTok = cur();
		if (t.kind == 2)
		{
			next();
			return CLExpr.ENum(t.n);
		}
		if (t.kind == 3)
		{
			next();
			return CLExpr.EStr(t.s);
		}
		if (t.kind == 5)
		{
			if (t.s == 'nil')
			{
				next();
				return CLExpr.ENil;
			}
			if (t.s == 'true')
			{
				next();
				return CLExpr.ETrue;
			}
			if (t.s == 'false')
			{
				next();
				return CLExpr.EFalse;
			}
			if (t.s == 'function')
			{
				next();
				var params:Array<String> = paramList();
				var body:Array<CLStmt> = block();
				expectKw('end');
				return CLExpr.EFunc(params, body);
			}
		}
		if (t.kind == 4 && t.s == '{') return tableExpr();
		return suffixed();
	}

	function suffixed():CLExpr
	{
		var t:CLTok = cur();
		var e:CLExpr = null;
		if (t.kind == 1)
		{
			next();
			e = CLExpr.EName(t.s);
		}
		else if (t.kind == 4 && t.s == '(')
		{
			next();
			var inner:CLExpr = expr();
			expectSym(')');
			e = CLExpr.EParen(inner);
		}
		else
			fail('unexpected symbol');
		while (true)
		{
			var c:CLTok = cur();
			if (c.kind == 4)
			{
				if (c.s == '.')
				{
					next();
					e = CLExpr.EIndex(e, CLExpr.EStr(name()));
					continue;
				}
				if (c.s == '[')
				{
					next();
					var k:CLExpr = expr();
					expectSym(']');
					e = CLExpr.EIndex(e, k);
					continue;
				}
				if (c.s == ':')
				{
					next();
					var m:String = name();
					e = CLExpr.EMethod(e, m, callArgs());
					continue;
				}
				if (c.s == '(' || c.s == '{')
				{
					e = CLExpr.ECall(e, callArgs());
					continue;
				}
			}
			else if (c.kind == 3)
			{
				e = CLExpr.ECall(e, callArgs());
				continue;
			}
			break;
		}
		return e;
	}

	function callArgs():Array<CLExpr>
	{
		var t:CLTok = cur();
		if (t.kind == 3)
		{
			next();
			return [CLExpr.EStr(t.s)];
		}
		if (t.kind == 4 && t.s == '{') return [tableExpr()];
		expectSym('(');
		var args:Array<CLExpr> = [];
		if (!isSym(')')) args = exprList();
		expectSym(')');
		return args;
	}

	function tableExpr():CLExpr
	{
		expectSym('{');
		var pos:Array<CLExpr> = [];
		var keys:Array<CLExpr> = [];
		var vals:Array<CLExpr> = [];
		while (!isSym('}'))
		{
			if (isSym('['))
			{
				next();
				var k:CLExpr = expr();
				expectSym(']');
				expectSym('=');
				keys.push(k);
				vals.push(expr());
			}
			else if (cur().kind == 1 && peek().kind == 4 && peek().s == '=')
			{
				var n:String = name();
				next();
				keys.push(CLExpr.EStr(n));
				vals.push(expr());
			}
			else
				pos.push(expr());
			if (!acceptSym(',') && !acceptSym(';')) break;
		}
		expectSym('}');
		return CLExpr.ETable(pos, keys, vals);
	}
}

class CLEngine
{
	public var root:CLScope = new CLScope();
	public var errors:Int = 0;
	public var lastError:String = '';

	var api:String->Array<Dynamic>->Dynamic;
	var steps:Int = 0;
	var maxSteps:Int = 5000000;
	var depth:Int = 0;
	var retVals:Array<Dynamic> = [];
	var lib:Map<String, Dynamic> = new Map();
	var stringLib:CLTable = new CLTable();

	public function new(apiFn:String->Array<Dynamic>->Dynamic)
	{
		api = apiFn;
		buildLib();
	}

	public function load(src:String):Void
	{
		var body:Array<CLStmt> = CLParser.parse(src);
		depth = 0;
		for (s in body)
		{
			steps = 0;
			maxSteps = 3000000;
			try
			{
				if (exec(s, root) != 0) break;
			}
			catch (e:Dynamic)
			{
				errors++;
				lastError = Std.string(e);
			}
		}
	}

	public function callTolerant(name:String, budget:Int):Void
	{
		var f:Dynamic = root.vars.get(name);
		if (!Std.isOfType(f, CLFunc)) return;
		var fn:CLFunc = cast f;
		var sc:CLScope = new CLScope(fn.scope);
		depth = 0;
		for (s in fn.body)
		{
			steps = 0;
			maxSteps = budget;
			try
			{
				if (exec(s, sc) != 0) break;
			}
			catch (e:Dynamic)
			{
				errors++;
				lastError = Std.string(e);
				depth = 0;
			}
		}
	}

	public function call(name:String, args:Array<Dynamic>, budget:Int):Bool
	{
		var f:Dynamic = root.vars.get(name);
		if (!Std.isOfType(f, CLFunc)) return false;
		steps = 0;
		maxSteps = budget;
		depth = 0;
		try
		{
			callValue(f, args);
		}
		catch (e:Dynamic)
		{
			errors++;
			lastError = Std.string(e);
			return false;
		}
		return true;
	}

	function execBlock(stmts:Array<CLStmt>, scope:CLScope):Int
	{
		for (s in stmts)
		{
			var r:Int = exec(s, scope);
			if (r != 0) return r;
		}
		return 0;
	}

	function exec(s:CLStmt, sc:CLScope):Int
	{
		if (++steps > maxSteps) throw 'step limit reached';
		switch (s)
		{
			case CLStmt.SLocal(names, exprs):
				var vals:Array<Dynamic> = evalList(exprs, sc);
				for (i in 0...names.length)
					sc.vars.set(names[i], i < vals.length ? vals[i] : null);
				return 0;
			case CLStmt.SAssign(targets, exprs):
				var avals:Array<Dynamic> = evalList(exprs, sc);
				for (i in 0...targets.length)
					assignTo(targets[i], i < avals.length ? avals[i] : null, sc);
				return 0;
			case CLStmt.SCall(e):
				evalMulti(e, sc);
				return 0;
			case CLStmt.SIf(conds, blocks, els):
				for (i in 0...conds.length)
					if (truthy(eval(conds[i], sc))) return execBlock(blocks[i], new CLScope(sc));
				if (els != null) return execBlock(els, new CLScope(sc));
				return 0;
			case CLStmt.SWhile(c, body):
				while (truthy(eval(c, sc)))
				{
					var wr:Int = execBlock(body, new CLScope(sc));
					if (wr == 1) break;
					if (wr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SRepeat(body, c):
				while (true)
				{
					var inner:CLScope = new CLScope(sc);
					var rr:Int = execBlock(body, inner);
					if (rr == 1) break;
					if (rr == 2) return 2;
					if (truthy(eval(c, inner))) break;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SNumFor(v, a, b, st, body):
				var start:Float = toNum(eval(a, sc));
				var stop:Float = toNum(eval(b, sc));
				var stepv:Float = st == null ? 1.0 : toNum(eval(st, sc));
				if (stepv == 0) throw "'for' step is zero";
				var i:Float = start;
				while (stepv > 0 ? i <= stop : i >= stop)
				{
					var fsc:CLScope = new CLScope(sc);
					fsc.vars.set(v, i);
					var fr:Int = execBlock(body, fsc);
					if (fr == 1) break;
					if (fr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
					i += stepv;
				}
				return 0;
			case CLStmt.SGenFor(names, exprs, body):
				var init:Array<Dynamic> = evalList(exprs, sc);
				var f:Dynamic = init.length > 0 ? init[0] : null;
				var state:Dynamic = init.length > 1 ? init[1] : null;
				var ctl:Dynamic = init.length > 2 ? init[2] : null;
				while (true)
				{
					var rs:Array<Dynamic> = callValue(f, [state, ctl]);
					var v1:Dynamic = rs.length > 0 ? rs[0] : null;
					if (v1 == null) break;
					ctl = v1;
					var gsc:CLScope = new CLScope(sc);
					for (i in 0...names.length)
						gsc.vars.set(names[i], i < rs.length ? rs[i] : null);
					var gr:Int = execBlock(body, gsc);
					if (gr == 1) break;
					if (gr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SReturn(exprs):
				retVals = evalList(exprs, sc);
				return 2;
			case CLStmt.SBreak:
				return 1;
			case CLStmt.SLocalFunc(name, params, body):
				sc.vars.set(name, new CLFunc(params, body, sc));
				return 0;
			case CLStmt.SFunc(target, params, body):
				assignTo(target, new CLFunc(params, body, sc), sc);
				return 0;
			case CLStmt.SDo(body):
				return execBlock(body, new CLScope(sc));
		}
		return 0;
	}

	function findScope(n:String, sc:CLScope):CLScope
	{
		var s:CLScope = sc;
		while (s != null)
		{
			if (s.vars.exists(n)) return s;
			s = s.parent;
		}
		return null;
	}

	function assignTo(t:CLExpr, v:Dynamic, sc:CLScope):Void
	{
		switch (t)
		{
			case CLExpr.EName(n):
				var s:CLScope = findScope(n, sc);
				if (s != null) s.vars.set(n, v);
				else root.vars.set(n, v);
			case CLExpr.EIndex(o, k):
				var obj:Dynamic = eval(o, sc);
				var key:Dynamic = eval(k, sc);
				if (!Std.isOfType(obj, CLTable)) throw 'attempt to index a ' + typeName(obj) + ' value';
				var tb:CLTable = cast obj;
				tb.set(key, v);
			default:
				throw 'cannot assign to expression';
		}
	}

	function eval(e:CLExpr, sc:CLScope):Dynamic
	{
		if (++steps > maxSteps) throw 'step limit reached';
		switch (e)
		{
			case CLExpr.ENil:
				return null;
			case CLExpr.ETrue:
				return true;
			case CLExpr.EFalse:
				return false;
			case CLExpr.ENum(v):
				return v;
			case CLExpr.EStr(s):
				return s;
			case CLExpr.EName(n):
				var fs:CLScope = findScope(n, sc);
				if (fs != null) return fs.vars.get(n);
				return lib.get(n);
			case CLExpr.EParen(x):
				return eval(x, sc);
			case CLExpr.EIndex(o, k):
				return index(eval(o, sc), eval(k, sc));
			case CLExpr.ECall(_, _), CLExpr.EMethod(_, _, _):
				var r:Array<Dynamic> = evalMulti(e, sc);
				return r.length > 0 ? r[0] : null;
			case CLExpr.EFunc(params, body):
				return new CLFunc(params, body, sc);
			case CLExpr.ETable(pos, keys, vals):
				var t:CLTable = new CLTable();
				for (i in 0...pos.length)
					t.set(i + 1, eval(pos[i], sc));
				for (i in 0...keys.length)
					t.set(eval(keys[i], sc), eval(vals[i], sc));
				return t;
			case CLExpr.EBin(op, a, b):
				return binop(op, a, b, sc);
			case CLExpr.EUn(op, a):
				var uv:Dynamic = eval(a, sc);
				if (op == 'not') return !truthy(uv);
				if (op == '-') return -toNum(uv);
				return lengthOf(uv);
		}
		return null;
	}

	function evalMulti(e:CLExpr, sc:CLScope):Array<Dynamic>
	{
		switch (e)
		{
			case CLExpr.ECall(f, args):
				var argv:Array<Dynamic> = evalList(args, sc);
				switch (f)
				{
					case CLExpr.EName(n):
						if (findScope(n, sc) == null && !lib.exists(n)) return toList(api(n, argv));
						return callValue(eval(f, sc), argv);
					default:
						return callValue(eval(f, sc), argv);
				}
			case CLExpr.EMethod(o, name, args):
				var obj:Dynamic = eval(o, sc);
				var margs:Array<Dynamic> = evalList(args, sc);
				margs.unshift(obj);
				if (Std.isOfType(obj, String)) return callValue(stringLib.get(name), margs);
				if (!Std.isOfType(obj, CLTable)) throw 'attempt to index a ' + typeName(obj) + ' value';
				var tb:CLTable = cast obj;
				return callValue(tb.get(name), margs);
			default:
				return [eval(e, sc)];
		}
		return [];
	}

	function evalList(exprs:Array<CLExpr>, sc:CLScope):Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		var n:Int = exprs.length;
		for (i in 0...n)
		{
			if (i == n - 1)
			{
				var m:Array<Dynamic> = evalMulti(exprs[i], sc);
				for (v in m)
					out.push(v);
			}
			else
				out.push(eval(exprs[i], sc));
		}
		return out;
	}

	function callValue(f:Dynamic, args:Array<Dynamic>):Array<Dynamic>
	{
		if (Std.isOfType(f, CLFunc))
		{
			var fn:CLFunc = cast f;
			var sc:CLScope = new CLScope(fn.scope);
			for (i in 0...fn.params.length)
				sc.vars.set(fn.params[i], i < args.length ? args[i] : null);
			if (depth > 150) throw 'stack overflow';
			depth++;
			var r:Int = 0;
			try
			{
				r = execBlock(fn.body, sc);
			}
			catch (e:Dynamic)
			{
				depth--;
				throw e;
			}
			depth--;
			if (r == 2)
			{
				var rv:Array<Dynamic> = retVals;
				retVals = [];
				return rv;
			}
			return [];
		}
		if (Reflect.isFunction(f))
		{
			var nf:Array<Dynamic>->Dynamic = f;
			return toList(nf(args));
		}
		throw 'attempt to call a ' + typeName(f) + ' value';
	}

	function toList(r:Dynamic):Array<Dynamic>
	{
		if (r == null) return [];
		if (Std.isOfType(r, Array))
		{
			var l:Array<Dynamic> = r;
			return l;
		}
		return [r];
	}

	function first(r:Array<Dynamic>):Dynamic
		return r.length > 0 ? r[0] : null;

	function index(o:Dynamic, k:Dynamic):Dynamic
	{
		if (Std.isOfType(o, CLTable))
		{
			var t:CLTable = cast o;
			return t.get(k);
		}
		if (Std.isOfType(o, String)) return stringLib.get(k);
		throw 'attempt to index a ' + typeName(o) + ' value';
	}

	function lengthOf(v:Dynamic):Dynamic
	{
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			return s.length;
		}
		if (Std.isOfType(v, CLTable))
		{
			var t:CLTable = cast v;
			return t.len;
		}
		throw 'attempt to get length of a ' + typeName(v) + ' value';
	}

	function binop(op:String, a:CLExpr, b:CLExpr, sc:CLScope):Dynamic
	{
		if (op == 'and')
		{
			var l1:Dynamic = eval(a, sc);
			return truthy(l1) ? eval(b, sc) : l1;
		}
		if (op == 'or')
		{
			var l2:Dynamic = eval(a, sc);
			return truthy(l2) ? l2 : eval(b, sc);
		}
		var x:Dynamic = eval(a, sc);
		var y:Dynamic = eval(b, sc);
		switch (op)
		{
			case '+':
				return toNum(x) + toNum(y);
			case '-':
				return toNum(x) - toNum(y);
			case '*':
				return toNum(x) * toNum(y);
			case '/':
				return toNum(x) / toNum(y);
			case '%':
				var d:Float = toNum(y);
				var n:Float = toNum(x);
				return n - ffloor(n / d) * d;
			case '^':
				return Math.pow(toNum(x), toNum(y));
			case '..':
				return concat(x, y);
			case '==':
				return eq(x, y);
			case '~=':
				return !eq(x, y);
			case '<':
				return lt(x, y);
			case '>':
				return lt(y, x);
			case '<=':
				return le(x, y);
			case '>=':
				return le(y, x);
		}
		throw 'bad operator ' + op;
	}

	function concat(x:Dynamic, y:Dynamic):String
	{
		if (x == null || y == null || !(Std.isOfType(x, String) || Std.isOfType(x, Float)) || !(Std.isOfType(y, String) || Std.isOfType(y, Float)))
			throw 'attempt to concatenate a ' + typeName(x == null || !(Std.isOfType(x, String) || Std.isOfType(x, Float)) ? x : y) + ' value';
		return tostr(x) + tostr(y);
	}

	function ffloor(f:Float):Float
	{
		if (f != f || Math.abs(f) > 1e9) return f;
		return Math.floor(f);
	}

	function fceil(f:Float):Float
	{
		if (f != f || Math.abs(f) > 1e9) return f;
		return Math.ceil(f);
	}

	function truthy(v:Dynamic):Bool
	{
		if (v == null) return false;
		if (Std.isOfType(v, Bool)) return v == true;
		return true;
	}

	function eq(a:Dynamic, b:Dynamic):Bool
	{
		if (a == null || b == null) return a == null && b == null;
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa == fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa == sb;
		}
		if (Std.isOfType(a, Bool) && Std.isOfType(b, Bool)) return (a == true) == (b == true);
		return a == b;
	}

	function lt(a:Dynamic, b:Dynamic):Bool
	{
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa < fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa < sb;
		}
		throw 'attempt to compare ' + typeName(a) + ' with ' + typeName(b);
	}

	function le(a:Dynamic, b:Dynamic):Bool
	{
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa <= fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa <= sb;
		}
		throw 'attempt to compare ' + typeName(a) + ' with ' + typeName(b);
	}

	function toNum(v:Dynamic):Float
	{
		if (Std.isOfType(v, Float))
		{
			var f:Float = v;
			return f;
		}
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			var p:Float = Std.parseFloat(s);
			if (!Math.isNaN(p)) return p;
		}
		throw 'attempt to perform arithmetic on a ' + typeName(v) + ' value';
	}

	function tostr(v:Dynamic):String
	{
		if (v == null) return 'nil';
		if (Std.isOfType(v, Bool)) return v == true ? 'true' : 'false';
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			return s;
		}
		if (Std.isOfType(v, Float)) return Std.string(v);
		if (Std.isOfType(v, CLTable)) return 'table';
		return 'function';
	}

	function typeName(v:Dynamic):String
	{
		if (v == null) return 'nil';
		if (Std.isOfType(v, Bool)) return 'boolean';
		if (Std.isOfType(v, Float)) return 'number';
		if (Std.isOfType(v, String)) return 'string';
		if (Std.isOfType(v, CLTable)) return 'table';
		return 'function';
	}

	function reg(t:CLTable, name:String, f:Array<Dynamic>->Dynamic):Void
	{
		t.set(name, f);
	}

	function fixed(f:Float, p:Int):String
	{
		var m:Float = Math.pow(10, p);
		var s:String = Std.string(Math.round(f * m) / m);
		if (p > 0)
		{
			var dot:Int = s.indexOf('.');
			if (dot < 0)
			{
				s += '.';
				dot = s.length - 1;
			}
			while (s.length - dot - 1 < p)
				s += '0';
		}
		return s;
	}

	function strFormat(a:Array<Dynamic>):Dynamic
	{
		var f:String = tostr(a[0]);
		var out:StringBuf = new StringBuf();
		var ai:Int = 1;
		var i:Int = 0;
		while (i < f.length)
		{
			var c:String = f.charAt(i);
			if (c != '%')
			{
				out.add(c);
				i++;
				continue;
			}
			i++;
			if (f.charAt(i) == '%')
			{
				out.add('%');
				i++;
				continue;
			}
			var spec:String = '';
			while (i < f.length && '0123456789.-+ #'.indexOf(f.charAt(i)) >= 0)
			{
				spec += f.charAt(i);
				i++;
			}
			var conv:String = f.charAt(i);
			i++;
			var v:Dynamic = a[ai];
			ai++;
			var prec:Int = -1;
			var dot:Int = spec.indexOf('.');
			if (dot >= 0)
			{
				var pv:Null<Int> = Std.parseInt(spec.substr(dot + 1));
				prec = pv == null ? 0 : pv;
			}
			if (conv == 'd' || conv == 'i') out.add(Std.string(Std.int(toNum(v))));
			else if (conv == 'f') out.add(fixed(toNum(v), prec < 0 ? 6 : prec));
			else out.add(tostr(v));
		}
		return out.toString();
	}

	function buildLib():Void
	{
		var m:CLTable = new CLTable();
		reg(m, 'floor', function(a:Array<Dynamic>):Dynamic return ffloor(toNum(a[0])));
		reg(m, 'ceil', function(a:Array<Dynamic>):Dynamic return fceil(toNum(a[0])));
		reg(m, 'sqrt', function(a:Array<Dynamic>):Dynamic return Math.sqrt(toNum(a[0])));
		reg(m, 'abs', function(a:Array<Dynamic>):Dynamic return Math.abs(toNum(a[0])));
		reg(m, 'sin', function(a:Array<Dynamic>):Dynamic return Math.sin(toNum(a[0])));
		reg(m, 'cos', function(a:Array<Dynamic>):Dynamic return Math.cos(toNum(a[0])));
		reg(m, 'tan', function(a:Array<Dynamic>):Dynamic return Math.tan(toNum(a[0])));
		reg(m, 'rad', function(a:Array<Dynamic>):Dynamic return toNum(a[0]) * Math.PI / 180);
		reg(m, 'deg', function(a:Array<Dynamic>):Dynamic return toNum(a[0]) * 180 / Math.PI);
		reg(m, 'atan2', function(a:Array<Dynamic>):Dynamic return Math.atan2(toNum(a[0]), toNum(a[1])));
		reg(m, 'atan', function(a:Array<Dynamic>):Dynamic return a.length > 1 ? Math.atan2(toNum(a[0]), toNum(a[1])) : Math.atan(toNum(a[0])));
		reg(m, 'pow', function(a:Array<Dynamic>):Dynamic return Math.pow(toNum(a[0]), toNum(a[1])));
		reg(m, 'log', function(a:Array<Dynamic>):Dynamic return Math.log(toNum(a[0])));
		reg(m, 'exp', function(a:Array<Dynamic>):Dynamic return Math.exp(toNum(a[0])));
		reg(m, 'max', function(a:Array<Dynamic>):Dynamic
		{
			var r:Float = toNum(a[0]);
			for (i in 1...a.length)
			{
				var v:Float = toNum(a[i]);
				if (v > r) r = v;
			}
			return r;
		});
		reg(m, 'min', function(a:Array<Dynamic>):Dynamic
		{
			var r:Float = toNum(a[0]);
			for (i in 1...a.length)
			{
				var v:Float = toNum(a[i]);
				if (v < r) r = v;
			}
			return r;
		});
		reg(m, 'fmod', function(a:Array<Dynamic>):Dynamic
		{
			var x:Float = toNum(a[0]);
			var y:Float = toNum(a[1]);
			var q:Float = x / y;
			return x - (q < 0 ? fceil(q) : ffloor(q)) * y;
		});
		reg(m, 'random', function(a:Array<Dynamic>):Dynamic
		{
			if (a.length == 0) return Math.random();
			var lo:Float = a.length > 1 ? toNum(a[0]) : 1;
			var hi:Float = a.length > 1 ? toNum(a[1]) : toNum(a[0]);
			return lo + ffloor(Math.random() * (hi - lo + 1));
		});
		m.set('pi', Math.PI);
		m.set('huge', Math.POSITIVE_INFINITY);
		lib.set('math', m);

		reg(stringLib, 'len', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).length);
		reg(stringLib, 'lower', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).toLowerCase());
		reg(stringLib, 'upper', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).toUpperCase());
		reg(stringLib, 'rep', function(a:Array<Dynamic>):Dynamic
		{
			var s:String = tostr(a[0]);
			var n:Int = Std.int(toNum(a[1]));
			var sb:StringBuf = new StringBuf();
			for (i in 0...n)
				sb.add(s);
			return sb.toString();
		});
		reg(stringLib, 'sub', function(a:Array<Dynamic>):Dynamic
		{
			var s:String = tostr(a[0]);
			var l:Int = s.length;
			var i:Int = a.length > 1 ? Std.int(toNum(a[1])) : 1;
			var j:Int = a.length > 2 ? Std.int(toNum(a[2])) : -1;
			if (i < 0) i = l + i + 1;
			if (i < 1) i = 1;
			if (j < 0) j = l + j + 1;
			if (j > l) j = l;
			if (i > j) return '';
			return s.substring(i - 1, j);
		});
		reg(stringLib, 'format', strFormat);
		lib.set('string', stringLib);

		var tb:CLTable = new CLTable();
		reg(tb, 'insert', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			if (a.length >= 3)
			{
				var pos:Int = Std.int(toNum(a[1]));
				var i:Int = t.len;
				while (i >= pos)
				{
					t.set(i + 1, t.get(i));
					i--;
				}
				t.set(pos, a[2]);
			}
			else
				t.set(t.len + 1, a[1]);
			return null;
		});
		reg(tb, 'remove', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var n:Int = t.len;
			if (n == 0) return null;
			var pos:Int = a.length > 1 ? Std.int(toNum(a[1])) : n;
			var v:Dynamic = t.get(pos);
			var i:Int = pos;
			while (i < n)
			{
				t.set(i, t.get(i + 1));
				i++;
			}
			t.set(n, null);
			return v;
		});
		reg(tb, 'sort', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var cmp:Dynamic = a.length > 1 ? a[1] : null;
			var arr:Array<Dynamic> = [for (i in 1...t.len + 1) t.get(i)];
			arr.sort(function(x:Dynamic, y:Dynamic):Int
			{
				if (cmp != null)
				{
					if (truthy(first(callValue(cmp, [x, y])))) return -1;
					if (truthy(first(callValue(cmp, [y, x])))) return 1;
					return 0;
				}
				if (lt(x, y)) return -1;
				if (lt(y, x)) return 1;
				return 0;
			});
			for (i in 0...arr.length)
				t.set(i + 1, arr[i]);
			return null;
		});
		reg(tb, 'concat', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var sep:String = a.length > 1 ? tostr(a[1]) : '';
			return [for (i in 1...t.len + 1) tostr(t.get(i))].join(sep);
		});
		lib.set('table', tb);

		var ipairIter:Array<Dynamic>->Dynamic = function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var i:Float = toNum(a[1]) + 1;
			var v:Dynamic = t.get(i);
			if (v == null) return [null];
			return [i, v];
		};
		reg2('ipairs', function(a:Array<Dynamic>):Dynamic
		{
			if (!Std.isOfType(a[0], CLTable)) throw "bad argument #1 to 'ipairs' (table expected)";
			return [ipairIter, a[0], 0];
		});
		reg2('pairs', function(a:Array<Dynamic>):Dynamic
		{
			if (!Std.isOfType(a[0], CLTable)) throw "bad argument #1 to 'pairs' (table expected)";
			var t:CLTable = cast a[0];
			var ks:Array<Dynamic> = t.keyList();
			var idx:Int = 0;
			var it:Array<Dynamic>->Dynamic = function(b:Array<Dynamic>):Dynamic
			{
				while (idx < ks.length)
				{
					var k:Dynamic = ks[idx];
					idx++;
					var v:Dynamic = t.get(k);
					if (v != null) return [k, v];
				}
				return [null];
			};
			return [it, t, null];
		});
		reg2('type', function(a:Array<Dynamic>):Dynamic return typeName(a[0]));
		reg2('tostring', function(a:Array<Dynamic>):Dynamic return tostr(a[0]));
		reg2('tonumber', function(a:Array<Dynamic>):Dynamic
		{
			if (Std.isOfType(a[0], Float)) return a[0];
			if (Std.isOfType(a[0], String))
			{
				var p:Float = Std.parseFloat(a[0]);
				if (!Math.isNaN(p)) return p;
			}
			return null;
		});
		reg2('print', function(a:Array<Dynamic>):Dynamic return null);
		reg2('setmetatable', function(a:Array<Dynamic>):Dynamic return a[0]);
		reg2('unpack', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var out:Array<Dynamic> = [for (i in 1...t.len + 1) t.get(i)];
			return out;
		});
	}

	function reg2(name:String, f:Array<Dynamic>->Dynamic):Void
	{
		lib.set(name, f);
	}
}
