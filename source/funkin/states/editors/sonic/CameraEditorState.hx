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
#if FLX_TOUCH
import flixel.input.touch.FlxTouch;
#end
#if sys
import sys.FileSystem;
import sys.io.File;
#end
import backend.Sonic3Storage;
import states.editors.SonicEditorMenu;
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
	var split:Bool;
	var focus2:String;
	var x2:Float;
	var y2:Float;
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
	var split:Bool;
	var x2:Float;
	var y2:Float;
}

typedef TBtn =
{
	var l:String;
	var x:Int;
	var w:Int;
	var cb:Void->Void;
}

class CameraEditorState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	static inline var PX:Int = 20;
	static inline var PY:Int = 34;
	static inline var PW:Int = 640;
	static inline var PH:Int = 360;
	static inline var HALF_W:Int = 319;
	static inline var SPLIT_COL:Int = 0xFFB060FF;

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

	static inline var BTN_H:Int = 30;
	static inline var MENU_W:Int = 80;
	static inline var DROP_W:Int = 270;

	static inline var KL_ROWS:Int = 13;
	static inline var KL_ROW_H:Int = 24;
	static inline var KL_Y0:Int = 28;

	static inline var AUTOSAVE_EVERY:Float = 45;

	static final EASES:Array<String> = [
		'linear', 'quadIn', 'quadOut', 'quadInOut', 'cubeIn', 'cubeOut', 'cubeInOut', 'quartIn', 'quartOut', 'sineIn', 'sineOut', 'sineInOut', 'circIn',
		'circOut', 'expoIn', 'expoOut', 'backIn', 'backOut', 'elasticOut', 'bounceOut', 'smoothStep', 'CUT'
	];
	static final FOCUS:Array<String> = ['free', 'bf', 'dad', 'gf'];
	static final LANES:Array<String> = ['Cam X', 'Cam Y', 'Zoom', 'Angle'];
	static final NOTE_COL:Array<Int> = [0xFF00C8FF, 0xFFFF4060, 0xFFFFD800];
	static final NOTE_DIM:Array<Int> = [0xFF006A88, 0xFF8A2036, 0xFF8A7500];
	static final SING_DIRS:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];
	static final CHAR_KEYS:Array<String> = ['BF', 'DAD', 'GF'];
	static final SPEEDS:Array<Float> = [0.5, 1.0, 1.5];

	static inline var NO_CHART_TEXT:String = 'No chart loaded.\nUse "Open Chart..." to load a Psych .json chart.';

	static function eQuartIn(t:Float):Float
		return t * t * t * t;

	static function eQuartOut(t:Float):Float
	{
		var u:Float = 1 - t;
		return 1 - u * u * u * u;
	}

	static function eCircIn(t:Float):Float
		return 1 - Math.sqrt(Math.max(0, 1 - t * t));

	static function eCircOut(t:Float):Float
	{
		var u:Float = t - 1;
		return Math.sqrt(Math.max(0, 1 - u * u));
	}

	static function eExpoIn(t:Float):Float
		return t <= 0 ? 0 : Math.pow(2, 10 * (t - 1));

	static function eBackIn(t:Float):Float
		return t * t * (2.70158 * t - 1.70158);

	static function eSmooth(t:Float):Float
		return t * t * (3 - 2 * t);

	var touchMode:Bool = #if mobile true #else false #end;
	var nativeDialogs:Bool = #if (desktop || html5) true #else false #end;
	var menuH:Int = 24;
	var rowH:Int = 22;

	var bfPos:Array<Float> = [880, 400];
	var dadPos:Array<Float> = [360, 400];
	var gfPos:Array<Float> = [620, 330];
	var defView:CamValue = {x: 640, y: 360, zoom: 1, angle: 0, split: false, x2: 640, y2: 360};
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
	var clip:CamKey = null;
	var unsaved:Bool = false;
	var askEnabled:Bool = false;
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
	var lastChartDir:String = '';

	var inst:FlxSound;
	var voices:FlxSound;
	var playing:Bool = false;
	var curTime:Float = 0;
	var speed:Float = 1;

	var viewCam:FlxCamera;
	var viewL:FlxCamera;
	var viewR:FlxCamera;
	var overlayCam:FlxCamera;
	var hud:FlxText;
	var safeFrame:FlxSprite;
	var thirds:FlxSprite;
	var splitDiv:FlxSprite;
	var splitLblA:FlxText;
	var splitLblB:FlxText;
	var splitShown:Bool = false;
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
	var showThirds:Bool = false;
	var followHead:Bool = true;

	var fileDialog:FileDialogHandler;
	var browser:CamFileBrowser;
	var uiBox:PsychUIBox;
	var transportGroup:FlxGroup;
	var speedBtns:Array<CamBtn> = [];
	var stTime:PsychUINumericStepper;
	var stX:PsychUINumericStepper;
	var stY:PsychUINumericStepper;
	var stZoom:PsychUINumericStepper;
	var stAngle:PsychUINumericStepper;
	var ddEase:PsychUIDropDownMenu;
	var ddFocus:PsychUIDropDownMenu;
	var stSX1:PsychUINumericStepper;
	var stSY1:PsychUINumericStepper;
	var stSX2:PsychUINumericStepper;
	var stSY2:PsychUINumericStepper;
	var ddSF1:PsychUIDropDownMenu;
	var ddSF2:PsychUIDropDownMenu;
	var splitInfo:FlxText;
	var btnSplitTog:CamBtn;
	var easeSpr:FlxSprite;
	var chartInfo:FlxText;
	var loading:Bool = false;

	var keyRows:Array<FlxText> = [];
	var keyHL:FlxSprite;
	var keyOff:Int = 0;
	var klPress:Bool = false;
	var klDrag:Bool = false;
	var klY:Float = 0;
	var klStartOff:Int = 0;

	var menuNames:Array<String> = ['File', 'Edit', 'View', 'Playback', 'Tools', 'Split', 'Help'];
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
	var panPart:Int = 0;
	var lastClick:Float = 0;
	var pending:Bool = false;
	var pendingReason:String = '';
	var commitTimer:Float = 0;
	var editSnapped:Bool = false;

	var gesture:Bool = false;
	var pinchDist:Float = -1;
	var pinchTarget:Int = 0;
	var pinchMidX:Float = 0;
	var autoTimer:Float = 0;
	var uiErrorShown:Bool = false;

	override function create()
	{
		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Camera Editor', null);
		#end

		initPsychCamera();

		if (touchMode)
		{
			menuH = 34;
			rowH = 32;
		}
		tlW = FlxG.width - 40;

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF1A1A26);
		bg.scrollFactor.set();
		add(bg);

		var border:FlxSprite = new FlxSprite(PX - 4, PY - 4).makeGraphic(PW + 8, PH + 8, 0xFF000000);
		add(border);

		viewCam = new FlxCamera(PX, PY, PW, PH);
		viewCam.bgColor = 0xFF000000;
		FlxG.cameras.add(viewCam, false);

		viewL = new FlxCamera(PX, PY, HALF_W, PH);
		viewL.bgColor = 0xFF000000;
		viewL.visible = false;
		FlxG.cameras.add(viewL, false);

		viewR = new FlxCamera(PX + PW - HALF_W, PY, HALF_W, PH);
		viewR.bgColor = 0xFF000000;
		viewR.visible = false;
		FlxG.cameras.add(viewR, false);

		overlayCam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		overlayCam.bgColor = 0x00000000;
		FlxG.cameras.add(overlayCam, false);

		buildWorld();
		buildOverlayHud();
		buildTimeline();
		buildTransport();
		buildInspector();

		if (nativeDialogs)
		{
			fileDialog = new FileDialogHandler();
			add(fileDialog);
		}

		statusText = new FlxText(20, FlxG.height - 20, FlxG.width - 40, '', 12);
		statusText.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT);
		add(statusText);
		if (touchMode) setStatus('Tap File > Open Chart  |  pinch: zoom  |  drag the video: move the camera  |  use the toolbar under the timeline');
		else setStatus('Open a Psych chart: File > Open Chart  |  SPACE play  |  K add keyframe  |  S / E split camera  |  drag the video to move the camera');

		buildMenuBar();
		buildPopup();

		if (FlxG.save.data.camEditorChartDir != null) lastChartDir = FlxG.save.data.camEditorChartDir;

		browser = new CamFileBrowser(overlayCam, touchMode ? 46 : 30);
		add(browser);

		FlxG.mouse.visible = !touchMode;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();

		#if android
		if (!Sonic3Storage.hasPermission())
		{
			Sonic3Storage.requestPermission();
			setStatus('Storage permission is needed to open charts and save camera data');
		}
		#end

		refreshAll();
		super.create();
	}

	function ov<T:FlxBasic>(o:T):T
	{
		o.cameras = [overlayCam];
		add(o);
		return o;
	}

	function setCams(o:FlxBasic, cams:Array<FlxCamera>)
	{
		if (o == null) return;
		o.cameras = cams;
		if (Std.isOfType(o, FlxGroup))
		{
			var g:FlxGroup = cast o;
			for (m in g.members)
				setCams(m, cams);
		}
	}

	function syncWorldCams()
	{
		var cams:Array<FlxCamera> = [viewCam, viewL, viewR];
		setCams(worldGrid, cams);
		setCams(worldLayer, cams);
		for (o in stageObjs)
			setCams(o, cams);
	}

	function setSplitView(sp:Bool)
	{
		splitShown = sp;
		viewCam.visible = !sp;
		viewL.visible = sp;
		viewR.visible = sp;
		splitDiv.visible = sp;
		splitLblA.visible = sp;
		splitLblB.visible = sp;
	}

	function activeKey():CamKey
	{
		var r:CamKey = null;
		for (k in keys)
		{
			if (k.t <= curTime + 0.0001) r = k;
			else break;
		}
		return r;
	}

	function updateSplitLabels()
	{
		var k:CamKey = activeKey();
		var a:String = 'PART 1 - ' + (k == null ? 'BF' : k.focus.toUpperCase());
		var b:String = 'PART 2 - ' + (k == null ? 'DAD' : k.focus2.toUpperCase());
		if (splitLblA.text != a) splitLblA.text = a;
		if (splitLblB.text != b) splitLblB.text = b;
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
		syncWorldCams();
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
		defView = {x: 640, y: 360, zoom: 1, angle: 0, split: false, x2: 640, y2: 360};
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
		syncWorldCams();

		defView = {
			x: (bfPos[0] + dadPos[0]) / 2,
			y: (bfPos[1] + dadPos[1]) / 2,
			zoom: stageZoom,
			angle: 0,
			split: false,
			x2: (bfPos[0] + dadPos[0]) / 2,
			y2: (bfPos[1] + dadPos[1]) / 2
		};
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

	function nearestBeat(t:Float):Float
	{
		if (beats.length == 0) return t;
		var bi:Int = beatIdxAt(t);
		var best:Float = bi >= 0 ? beats[bi] : beats[0];
		if (bi + 1 < beats.length && Math.abs(beats[bi + 1] - t) < Math.abs(best - t)) best = beats[bi + 1];
		return best;
	}

	function snapT(t:Float):Float
		return snapBeats ? nearestBeat(t) : t;

	function newKey(t:Float, x:Float, y:Float, zoom:Float, angle:Float, ease:String, focus:String):CamKey
	{
		return {
			t: t,
			x: x,
			y: y,
			zoom: zoom,
			angle: angle,
			ease: ease,
			focus: focus,
			split: false,
			focus2: 'dad',
			x2: 0,
			y2: 0
		};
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
			keys.push(newKey(r2(m.t), 0, 0, 1, 0, 'quadOut', focus[m.who]));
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

		thirds = new FlxSprite(PX, PY).makeGraphic(PW, PH, 0x00000000, true);
		var tb = thirds.pixels;
		for (i in 1...3)
		{
			rc.setTo(Std.int(PW * i / 3), 0, 1, PH);
			tb.fillRect(rc, 0x44FFFFFF);
			rc.setTo(0, Std.int(PH * i / 3), PW, 1);
			tb.fillRect(rc, 0x44FFFFFF);
		}
		thirds.dirty = true;
		thirds.visible = false;
		ov(thirds);

		splitDiv = new FlxSprite(PX + HALF_W, PY).makeGraphic(PW - HALF_W * 2, PH, SPLIT_COL);
		splitDiv.visible = false;
		ov(splitDiv);

		splitLblA = new FlxText(PX + 6, PY + PH - 22, HALF_W - 12, '', 12);
		splitLblA.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		splitLblA.visible = false;
		ov(splitLblA);

		splitLblB = new FlxText(PX + PW - HALF_W + 6, PY + PH - 22, HALF_W - 12, '', 12);
		splitLblB.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		splitLblB.visible = false;
		ov(splitLblB);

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
		var sampled:Array<CamValue> = [for (i in 0...samples) evalAt(timeAt(i * 2))];
		for (lane in 0...LANES.length)
		{
			var vals:Array<Float> = [];
			var mn:Float = 1e9;
			var mx:Float = -1e9;
			for (sv in sampled)
			{
				var v:Float = pick(sv, lane);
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
			if (!keys[i].split) continue;
			var endT:Float = i + 1 < keys.length ? keys[i + 1].t : songLen;
			fill(tx(keys[i].t), KEY_Y + KEY_H - 6, (endT - keys[i].t) * tlPps, 4, SPLIT_COL);
		}

		for (i in 0...keys.length)
		{
			var k:CamKey = keys[i];
			var x:Float = tx(k.t);
			if (x < -10 || x > tlW + 10) continue;
			fill(x, CURVE_Y, 1, TL_H - CURVE_Y, i == sel ? 0x88FFFF00 : 0x33FFFFFF);
			var cy:Float = KEY_Y + KEY_H / 2;
			if (i == sel) fill(x - 8, cy - 8, 17, 17, 0xFFFFFF00);
			if (k.split)
			{
				fill(x - 6, cy - 6, 6, 13, focusColor(k.focus));
				fill(x + 1, cy - 6, 6, 13, focusColor(k.focus2));
				fill(x, cy - 6, 1, 13, 0xFF000000);
			}
			else
			{
				fill(x - 6, cy - 6, 13, 13, focusColor(k.focus));
				if (i > 0 && keys[i - 1].split) fill(x - 6, cy + 7, 13, 3, SPLIT_COL);
			}
		}

		tl.dirty = true;
		refreshKeyList(true);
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
		var b2:Array<Float> = focusBase(k.focus2);
		return {
			x: b[0] + k.x,
			y: b[1] + k.y,
			zoom: k.zoom,
			angle: k.angle,
			split: k.split,
			x2: b2[0] + k.x2,
			y2: b2[1] + k.y2
		};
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
			case 'quartIn': eQuartIn;
			case 'quartOut': eQuartOut;
			case 'sineIn': FlxEase.sineIn;
			case 'sineOut': FlxEase.sineOut;
			case 'sineInOut': FlxEase.sineInOut;
			case 'circIn': eCircIn;
			case 'circOut': eCircOut;
			case 'expoIn': eExpoIn;
			case 'expoOut': FlxEase.expoOut;
			case 'backIn': eBackIn;
			case 'backOut': FlxEase.backOut;
			case 'elasticOut': FlxEase.elasticOut;
			case 'bounceOut': FlxEase.bounceOut;
			case 'smoothStep': eSmooth;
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
			var f2:String = d.focus2 == null ? 'dad' : Std.string(d.focus2);
			if (EASES.indexOf(e) < 0) e = 'linear';
			if (FOCUS.indexOf(f) < 0) f = 'free';
			if (FOCUS.indexOf(f2) < 0) f2 = 'dad';
			out.push({
				t: nz(d.t, 0),
				x: nz(d.x, 0),
				y: nz(d.y, 0),
				zoom: Math.max(0.1, nz(d.zoom, 1)),
				angle: nz(d.angle, 0),
				ease: e,
				focus: f,
				split: d.split == true,
				focus2: f2,
				x2: nz(d.x2, 0),
				y2: nz(d.y2, 0)
			});
		}
		keys = out;
		sel = Std.int(Math.min(sel, keys.length - 1));
	}

	function evalAt(t:Float):CamValue
	{
		if (keys.length == 0) return {
			x: defView.x,
			y: defView.y,
			zoom: defView.zoom,
			angle: 0,
			split: false,
			x2: defView.x,
			y2: defView.y
		};
		if (t <= keys[0].t) return rk(keys[0]);
		var last:CamKey = keys[keys.length - 1];
		if (t >= last.t) return rk(last);

		var i:Int = 0;
		while (i < keys.length - 1 && keys[i + 1].t <= t)
			i++;
		var a:CamKey = keys[i];
		var b:CamKey = keys[i + 1];
		if (b.ease == 'CUT') return rk(a);

		var ra:CamValue = rk(a);
		var rb:CamValue = rk(b);
		if (ra.split != rb.split) return ra;

		var span:Float = Math.max(0.0001, b.t - a.t);
		var p:Float = easeOf(b.ease)((t - a.t) / span);
		return {
			x: ra.x + (rb.x - ra.x) * p,
			y: ra.y + (rb.y - ra.y) * p,
			zoom: ra.zoom + (rb.zoom - ra.zoom) * p,
			angle: ra.angle + (rb.angle - ra.angle) * p,
			split: ra.split,
			x2: ra.x2 + (rb.x2 - ra.x2) * p,
			y2: ra.y2 + (rb.y2 - ra.y2) * p
		};
	}

	function applyCamera()
	{
		if (viewCam == null || viewCam.scroll == null || viewL == null || viewR == null || hud == null || safeFrame == null) return;
		var v:CamValue = evalAt(curTime);
		if (v.split != splitShown) setSplitView(v.split);
		var z:Float = Math.max(0.05, 0.5 * v.zoom);
		if (v.split)
		{
			viewL.scroll.set(v.x - viewL.width / 2, v.y - PH / 2);
			viewR.scroll.set(v.x2 - viewR.width / 2, v.y2 - PH / 2);
			viewL.zoom = z;
			viewR.zoom = z;
			viewL.angle = v.angle;
			viewR.angle = v.angle;
			updateSplitLabels();
		}
		else
		{
			viewCam.scroll.set(v.x - PW / 2, v.y - PH / 2);
			viewCam.zoom = z;
			viewCam.angle = v.angle;
		}

		hud.text = fmt(curTime) + (playing ? '  PLAY' : '  PAUSE') + '   x:' + Std.int(v.x) + ' y:' + Std.int(v.y) + '  zoom:' + r2(v.zoom) + '  angle:'
			+ r2(v.angle) + (v.split ? '  SPLIT p2:' + Std.int(v.x2) + ',' + Std.int(v.y2) : '')
			+ (keys.length > 0 ? '   key ' + (sel >= 0 && sel < keys.length ? Std.string(sel + 1) : '-') + '/' + keys.length : '') + '\n' + hudAnims()
			+ (keys.length == 0 ? '\nNo keyframes yet - drag the video or press K' : '');
		safeFrame.visible = showSafe;
		thirds.visible = showThirds;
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

	function cloneKey(k:CamKey):CamKey
	{
		return {
			t: k.t,
			x: k.x,
			y: k.y,
			zoom: k.zoom,
			angle: k.angle,
			ease: k.ease,
			focus: k.focus,
			split: k.split,
			focus2: k.focus2,
			x2: k.x2,
			y2: k.y2
		};
	}

	function addKeyAt(t:Float, immediate:Bool = true, doSnap:Bool = true):Int
	{
		var existing:Int = findKeyNear(t);
		if (existing >= 0)
		{
			selectKey(existing);
			return existing;
		}
		if (doSnap) snap();
		var v:CamValue = evalAt(t);
		var k:CamKey = {
			t: r2(t),
			x: r2(v.x),
			y: r2(v.y),
			zoom: r2(v.zoom),
			angle: r2(v.angle),
			ease: 'linear',
			focus: 'free',
			split: v.split,
			focus2: v.split ? 'free' : 'dad',
			x2: v.split ? r2(v.x2) : 0,
			y2: v.split ? r2(v.y2) : 0
		};
		keys.push(k);
		sel = keys.length - 1;
		sortKeys();
		loadInspector();
		changed('Keyframe added at ' + fmt(k.t), immediate);
		return sel;
	}

	function splitCamera()
	{
		if (evalAt(curTime).split)
		{
			setStatus('Camera is already split here');
			return;
		}
		snap();
		var i:Int = addKeyAt(curTime, false, false);
		var k:CamKey = keys[i];
		k.split = true;
		k.focus = 'bf';
		k.x = 0;
		k.y = 0;
		k.focus2 = 'dad';
		k.x2 = 0;
		k.y2 = 0;
		loadInspector();
		changed('Split camera at ' + fmt(k.t), true);
	}

	function endSplitCamera()
	{
		var v:CamValue = evalAt(curTime);
		if (!v.split)
		{
			setStatus('Camera is not split here');
			return;
		}
		snap();
		var i:Int = addKeyAt(curTime, false, false);
		var k:CamKey = keys[i];
		k.split = false;
		k.focus = 'free';
		k.x = r2((v.x + v.x2) / 2);
		k.y = r2((v.y + v.y2) / 2);
		k.ease = 'CUT';
		loadInspector();
		changed('End split camera at ' + fmt(k.t), true);
	}

	function toggleSplitSel()
	{
		if (sel < 0 || sel >= keys.length)
		{
			setStatus('Select a keyframe first');
			return;
		}
		snap();
		var k:CamKey = keys[sel];
		k.split = !k.split;
		if (k.split)
		{
			k.focus2 = 'dad';
			k.x2 = 0;
			k.y2 = 0;
		}
		loadInspector();
		changed((k.split ? 'Split enabled at ' : 'Split ended at ') + fmt(k.t), true);
	}

	function swapParts()
	{
		if (sel < 0 || sel >= keys.length || !keys[sel].split)
		{
			setStatus('Select a split keyframe first');
			return;
		}
		snap();
		var k:CamKey = keys[sel];
		var f:String = k.focus;
		var x:Float = k.x;
		var y:Float = k.y;
		k.focus = k.focus2;
		k.x = k.x2;
		k.y = k.y2;
		k.focus2 = f;
		k.x2 = x;
		k.y2 = y;
		loadInspector();
		changed('Split parts swapped at ' + fmt(k.t), true);
	}

	function setParts(f1:String, f2:String)
	{
		if (sel < 0 || sel >= keys.length || !keys[sel].split)
		{
			setStatus('Select a split keyframe first');
			return;
		}
		snap();
		var k:CamKey = keys[sel];
		k.focus = f1;
		k.focus2 = f2;
		k.x = 0;
		k.y = 0;
		k.x2 = 0;
		k.y2 = 0;
		loadInspector();
		changed('Split parts set to ' + f1 + ' | ' + f2, true);
	}

	function duplicateSel()
	{
		if (sel < 0 || sel >= keys.length) return;
		snap();
		var src:CamKey = keys[sel];
		var k:CamKey = cloneKey(src);
		k.t = r2(findKeyNear(curTime) >= 0 ? src.t + 0.5 : curTime);
		keys.push(k);
		sel = keys.length - 1;
		sortKeys();
		loadInspector();
		changed('Keyframe duplicated', true);
	}

	function copySel()
	{
		if (sel < 0 || sel >= keys.length)
		{
			setStatus('Select a keyframe to copy');
			return;
		}
		clip = cloneKey(keys[sel]);
		setStatus('Keyframe copied (paste it at the playhead)');
	}

	function pasteKey()
	{
		if (clip == null)
		{
			setStatus('Nothing to paste');
			return;
		}
		snap();
		var existing:Int = findKeyNear(curTime);
		if (existing >= 0) keys.splice(existing, 1);
		var k:CamKey = cloneKey(clip);
		k.t = r2(curTime);
		keys.push(k);
		sortKeys();
		sel = keys.indexOf(k);
		loadInspector();
		changed('Keyframe pasted at ' + fmt(k.t), true);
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
			keys.push(newKey(r2(s.start), 0, 0, 1, 0, 'quadOut', f));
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

	function shiftKeys(dt:Float, fromSel:Bool)
	{
		if (keys.length == 0) return;
		var start:Int = fromSel ? sel : 0;
		if (start < 0 || start >= keys.length)
		{
			setStatus('Select a keyframe first');
			return;
		}
		snap();
		for (i in start...keys.length)
			keys[i].t = r2(Math.max(0, keys[i].t + dt));
		sortKeys();
		loadInspector();
		changed('Keyframes shifted by ' + dt + 's', true);
	}

	function snapAllKeys()
	{
		if (keys.length == 0 || beats.length == 0)
		{
			setStatus('Need keyframes and a loaded chart');
			return;
		}
		snap();
		var cur:CamKey = sel >= 0 && sel < keys.length ? keys[sel] : null;
		for (k in keys)
			k.t = r2(nearestBeat(k.t));
		sortKeys();

		var out:Array<CamKey> = [];
		for (k in keys)
		{
			if (out.length > 0 && Math.abs(out[out.length - 1].t - k.t) < 0.001) out.pop();
			out.push(k);
		}
		keys = out;
		sel = cur == null ? -1 : keys.indexOf(cur);
		loadInspector();
		changed('Keyframes snapped to beats', true);
	}

	function retargetSel(f:String)
	{
		if (sel < 0 || sel >= keys.length)
		{
			setStatus('Select a keyframe first');
			return;
		}
		snap();
		var k:CamKey = keys[sel];
		var v:CamValue = rk(k);
		var b:Array<Float> = focusBase(f);
		k.focus = f;
		k.x = r2(v.x - b[0]);
		k.y = r2(v.y - b[1]);
		loadInspector();
		changed('Keyframe focus set to ' + f, true);
	}

	function resetSelView()
	{
		if (sel < 0 || sel >= keys.length)
		{
			setStatus('Select a keyframe first');
			return;
		}
		snap();
		var k:CamKey = keys[sel];
		k.focus = 'free';
		k.x = r2(defView.x);
		k.y = r2(defView.y);
		k.zoom = r2(defView.zoom);
		k.angle = 0;
		if (k.split)
		{
			k.focus = 'bf';
			k.x = 0;
			k.y = 0;
			k.focus2 = 'dad';
			k.x2 = 0;
			k.y2 = 0;
		}
		loadInspector();
		changed('Keyframe reset to the stage view', true);
	}

	function fitTimeline()
	{
		tlPps = Math.max(6, Math.min(600, (tlW - 40) / Math.max(1, songLen)));
		tlOff = 0;
		tlDirty = true;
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
			var b:CamBtn = new CamBtn(x + 20 + i * 140, y + h - 44, labels[i], cbs[i], i == 2 ? 130 : 100, BTN_H);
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
		uiBox = new PsychUIBox(PX + PW + 30, PY - 4, FlxG.width - (PX + PW + 30) - 20, 368, ['Keyframe', 'Split', 'Keys', 'Chart']);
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

		tab.add(new FlxText(300, 50, 0, 'Ease curve'));
		easeSpr = new FlxSprite(300, 66).makeGraphic(250, 56, 0xFF101018, true);
		tab.add(easeSpr);
		drawEase('linear');

		tab.add(new FlxText(10, 122, 0, 'Ease (transition INTO this keyframe)'));
		tab.add(new FlxText(250, 122, 0, 'Focus'));

		var fy:Float = 170;
		tab.add(new CamBtn(10, fy, 'BF', function() retargetSel('bf'), 60, 26, 0xFF1F6A8A));
		tab.add(new CamBtn(76, fy, 'Dad', function() retargetSel('dad'), 60, 26, 0xFF8A2036));
		tab.add(new CamBtn(142, fy, 'GF', function() retargetSel('gf'), 60, 26, 0xFF8A7500));
		tab.add(new CamBtn(208, fy, 'Free', function() retargetSel('free'), 70, 26));
		var hint:FlxText = new FlxText(290, fy + 6, 260, 'Set focus, view stays the same', 11);
		hint.color = 0xFF8080A0;
		tab.add(hint);

		var btnY:Float = 206;
		tab.add(new CamBtn(10, btnY, 'Add @ playhead', function() addKeyAt(curTime), 130, 26));
		tab.add(new CamBtn(146, btnY, 'Duplicate', duplicateSel, 90, 26));
		tab.add(new CamBtn(242, btnY, 'Delete', deleteSel, 70, 26, 0xFF8A2036));
		tab.add(new CamBtn(318, btnY, 'Apply', function()
		{
			if (sel >= 0 && sel < keys.length) changed('Keyframe at ' + fmt(keys[sel].t) + ' edited', true);
		}, 70, 26));
		tab.add(new CamBtn(10, btnY + 32, 'Use current view', useCurrentView, 130, 26));
		tab.add(new CamBtn(146, btnY + 32, 'Copy', copySel, 60, 26));
		tab.add(new CamBtn(212, btnY + 32, 'Paste', pasteKey, 60, 26));
		tab.add(new CamBtn(278, btnY + 32, 'Gen. from sections', generateFromSections, 150, 26));
		tab.add(new CamBtn(10, btnY + 64, 'Gen. from notes', generateFromNotes, 130, 26));
		tab.add(new CamBtn(146, btnY + 64, 'Reset to stage view', resetSelView, 170, 26));

		ddEase = new PsychUIDropDownMenu(10, 138, EASES, function(i:Int, l:String) {}, 220);
		ddFocus = new PsychUIDropDownMenu(250, 138, FOCUS, function(i:Int, l:String) {}, 120);
		tab.add(ddEase);
		tab.add(ddFocus);

		var spt = uiBox.getTab('Split').menu;
		splitInfo = new FlxText(10, 8, 540, '', 12);
		spt.add(splitInfo);
		spt.add(new CamBtn(10, 44, 'Split @ playhead', splitCamera, 150, 26, 0xFF6A3AA0));
		spt.add(new CamBtn(166, 44, 'End split @ playhead', endSplitCamera, 180, 26, 0xFF6A3AA0));
		btnSplitTog = new CamBtn(352, 44, 'Toggle on key', toggleSplitSel, 130, 26, 0xFF6A3AA0);
		spt.add(btnSplitTog);

		var sh1:FlxText = new FlxText(10, 88, 0, 'PART 1 - first half (BF)');
		sh1.color = 0xFF00C8FF;
		spt.add(sh1);
		var sh2:FlxText = new FlxText(300, 88, 0, 'PART 2 - second half (Dad)');
		sh2.color = 0xFFFF4060;
		spt.add(sh2);

		spt.add(new FlxText(10, 106, 0, 'Focus'));
		spt.add(new FlxText(300, 106, 0, 'Focus'));

		spt.add(new FlxText(10, 166, 0, 'X'));
		stSX1 = new PsychUINumericStepper(10, 182, 10, 0, -9999, 9999, 1);
		spt.add(stSX1);
		spt.add(new FlxText(150, 166, 0, 'Y'));
		stSY1 = new PsychUINumericStepper(150, 182, 10, 0, -9999, 9999, 1);
		spt.add(stSY1);
		spt.add(new FlxText(300, 166, 0, 'X'));
		stSX2 = new PsychUINumericStepper(300, 182, 10, 0, -9999, 9999, 1);
		spt.add(stSX2);
		spt.add(new FlxText(440, 166, 0, 'Y'));
		stSY2 = new PsychUINumericStepper(440, 182, 10, 0, -9999, 9999, 1);
		spt.add(stSY2);

		spt.add(new CamBtn(10, 226, 'Swap parts', swapParts, 120, 26));
		spt.add(new CamBtn(136, 226, 'BF | Dad', function() setParts('bf', 'dad'), 84, 26));
		spt.add(new CamBtn(226, 226, 'Dad | BF', function() setParts('dad', 'bf'), 84, 26));
		spt.add(new CamBtn(316, 226, 'BF | GF', function() setParts('bf', 'gf'), 84, 26));
		spt.add(new CamBtn(406, 226, 'GF | Dad', function() setParts('gf', 'dad'), 84, 26));

		var sh3:FlxText = new FlxText(10, 268, 540, 'Part 1 = left half, part 2 = right half. Zoom and angle are shared.', 11);
		sh3.color = 0xFF8080A0;
		spt.add(sh3);
		var sh4:FlxText = new FlxText(10, 286, 540, 'Drag the left or right half of the video to move each part.', 11);
		sh4.color = 0xFF8080A0;
		spt.add(sh4);
		var sh5:FlxText = new FlxText(10, 304, 540, 'Keys: S = split camera, E = end split camera.', 11);
		sh5.color = 0xFF8080A0;
		spt.add(sh5);

		ddSF1 = new PsychUIDropDownMenu(10, 122, FOCUS, function(i:Int, l:String) {}, 130);
		ddSF2 = new PsychUIDropDownMenu(300, 122, FOCUS, function(i:Int, l:String) {}, 130);
		spt.add(ddSF1);
		spt.add(ddSF2);

		var kt = uiBox.getTab('Keys').menu;
		var kh:FlxText = new FlxText(10, 8, 540, ' #   Time     Focus Ease        Zoom   Angle  Split', 12);
		kh.setFormat(Paths.font('vcr.ttf'), 12, 0xFF8080A0, LEFT);
		kt.add(kh);
		keyHL = new FlxSprite(6, KL_Y0).makeGraphic(Std.int(uiBox.bg.width) - 12, KL_ROW_H - 2, 0x66FFFF00);
		keyHL.visible = false;
		kt.add(keyHL);
		for (i in 0...KL_ROWS)
		{
			var r:FlxText = new FlxText(10, KL_Y0 + i * KL_ROW_H + 3, 540, '', 14);
			r.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
			r.wordWrap = false;
			keyRows.push(r);
			kt.add(r);
		}
		var kf:FlxText = new FlxText(10, KL_Y0 + KL_ROWS * KL_ROW_H + 4, 540, 'Wheel / drag to scroll, tap a row to select', 11);
		kf.color = 0xFF8080A0;
		kt.add(kf);

		var ct = uiBox.getTab('Chart').menu;
		ct.add(new CamBtn(10, 10, 'Open Chart...', openChart, 160, BTN_H));
		ct.add(new CamBtn(180, 10, 'Open Camera Data...', openData, 200, BTN_H));
		ct.add(new CamBtn(10, 46, 'Save', saveFile, 80, BTN_H));
		ct.add(new CamBtn(98, 46, 'Export Lua', exportLua, 110, BTN_H));
		ct.add(new CamBtn(216, 46, 'Restore autosave', restoreAutosave, 164, BTN_H));

		chartInfo = new FlxText(10, 92, 540, NO_CHART_TEXT, 12);
		ct.add(chartInfo);

		if (!nativeDialogs)
		{
			var where:FlxText = new FlxText(10, 304, 540, 'Saves go to: ' + outDir(), 11);
			where.color = 0xFF8080A0;
			ct.add(where);
		}

		add(uiBox);
		fillSplitTab(null);
	}

	function drawEase(name:String)
	{
		if (easeSpr == null) return;
		var bm = easeSpr.pixels;
		rc.setTo(0, 0, 250, 56);
		bm.fillRect(rc, 0xFF101018);
		rc.setTo(0, 44, 250, 1);
		bm.fillRect(rc, 0xFF303048);
		rc.setTo(0, 12, 250, 1);
		bm.fillRect(rc, 0xFF303048);
		var fn:Float->Float = easeOf(name);
		for (i in 0...250)
		{
			var p:Float = name == 'CUT' ? (i < 249 ? 0 : 1) : fn(i / 249);
			var yy:Int = Std.int(Math.max(0, Math.min(54, 44 - p * 32)));
			rc.setTo(i, yy, 1, 2);
			bm.fillRect(rc, 0xFF00C8FF);
		}
		easeSpr.dirty = true;
	}

	function keyRowText(i:Int):String
	{
		var k:CamKey = keys[i];
		return StringTools.rpad(Std.string(i + 1), ' ', 4) + StringTools.rpad(fmt(k.t), ' ', 9) + StringTools.rpad(k.focus, ' ', 6)
			+ StringTools.rpad(k.ease, ' ', 12) + StringTools.rpad(Std.string(r2(k.zoom)), ' ', 7) + r2(k.angle)
			+ (k.split ? '  SPLIT ' + k.focus + '|' + k.focus2 : '');
	}

	function refreshKeyList(follow:Bool)
	{
		if (keyRows.length == 0) return;
		var maxOff:Int = Std.int(Math.max(0, keys.length - KL_ROWS));
		if (follow && sel >= 0)
		{
			if (sel < keyOff) keyOff = sel;
			else if (sel >= keyOff + KL_ROWS) keyOff = sel - KL_ROWS + 1;
		}
		keyOff = Std.int(Math.max(0, Math.min(maxOff, keyOff)));

		for (i in 0...KL_ROWS)
		{
			var idx:Int = keyOff + i;
			var s:String = idx < keys.length ? keyRowText(idx) : '';
			if (keyRows[i].text != s) keyRows[i].text = s;
		}

		var row:Int = sel - keyOff;
		keyHL.visible = sel >= 0 && row >= 0 && row < KL_ROWS;
		if (keyHL.visible) keyHL.y = uiBox.y + uiBox.tabHeight + KL_Y0 + row * KL_ROW_H - 1;
	}

	function updateKeyList()
	{
		if (uiBox == null || uiBox.isMinimized || uiBox.selectedName != 'Keys')
		{
			klPress = false;
			return;
		}

		var lx:Float = uiBox.x + 6;
		var ly:Float = uiBox.y + uiBox.tabHeight + KL_Y0;
		var lw:Float = uiBox.bg.width - 12;
		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		var inList:Bool = mx >= lx && mx < lx + lw && my >= ly && my < ly + KL_ROWS * KL_ROW_H;
		var maxOff:Int = Std.int(Math.max(0, keys.length - KL_ROWS));

		if (inList && FlxG.mouse.wheel != 0)
		{
			keyOff = Std.int(Math.max(0, Math.min(maxOff, keyOff - FlxG.mouse.wheel * 2)));
			refreshKeyList(false);
		}

		if (FlxG.mouse.justPressed && inList)
		{
			klPress = true;
			klDrag = false;
			klY = my;
			klStartOff = keyOff;
		}

		if (klPress && FlxG.mouse.pressed)
		{
			var dy:Float = my - klY;
			if (Math.abs(dy) > 10) klDrag = true;
			if (klDrag)
			{
				keyOff = Std.int(Math.max(0, Math.min(maxOff, klStartOff - Std.int(dy / KL_ROW_H))));
				refreshKeyList(false);
			}
		}

		if (klPress && FlxG.mouse.justReleased)
		{
			klPress = false;
			if (!klDrag)
			{
				var idx:Int = keyOff + Std.int((my - ly) / KL_ROW_H);
				if (idx >= 0 && idx < keys.length)
				{
					selectKey(idx);
					seek(keys[idx].t);
					if (tx(keys[idx].t) < 0 || tx(keys[idx].t) > tlW) tlOff = Math.max(0, keys[idx].t - tlW / tlPps / 2);
					tlDirty = true;
				}
			}
			klDrag = false;
		}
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
		if (k.split && v.split)
		{
			k.focus2 = 'free';
			k.x2 = r2(v.x2);
			k.y2 = r2(v.y2);
		}
		loadInspector();
		changed('Keyframe values replaced by current view', true);
	}

	function fillKeyTab(k:CamKey)
	{
		if (k == null) return;
		stTime.value = k.t;
		stX.value = k.x;
		stY.value = k.y;
		stZoom.value = k.zoom;
		stAngle.value = k.angle;
		ddEase.selectedLabel = k.ease;
		ddFocus.selectedLabel = k.focus;
		drawEase(k.ease);
	}

	function fillSplitTab(k:CamKey)
	{
		if (splitInfo == null || stSX1 == null || ddSF2 == null || btnSplitTog == null) return;
		if (k == null)
		{
			splitInfo.text = 'No keyframe selected.\nUse "Split @ playhead" to start a split camera.';
			btnSplitTog.toggled = false;
			return;
		}
		stSX1.value = k.x;
		stSY1.value = k.y;
		stSX2.value = k.x2;
		stSY2.value = k.y2;
		ddSF1.selectedLabel = k.focus;
		ddSF2.selectedLabel = k.focus2;
		btnSplitTog.toggled = k.split;
		splitInfo.text = 'Selected key ' + (sel + 1) + ' @ ' + fmt(k.t) + ':\n' + (k.split ? 'SPLIT ON (two cameras)' : 'split off (single camera)');
	}

	function loadInspector()
	{
		loading = true;
		var k:CamKey = sel >= 0 && sel < keys.length ? keys[sel] : null;
		fillKeyTab(k);
		fillSplitTab(k);
		loading = false;
		tlDirty = true;
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		if (loading || sel < 0 || sel >= keys.length) return;
		var fromSplit:Bool = sender == stSX1 || sender == stSY1 || sender == stSX2 || sender == stSY2 || sender == ddSF1 || sender == ddSF2;
		if (!fromSplit && sender != stTime && sender != stX && sender != stY && sender != stZoom && sender != stAngle && sender != ddEase && sender != ddFocus) return;

		if (!editSnapped)
		{
			snap();
			editSnapped = true;
		}

		var k:CamKey = keys[sel];
		if (fromSplit)
		{
			k.x = stSX1.value;
			k.y = stSY1.value;
			k.x2 = stSX2.value;
			k.y2 = stSY2.value;
			if (ddSF1.selectedLabel != null) k.focus = ddSF1.selectedLabel;
			if (ddSF2.selectedLabel != null) k.focus2 = ddSF2.selectedLabel;
		}
		else
		{
			k.t = stTime.value;
			k.x = stX.value;
			k.y = stY.value;
			k.zoom = Math.max(0.1, stZoom.value);
			k.angle = stAngle.value;
			if (ddEase.selectedLabel != null) k.ease = ddEase.selectedLabel;
			if (ddFocus.selectedLabel != null) k.focus = ddFocus.selectedLabel;
		}
		drawEase(k.ease);
		sortKeys();

		loading = true;
		if (fromSplit) fillKeyTab(k);
		else fillSplitTab(k);
		loading = false;

		changed('Keyframe at ' + fmt(k.t) + ' edited', false);
	}

	function buildTransport()
	{
		var y:Float = TLY + TL_H + 6;
		transportGroup = new FlxGroup();

		var specs:Array<TBtn> = [
			{l: 'Play/Pause', x: 0, w: 100, cb: togglePlay},
			{l: 'Stop', x: 106, w: 56, cb: stop},
			{l: '< Key', x: 320, w: 56, cb: function() jumpKey(-1)},
			{l: 'Key >', x: 380, w: 56, cb: function() jumpKey(1)},
			{l: '+Key', x: 452, w: 64, cb: function() addKeyAt(curTime)},
			{l: 'Del', x: 520, w: 48, cb: deleteSel},
			{l: 'Undo', x: 572, w: 56, cb: undo},
			{l: 'Redo', x: 632, w: 56, cb: redo},
			{l: 'Fit', x: 694, w: 44, cb: fitTimeline},
			{l: 'Zoom-', x: 742, w: 52, cb: function() zoomTimeline(0.8)},
			{l: 'Zoom+', x: 798, w: 52, cb: function() zoomTimeline(1.25)}
		];
		for (s in specs)
			transportGroup.add(new CamBtn(TLX + s.x, y, s.l, s.cb, s.w, BTN_H));

		transportGroup.add(new CamBtn(TLX + 856, y, 'Split', splitCamera, 54, BTN_H, 0xFF6A3AA0));
		transportGroup.add(new CamBtn(TLX + 914, y, 'End Split', endSplitCamera, 96, BTN_H, 0xFF6A3AA0));

		var sx:Array<Int> = [168, 220, 264];
		var sw:Array<Int> = [48, 40, 48];
		var sl:Array<String> = ['0.5x', '1x', '1.5x'];
		for (i in 0...3)
		{
			var v:Float = SPEEDS[i];
			var b:CamBtn = new CamBtn(TLX + sx[i], y, sl[i], function() setSpeed(v), sw[i], BTN_H);
			b.toggled = v == 1.0;
			speedBtns.push(b);
			transportGroup.add(b);
		}
		add(transportGroup);

		timeText = new FlxText(TLX + 1016, y + 6, 224, '', 13);
		timeText.setFormat(Paths.font('vcr.ttf'), 13, FlxColor.WHITE, LEFT);
		add(timeText);
	}

	function setSpeed(s:Float)
	{
		speed = s;
		if (inst != null) inst.pitch = s;
		if (voices != null) voices.pitch = s;
		for (i in 0...speedBtns.length)
			speedBtns[i].toggled = SPEEDS[i] == s;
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

	function jumpBeat(dir:Int)
	{
		if (beats.length == 0)
		{
			seek(curTime + dir * 0.5);
			tlDirty = true;
			return;
		}
		var bi:Int = beatIdxAt(curTime);
		if (dir > 0) bi++;
		else if (bi >= 0 && curTime - beats[bi] < 0.02) bi--;
		bi = Std.int(Math.max(0, Math.min(beats.length - 1, bi)));
		seek(beats[bi]);
		tlDirty = true;
	}

	function zoomTimeline(f:Float, anchorPx:Float = -1)
	{
		if (anchorPx < 0) anchorPx = tlW / 2;
		var anchor:Float = timeAt(anchorPx);
		tlPps = Math.max(6, Math.min(600, tlPps * f));
		tlOff = Math.max(0, anchor - anchorPx / tlPps);
		tlDirty = true;
	}

	function outDir():String
		return Sonic3Storage.getRoot() + 'camera_editor/';

	function ensureDir(path:String)
	{
		#if sys
		var clean:String = path;
		while (clean.length > 1 && StringTools.endsWith(clean, '/'))
			clean = clean.substr(0, clean.length - 1);
		if (clean == '' || FileSystem.exists(clean)) return;
		var parent:String = Path.directory(clean);
		if (parent != '' && parent != clean && !FileSystem.exists(parent)) ensureDir(parent);
		FileSystem.createDirectory(clean);
		#end
	}

	function pickFile(title:String, exts:Array<String>, startDir:String, cb:String->String->Void)
	{
		if (nativeDialogs)
		{
			if (!fileDialog.completed) return;
			var filter:FileFilter = new FileFilter(title, [for (e in exts) '*.' + e].join(';'));
			fileDialog.open(null, title, [filter], function()
			{
				if (fileDialog.data == null) return;
				cb(fileDialog.path, fileDialog.data);
			});
			return;
		}

		#if sys
		closeDrop();
		modal = true;
		setLocked(true);
		browser.show(title, startDir, exts, function(path:String)
		{
			try
			{
				cb(path, File.getContent(path));
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read file: ' + e);
			}
		}, function()
		{
			modal = false;
			setLocked(false);
		});
		#else
		setStatus('File browser is not available on this platform');
		#end
	}

	function writeOut(name:String, content:String, done:String->Void)
	{
		if (nativeDialogs)
		{
			if (!fileDialog.completed) return;
			fileDialog.save(name, content, function() done(name));
			return;
		}

		#if sys
		var dir:String = outDir();
		try
		{
			ensureDir(dir);
			File.saveContent(dir + name, content);
			done(dir + name);
		}
		catch (e:Dynamic)
		{
			setStatus('Could not write ' + dir + name + ' -> ' + e);
		}
		#else
		setStatus('Saving is not available on this platform');
		#end
	}

	function autoSave()
	{
		#if sys
		if (!unsaved || keys.length == 0) return;
		try
		{
			ensureDir(outDir());
			File.saveContent(outDir() + 'camera_autosave.json', serialize());
		}
		catch (e:Dynamic) {}
		#end
	}

	function restoreAutosave()
	{
		#if sys
		var p:String = outDir() + 'camera_autosave.json';
		if (!FileSystem.exists(p))
		{
			setStatus('No autosave found in ' + outDir());
			return;
		}
		try
		{
			deserialize(File.getContent(p));
			unsaved = true;
			setStatus('Autosave restored from ' + p);
		}
		catch (e:Dynamic)
		{
			setStatus('Could not restore autosave: ' + e);
		}
		#else
		setStatus('Autosave is not available on this platform');
		#end
	}

	function openChart()
	{
		pickFile('Open Psych Chart', ['json'], lastChartDir != '' ? lastChartDir : Sonic3Storage.getModsFolder(), function(path:String, data:String)
		{
			try
			{
				loadChart(data, path);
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

		if (path != null)
		{
			lastChartDir = Path.directory(path.split('\\').join('/')) + '/';
			FlxG.save.data.camEditorChartDir = lastChartDir;
			FlxG.save.flush();
		}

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
		#if sys
		try
		{
			ensureDir(outDir());
		}
		catch (e:Dynamic) {}
		#end

		pickFile('Open Camera Data', ['json'], outDir(), function(path:String, data:String)
		{
			try
			{
				deserialize(data);
				unsaved = false;
				pending = false;
				setStatus('Loaded ' + path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read camera data');
			}
		});
	}

	function serialize():String
		return Json.stringify({version: 2, song: chartName, bpm: bpm, keyframes: keys}, null, '\t');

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
				focus: k.focus == null ? 'free' : k.focus,
				split: k.split == true,
				focus2: k.focus2 == null ? 'dad' : k.focus2,
				x2: k.x2 == null ? 0 : k.x2,
				y2: k.y2 == null ? 0 : k.y2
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
		var name:String = (chartName != '' ? chartName : 'camera') + '-camera.json';
		writeOut(name, serialize(), function(p:String)
		{
			unsaved = false;
			pending = false;
			setStatus('Saved ' + p);
		});
	}

	function exportLua()
	{
		if (keys.length == 0)
		{
			setStatus('Nothing to export');
			return;
		}

		var l:Array<String> = [];
		l.push('-- Generated by Camera Editor: ' + chartName);
		l.push('local keys = {');
		for (k in keys)
			l.push("    {t = " + Std.int(k.t * 1000) + ", x = " + k.x + ", y = " + k.y + ", zoom = " + k.zoom + ", angle = " + k.angle + ", ease = '" + k.ease
				+ "', focus = '" + k.focus + "', split = " + k.split + ", focus2 = '" + k.focus2 + "', x2 = " + k.x2 + ", y2 = " + k.y2 + "},");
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
		l.push('    quartIn = function(t) return t ^ 4 end,');
		l.push('    quartOut = function(t) return 1 - (1 - t) ^ 4 end,');
		l.push('    sineIn = function(t) return 1 - math.cos(t * math.pi / 2) end,');
		l.push('    sineOut = function(t) return math.sin(t * math.pi / 2) end,');
		l.push('    sineInOut = function(t) return -(math.cos(math.pi * t) - 1) / 2 end,');
		l.push('    circIn = function(t) return 1 - math.sqrt(math.max(0, 1 - t * t)) end,');
		l.push('    circOut = function(t) local u = t - 1 return math.sqrt(math.max(0, 1 - u * u)) end,');
		l.push('    expoIn = function(t) if t <= 0 then return 0 end return 2 ^ (10 * (t - 1)) end,');
		l.push('    expoOut = function(t) if t >= 1 then return 1 end return 1 - 2 ^ (-10 * t) end,');
		l.push('    backIn = function(t) return t * t * (2.70158 * t - 1.70158) end,');
		l.push('    backOut = function(t) local u = t - 1 return 1 + 2.70158 * u ^ 3 + 1.70158 * u ^ 2 end,');
		l.push('    elasticOut = function(t) return 2 ^ (-10 * t) * math.sin((t - 0.1) * 2 * math.pi / 0.4) + 1 end,');
		l.push('    bounceOut = function(t)');
		l.push('        if t < 1 / 2.75 then return 7.5625 * t * t end');
		l.push('        if t < 2 / 2.75 then t = t - 1.5 / 2.75 return 7.5625 * t * t + 0.75 end');
		l.push('        if t < 2.5 / 2.75 then t = t - 2.25 / 2.75 return 7.5625 * t * t + 0.9375 end');
		l.push('        t = t - 2.625 / 2.75');
		l.push('        return 7.5625 * t * t + 0.984375');
		l.push('    end,');
		l.push('    smoothStep = function(t) return t * t * (3 - 2 * t) end');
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
		l.push('local function resolve2(k)');
		l.push("    if k.focus2 == 'bf' then return getMidpointX('boyfriend') + k.x2, getMidpointY('boyfriend') + k.y2 end");
		l.push("    if k.focus2 == 'dad' then return getMidpointX('dad') + k.x2, getMidpointY('dad') + k.y2 end");
		l.push("    if k.focus2 == 'gf' then return getMidpointX('gf') + k.x2, getMidpointY('gf') + k.y2 end");
		l.push('    return k.x2, k.y2');
		l.push('end');
		l.push('');
		l.push('local splitOn = false');
		l.push('');
		l.push('local function splitStart()');
		l.push('    if splitOn then return end');
		l.push('    splitOn = true');
		l.push('    runHaxeCode([[');
		l.push('        var w = Std.int(FlxG.width / 2);');
		l.push('        var a = new FlxCamera(0, 0, w, FlxG.height);');
		l.push('        var b = new FlxCamera(w, 0, FlxG.width - w, FlxG.height);');
		l.push('        a.bgColor = 0xFF000000;');
		l.push('        b.bgColor = 0xFF000000;');
		l.push('        FlxG.cameras.remove(game.camHUD, false);');
		l.push('        FlxG.cameras.remove(game.camOther, false);');
		l.push('        FlxG.cameras.add(a, false);');
		l.push('        FlxG.cameras.add(b, false);');
		l.push('        FlxG.cameras.add(game.camHUD, false);');
		l.push('        FlxG.cameras.add(game.camOther, false);');
		l.push('        FlxG.cameras.setDefaultDrawTarget(a, true);');
		l.push('        FlxG.cameras.setDefaultDrawTarget(b, true);');
		l.push('        game.camGame.visible = false;');
		l.push("        game.variables.set('camSplitA', a);");
		l.push("        game.variables.set('camSplitB', b);");
		l.push('    ]])');
		l.push('end');
		l.push('');
		l.push('local function splitEnd()');
		l.push('    if not splitOn then return end');
		l.push('    splitOn = false');
		l.push('    runHaxeCode([[');
		l.push("        var a = game.variables.get('camSplitA');");
		l.push("        var b = game.variables.get('camSplitB');");
		l.push('        FlxG.cameras.setDefaultDrawTarget(a, false);');
		l.push('        FlxG.cameras.setDefaultDrawTarget(b, false);');
		l.push('        FlxG.cameras.remove(a, true);');
		l.push('        FlxG.cameras.remove(b, true);');
		l.push("        game.variables.remove('camSplitA');");
		l.push("        game.variables.remove('camSplitB');");
		l.push('        game.camGame.visible = true;');
		l.push('    ]])');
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
		l.push('    local x2, y2 = resolve2(a)');
		l.push('    local z, r = a.zoom, a.angle');
		l.push("    if b ~= nil and b.ease ~= 'CUT' and b.split == a.split then");
		l.push('        local p = ease(b.ease, (pos - a.t) / (b.t - a.t))');
		l.push('        local bx, by = resolve(b)');
		l.push('        local bx2, by2 = resolve2(b)');
		l.push('        x = x + (bx - x) * p  y = y + (by - y) * p');
		l.push('        x2 = x2 + (bx2 - x2) * p  y2 = y2 + (by2 - y2) * p');
		l.push('        z = z + (b.zoom - z) * p  r = r + (b.angle - r) * p');
		l.push('    end');
		l.push("    setProperty('isCameraOnForcedPos', true)");
		l.push("    setProperty('camFollow.x', x)  setProperty('camFollow.y', y)");
		l.push("    setProperty('defaultCamZoom', z)  setProperty('camGame.angle', r)");
		l.push('    if a.split then');
		l.push('        splitStart()');
		l.push('        local hw = screenWidth / 2');
		l.push("        setProperty('camSplitA.scroll.x', x - hw / 2)  setProperty('camSplitA.scroll.y', y - screenHeight / 2)");
		l.push("        setProperty('camSplitB.scroll.x', x2 - hw / 2)  setProperty('camSplitB.scroll.y', y2 - screenHeight / 2)");
		l.push("        setProperty('camSplitA.zoom', z)  setProperty('camSplitB.zoom', z)");
		l.push("        setProperty('camSplitA.angle', r)  setProperty('camSplitB.angle', r)");
		l.push('    else');
		l.push('        splitEnd()');
		l.push('    end');
		l.push('end');

		var name:String = (chartName != '' ? chartName : 'camera') + '-camera.lua';
		writeOut(name, l.join('\n'), function(p:String) setStatus('Exported ' + p));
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
		var bar:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, menuH, 0xFF2B2B3E);
		ov(bar);

		menuHL = new FlxSprite().makeGraphic(MENU_W, menuH, 0xFF44446A);
		menuHL.visible = false;
		ov(menuHL);

		for (i in 0...menuNames.length)
		{
			menuX.push(6 + i * MENU_W);
			var t:FlxText = new FlxText(6 + i * MENU_W, Std.int((menuH - 18) / 2), MENU_W, menuNames[i], 14);
			t.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, CENTER);
			ov(t);
		}

		dropGroup = new FlxGroup();
		add(dropGroup);
		dropHL = new FlxSprite().makeGraphic(DROP_W, rowH, 0xFF44446A);
		dropHL.visible = false;
	}

	function tick(v:Bool):String
		return v ? '[x] ' : '[ ] ';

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
					{label: 'Restore autosave', cb: restoreAutosave},
					{label: 'Exit                Esc', cb: exitEditor}
				];
			case 1:
				[
					{label: 'Undo                Ctrl+Z', cb: undo},
					{label: 'Redo                Ctrl+Y', cb: redo},
					{label: 'Copy keyframe       Ctrl+C', cb: copySel},
					{label: 'Paste at playhead   Ctrl+V', cb: pasteKey},
					{label: 'Add Keyframe        K', cb: function() addKeyAt(curTime)},
					{label: 'Duplicate           Ctrl+D', cb: duplicateSel},
					{label: 'Delete              Del', cb: deleteSel},
					{label: 'Generate from sections', cb: generateFromSections},
					{label: 'Generate from notes', cb: generateFromNotes},
					{label: tick(snapBeats) + 'Snap to beats   M', cb: function() snapBeats = !snapBeats},
					{label: 'Clear all keyframes', cb: clearKeys},
					{
						label: tick(askEnabled) + 'Save prompts',
						cb: function() askEnabled = !askEnabled
					}
				];
			case 2:
				[
					{
						label: tick(showBeats) + 'Beat grid',
						cb: function()
						{
							showBeats = !showBeats;
							tlDirty = true;
						}
					},
					{
						label: tick(showSections) + 'Section lane',
						cb: function()
						{
							showSections = !showSections;
							tlDirty = true;
						}
					},
					{label: tick(showSafe) + 'Safe frame', cb: function() showSafe = !showSafe},
					{label: tick(showThirds) + 'Rule of thirds', cb: function() showThirds = !showThirds},
					{label: tick(followHead) + 'Follow playhead', cb: function() followHead = !followHead},
					{label: tick(charAnims) + 'Character animations', cb: function() charAnims = !charAnims},
					{label: tick(luaLive) + 'Run stage script (onUpdate)', cb: function() luaLive = !luaLive},
					{label: 'Timeline zoom in', cb: function() zoomTimeline(1.25)},
					{label: 'Timeline zoom out', cb: function() zoomTimeline(0.8)},
					{label: 'Fit timeline to song   F', cb: fitTimeline}
				];
			case 3:
				[
					{label: 'Play / Pause        Space', cb: togglePlay},
					{label: 'Stop', cb: stop},
					{label: 'Speed 0.5x', cb: function() setSpeed(0.5)},
					{label: 'Speed 1x', cb: function() setSpeed(1)},
					{label: 'Speed 1.5x', cb: function() setSpeed(1.5)},
					{label: 'Previous keyframe   [', cb: function() jumpKey(-1)},
					{label: 'Next keyframe       ]', cb: function() jumpKey(1)},
					{label: 'Previous beat       ,', cb: function() jumpBeat(-1)},
					{label: 'Next beat           .', cb: function() jumpBeat(1)}
				];
			case 4:
				[
					{label: 'Shift ALL keys +0.1s', cb: function() shiftKeys(0.1, false)},
					{label: 'Shift ALL keys -0.1s', cb: function() shiftKeys(-0.1, false)},
					{label: 'Shift from selected +0.1s', cb: function() shiftKeys(0.1, true)},
					{label: 'Shift from selected -0.1s', cb: function() shiftKeys(-0.1, true)},
					{label: 'Snap all keys to beats', cb: snapAllKeys},
					{label: 'Selected: focus BF (keep view)', cb: function() retargetSel('bf')},
					{label: 'Selected: focus Dad (keep view)', cb: function() retargetSel('dad')},
					{label: 'Selected: focus GF (keep view)', cb: function() retargetSel('gf')},
					{label: 'Selected: free (keep view)', cb: function() retargetSel('free')},
					{label: 'Selected: reset to stage view', cb: resetSelView}
				];
			case 5:
				[
					{label: 'Split camera        S', cb: splitCamera},
					{label: 'End split camera    E', cb: endSplitCamera},
					{label: 'Toggle split on selected', cb: toggleSplitSel},
					{label: 'Swap parts (selected)', cb: swapParts},
					{label: 'Parts: BF | Dad', cb: function() setParts('bf', 'dad')},
					{label: 'Parts: Dad | BF', cb: function() setParts('dad', 'bf')},
					{label: 'Parts: BF | GF', cb: function() setParts('bf', 'gf')},
					{label: 'Parts: GF | Dad', cb: function() setParts('gf', 'dad')}
				];
			default:
				[
					{label: 'Drag video: move camera (creates keyframe)', cb: function() {}},
					{label: 'Split view: drag left/right half = part 1/2', cb: function() {}},
					{label: 'Wheel / pinch on video: zoom', cb: function() {}},
					{label: 'Double-click keyframe lane: add', cb: function() {}},
					{label: 'Ctrl+wheel / pinch timeline: zoom', cb: function() {}},
					{label: 'Drag diamond: move keyframe in time', cb: function() {}},
					{label: 'Keys tab: list of all keyframes', cb: function() {}},
					{label: 'F fit | M snap | , . beats | [ ] keys', cb: function() {}},
					{label: 'S split camera | E end split camera', cb: function() {}},
					{label: 'Autosave every 45s (camera_editor)', cb: function() {}}
				];
		}
	}

	function openDrop(i:Int)
	{
		closeDrop();
		openMenu = i;
		dropItems = menuItems(i);

		var x:Float = menuX[i];
		var h:Int = dropItems.length * rowH + 6;
		var box:FlxSprite = new FlxSprite(x, menuH).makeGraphic(DROP_W, h, 0xFF2B2B3E);
		box.cameras = [overlayCam];
		dropGroup.add(box);

		dropHL.cameras = [overlayCam];
		dropGroup.add(dropHL);

		var size:Int = rowH > 24 ? 15 : 13;
		for (n in 0...dropItems.length)
		{
			var t:FlxText = new FlxText(x + 10, menuH + 3 + n * rowH + Std.int((rowH - 22) / 2), DROP_W - 12, dropItems[n].label, size);
			t.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT);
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
		var top:Float = menuH + 3;
		var idx:Int = Std.int((my - top) / rowH);
		return (my >= top && idx >= 0 && idx < dropItems.length) ? idx : -1;
	}

	function updateMenu():Bool
	{
		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		var overBar:Bool = my >= 0 && my < menuH;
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
			if (idx >= 0) dropHL.setPosition(menuX[openMenu], menuH + 2 + idx * rowH);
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

	function updateGestures()
	{
		gesture = false;
		#if FLX_TOUCH
		var a:FlxTouch = null;
		var b:FlxTouch = null;
		for (t in FlxG.touches.list)
		{
			if (!t.pressed) continue;
			if (a == null) a = t;
			else if (b == null) b = t;
		}
		if (a == null || b == null || modal)
		{
			pinchDist = -1;
			return;
		}

		gesture = true;
		panning = false;
		scrubbing = false;
		dragKey = -1;

		var ax:Float = a.screenX;
		var ay:Float = a.screenY;
		var bx:Float = b.screenX;
		var by:Float = b.screenY;
		var mx:Float = (ax + bx) / 2;
		var my:Float = (ay + by) / 2;
		var d:Float = Math.max(1, Math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by)));

		if (pinchDist < 0)
		{
			pinchTarget = mouseIn(PX, PY, PW, PH) ? 1 : (my >= TLY && my < TLY + TL_H ? 2 : 0);
			pinchDist = d;
			pinchMidX = mx;
			return;
		}

		var f:Float = d / pinchDist;
		if (pinchTarget == 1 && !playing && Math.abs(f - 1) > 0.002)
		{
			ensureKeyAtPlayhead();
			if (sel >= 0 && sel < keys.length)
			{
				var k:CamKey = keys[sel];
				k.zoom = Math.max(0.1, Math.min(6, k.zoom * f));
				loadInspector();
				changed('Keyframe at ' + fmt(k.t) + ' zoom changed', false);
			}
		}
		else if (pinchTarget == 2)
		{
			zoomTimeline(f, mx - TLX);
			tlOff = Math.max(0, tlOff - (mx - pinchMidX) / tlPps);
			tlDirty = true;
		}
		pinchDist = d;
		pinchMidX = mx;
		#end
	}

	function reportUiError(e:Dynamic)
	{
		if (uiErrorShown) return;
		uiErrorShown = true;
		trace('CameraEditorState: UI update error (ignored) -> ' + e);
		setStatus('UI error ignored: ' + e);
	}

	override function update(elapsed:Float)
	{
		if (popupClosing) finishClosePopup();

		var typing:Bool = PsychUIInputText.focusOn != null;
		ClientPrefs.toggleVolumeKeys(!typing);

		if (modal)
		{
			try
			{
				super.update(elapsed);
			}
			catch (e:Dynamic)
			{
				reportUiError(e);
			}
			return;
		}

		updateGestures();

		#if android
		if (FlxG.android.justReleased.BACK && !typing)
		{
			if (openMenu >= 0) closeDrop();
			else exitEditor();
		}
		#end

		var consumed:Bool = updateMenu();

		if (!typing)
		{
			handleKeys();
			if (!consumed && openMenu < 0 && !gesture)
			{
				handlePreviewMouse();
				handleTimelineMouse();
				updateKeyList();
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

		autoTimer += elapsed;
		if (autoTimer >= AUTOSAVE_EVERY)
		{
			autoTimer = 0;
			autoSave();
		}

		if (tlDirty) redrawTimeline();

		var hx:Float = tx(curTime);
		head.visible = hx >= 0 && hx < tlW;
		head.x = TLX + hx - 1;

		updateChars();
		applyCamera();
		runStageUpdate(elapsed);
		timeText.text = fmt(curTime) + ' / ' + fmt(songLen) + (unsaved ? '  * unsaved' : '');

		try
		{
			super.update(elapsed);
		}
		catch (e:Dynamic)
		{
			reportUiError(e);
		}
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
		if (ctrl && FlxG.keys.justPressed.C) copySel();
		if (ctrl && FlxG.keys.justPressed.V) pasteKey();
		if (ctrl) return;

		if (FlxG.keys.justPressed.SPACE) togglePlay();
		if (FlxG.keys.justPressed.K) addKeyAt(curTime);
		if (FlxG.keys.justPressed.S) splitCamera();
		if (FlxG.keys.justPressed.E) endSplitCamera();
		if (FlxG.keys.justPressed.DELETE) deleteSel();
		if (FlxG.keys.justPressed.LBRACKET) jumpKey(-1);
		if (FlxG.keys.justPressed.RBRACKET) jumpKey(1);
		if (FlxG.keys.justPressed.COMMA) jumpBeat(-1);
		if (FlxG.keys.justPressed.PERIOD) jumpBeat(1);
		if (FlxG.keys.justPressed.F) fitTimeline();
		if (FlxG.keys.justPressed.M)
		{
			snapBeats = !snapBeats;
			setStatus('Snap to beats: ' + (snapBeats ? 'on' : 'off'));
		}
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
				panPart = FlxG.mouse.x >= PX + PW / 2 ? 1 : 0;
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
					if (k.split && panPart == 1)
					{
						k.x2 = r2(k.x2 - dx / scale);
						k.y2 = r2(k.y2 - dy / scale);
					}
					else
					{
						k.x = r2(k.x - dx / scale);
						k.y = r2(k.y - dy / scale);
					}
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
				var best:Float = touchMode ? 18 : 9;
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
		autoSave();
		if (inst != null) inst.destroy();
		if (voices != null) voices.destroy();

		super.destroy();

		if (viewCam != null) FlxG.cameras.remove(viewCam);
		if (viewL != null) FlxG.cameras.remove(viewL);
		if (viewR != null) FlxG.cameras.remove(viewR);
		if (overlayCam != null) FlxG.cameras.remove(overlayCam);
		viewCam = null;
		viewL = null;
		viewR = null;
		overlayCam = null;
	}
}
