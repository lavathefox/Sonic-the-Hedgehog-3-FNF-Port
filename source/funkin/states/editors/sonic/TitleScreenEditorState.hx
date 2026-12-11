package states.editors.sonic;

import haxe.Json;
import openfl.display.BitmapData;
import states.Sonic3TitleStateV2;

typedef TitleTarget =
{
	var name:String;
	var spr:FlxSprite;
	var kx:String;
	var ky:String;
}

class TitleScreenEditorState extends SonicEditorBase
{
	static inline var VIEW_W:Int = 480;
	static inline var VIEW_H:Int = 336;
	static inline var LOGICAL_W:Int = 320;
	static inline var LOGICAL_H:Int = 224;
	static inline var BOUNCE_STEP:Float = 1 / 60;
	static inline var BOUNCE_MIN_SPEED:Float = 0.5;
	static inline var BOUNCE_MAX_STEPS:Int = 900;
	static inline var UNDO_LIMIT:Int = 100;
	static inline var REPEAT_DELAY:Float = 0.3;
	static inline var REPEAT_RATE:Float = 0.04;
	static inline var CENTER_SNAP:Float = 2;
	static inline var SCREEN_MARGIN:Float = 8;
	static inline var LIST_W:Int = 150;
	static inline var LIST_ROW:Int = 18;

	static var languages:Array<String> = ['ENGLISH', 'PORTUGUESE', 'ESPANOL'];
	static var zoomLevels:Array<Float> = [1, 1.5, 2, 3, 4];
	static var snapSizes:Array<Int> = [0, 2, 4, 8];
	static var timeOptions:Array<String> = ['Auto', 'Dawn', 'Day', 'Sunset', 'Night'];

	var cam:FlxCamera;
	var camX:Float = 0;
	var camY:Float = 0;
	var viewCX:Float = LOGICAL_W / 2;
	var viewCY:Float = LOGICAL_H / 2;
	var zoomIdx:Int = 1;

	var bg:FlxSprite;
	var sonic:FlxSprite;
	var logo:FlxSprite;
	var copyright:FlxSprite;
	var icon:FlxSprite;
	var player:FlxSprite;
	var options:FlxSprite;
	var segaIntro:FlxSprite;
	var blueFade:FlxSprite;
	var blackFade:FlxSprite;
	var grid:FlxSprite;
	var snapV:FlxSprite;
	var snapH:FlxSprite;

	var maskParts:Array<FlxSprite> = [];
	var outline:Array<FlxSprite> = [];
	var hoverOutline:Array<FlxSprite> = [];
	var guides:Array<FlxSprite> = [];
	var targetTexts:Array<FlxText> = [];
	var infoText:FlxText;
	var sideText:FlxText;
	var warnText:FlxText;

	var targets:Array<TitleTarget> = [];
	var cur:Int = 0;
	var hoverIdx:Int = -1;
	var listX:Float = 0;

	var menuSel:Int = 1;
	var langIdx:Int = 0;
	var bgKey:String = '';

	var showGrid:Bool = false;
	var showMask:Bool = true;
	var snapIdx:Int = 0;

	var dragging:Bool = false;
	var dragStartX:Float = 0;
	var dragStartY:Float = 0;
	var dragValX:Float = 0;
	var dragValY:Float = 0;

	var panning:Bool = false;
	var panLastX:Float = 0;
	var panLastY:Float = 0;

	var holdT:Array<Float> = [0, 0, 0, 0];
	var pendingCommit:Bool = false;
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];
	var committed:String = null;

	var introPhase:Int = 0;
	var introT:Float = 0;
	var segaDone:Bool = false;
	var winkDone:Bool = false;

	var bounceActive:Bool = false;
	var bounceRising:Bool = false;
	var bounceY:Float = 0;
	var bounceVel:Float = 0;
	var bounceDecel:Float = 0;
	var bounceTimer:Float = 0;
	var bounceSteps:Int = 0;

	var settleStage:Int = 0;
	var settleFrame:Int = 0;

	var introSound:flixel.sound.FlxSound;

	override function setup()
	{
		editorName = 'Title Screen Editor';
		fileName = 'sonic3Title.json';
		showSummary = false;
		fields = [
			fInt('sonicX', 'Sonic X', 0, -640, 640),
			fInt('sonicY', 'Sonic Y', -7, -640, 640),
			fInt('logoX', 'Logo X', 0, -640, 640),
			fInt('logoStartY', 'Logo Start Y', 260, -640, 640),
			fInt('logoApexY', 'Logo Apex Y', -27, -640, 640),
			fInt('logoRestY', 'Logo Rest Y', -3, -640, 640),
			fInt('logoUnfinalY', 'Logo Unfinal Y', -3, -640, 640),
			fInt('logoBeforeY', 'Logo Before Y', -3, -640, 640),
			fInt('logoFinalY', 'Logo Final Y', -3, -640, 640),
			fInt('logoSettleFrames', 'Logo Settle Frames', 8, 1, 240),
			fInt('logoRiseFrames', 'Logo Rise Frames', 23, 2, 240),
			fFloat('logoGravity', 'Logo Gravity', 0.21875, 0.001, 5, 0.01),
			fFloat('logoBounce', 'Logo Bounce', 0.45, 0, 0.95, 0.05),
			fInt('copyrightX', 'Copyright X', 0, -640, 640),
			fInt('copyrightY', 'Copyright Y', 7, -640, 640),
			fInt('iconX', 'Icon X', 80, -640, 640),
			fInt('playerX', '1 Player X', 108, -640, 640),
			fInt('playerY', '1 Player Y', 196, -640, 640),
			fInt('optionsX', 'Options X', 108, -640, 640),
			fInt('optionsY', 'Options Y', 206, -640, 640),
			fList('timeOfDay', 'Time Of Day', timeOptions, 'Auto'),
			fList('moonPhase', 'Moon Phase', moonOptions(), 'Auto')
		];
		extraButtons = [
			{label: 'Replay', cb: startBounce},
			{label: 'Intro', cb: toggleIntro},
			{label: 'Select', cb: toggleMenuSel},
			{label: 'Lang', cb: nextLanguage},
			{label: 'Wink', cb: playWink},
			{label: 'Grid', cb: toggleGrid},
			{label: 'Snap', cb: cycleSnap},
			{label: 'Mask', cb: toggleMask},
			{label: 'Zoom', cb: cycleZoom},
			{label: 'View', cb: resetView},
			{label: 'Undo', cb: undo},
			{label: 'Redo', cb: redo},
			{label: 'Center', cb: function() centerSelected(false)},
			{label: 'Defaults', cb: resetSelected},
			{label: 'Logo Y', cb: cycleLogoPoint}
		];
		loadGameLayout();
	}

	function moonOptions():Array<String>
	{
		return ['Auto'].concat(Sonic3TitleStateV2.MOON_PHASES);
	}

	function loadGameLayout()
	{
		var raw:String = null;
		try
		{
			if (Paths.fileExists(Sonic3TitleStateV2.LAYOUT_FILE, TEXT)) raw = Paths.getTextFromFile(Sonic3TitleStateV2.LAYOUT_FILE);
		}
		catch (e:Dynamic) {}
		if (raw == null || StringTools.trim(raw) == '') return;
		try
		{
			var root:Dynamic = Json.parse(raw);
			if (Reflect.hasField(root, 'logoRestY'))
				if (!Reflect.hasField(root, 'logoUnfinalY')) Reflect.setField(root, 'logoUnfinalY', Reflect.field(root, 'logoRestY'));
			if (Reflect.hasField(root, 'logoUnfinalY') && !Reflect.hasField(root, 'logoBeforeY'))
				Reflect.setField(root, 'logoBeforeY', Reflect.field(root, 'logoUnfinalY'));
			if (Reflect.hasField(root, 'logoRestY') && !Reflect.hasField(root, 'logoFinalY'))
				Reflect.setField(root, 'logoFinalY', Reflect.field(root, 'logoRestY'));
			for (f in fields)
				if (!Reflect.hasField(root, f.key)) Reflect.setField(root, f.key, f.def);
			entries = [root];
		}
		catch (e:Dynamic) {}
	}

	override function create()
	{
		super.create();
		committed = snapshot();
	}

	override function createPreview()
	{
		camX = previewX + Math.floor((previewW - VIEW_W) / 2);
		camY = previewY + 12;
		listX = previewX + 6;

		var border:FlxSprite = new FlxSprite(camX - 3, camY - 3).makeGraphic(VIEW_W + 6, VIEW_H + 6, 0xFF6A6A90);
		add(border);

		cam = new FlxCamera(Std.int(camX), Std.int(camY), VIEW_W, VIEW_H);
		cam.bgColor = 0xFF12121C;
		FlxG.cameras.add(cam, false);
		applyView();

		block(0, 0, LOGICAL_W, LOGICAL_H, 0xFF000000, 1);

		bg = new FlxSprite(0, 0);
		bg.antialiasing = false;
		put(bg);

		sonic = new FlxSprite(0, -7);
		sonic.frames = Paths.getSparrowAtlas('titlescreen3/sonicTitleScreen');
		sonic.animation.addByPrefix('finger', 'sonicFinger', 12, true);
		sonic.animation.addByPrefix('wink', 'sonicWink', 12, false);
		sonic.animation.play('finger');
		sonic.antialiasing = false;
		put(sonic);

		logo = new FlxSprite(0, -3).loadGraphic(Paths.image('titlescreen3/FNFPortTitle'));
		logo.antialiasing = false;
		put(logo);

		copyright = new FlxSprite(0, 7).loadGraphic(Paths.image('titlescreen3/copyright'));
		copyright.antialiasing = false;
		put(copyright);

		icon = new FlxSprite(80, 196).loadGraphic(Paths.image('titlescreen3/selectedIcon'));
		icon.antialiasing = false;
		put(icon);

		player = new FlxSprite(108, 196);
		put(player);
		options = new FlxSprite(108, 206);
		put(options);
		loadMenuSprites();

		segaIntro = new FlxSprite(0, 0);
		var sf = Paths.getSparrowAtlas('titlescreen3/segaIntro');
		if (sf != null)
		{
			segaIntro.frames = sf;
			segaIntro.animation.addByPrefix('intro', 'segaIntro', 10, false);
			segaIntro.animation.play('intro');
			segaIntro.animation.pause();
		}
		segaIntro.antialiasing = false;
		segaIntro.visible = false;
		put(segaIntro);

		blueFade = block(0, 0, LOGICAL_W, LOGICAL_H, 0xFF0026FF, 1);
		blueFade.visible = false;
		blackFade = block(0, 0, LOGICAL_W, LOGICAL_H, 0xFF000000, 1);
		blackFade.visible = false;

		var big:Float = 4000;
		maskParts = [
			block(-big, -big, LOGICAL_W + big * 2, big, 0xFF000000, 0.6),
			block(-big, LOGICAL_H, LOGICAL_W + big * 2, big, 0xFF000000, 0.6),
			block(-big, 0, big, LOGICAL_H, 0xFF000000, 0.6),
			block(LOGICAL_W, 0, big, LOGICAL_H, 0xFF000000, 0.6)
		];

		grid = buildGrid();
		grid.visible = false;
		put(grid);

		for (i in 0...6)
		{
			var g:FlxSprite = block(0, 0, LOGICAL_W, 1, [0xFFFF4060, 0xFF40FF80, 0xFF40D8FF, 0xFFFF80FF, 0xFFFFFF40, 0xFFFFA040][i], 0.7);
			g.visible = false;
			guides.push(g);
		}

		snapV = block(LOGICAL_W / 2, 0, 1, LOGICAL_H, 0xFF40D8FF, 0.9);
		snapV.visible = false;
		snapH = block(0, LOGICAL_H / 2, LOGICAL_W, 1, 0xFF40D8FF, 0.9);
		snapH.visible = false;

		hoverOutline = makeOutline(0xFFFFFFFF, 0.6);
		outline = makeOutline(0xFFFFD800, 1);

		targets = [
			{name: 'SONIC', spr: sonic, kx: 'sonicX', ky: 'sonicY'},
			{name: 'LOGO', spr: logo, kx: 'logoX', ky: 'logoFinalY'},
			{name: 'COPYRIGHT', spr: copyright, kx: 'copyrightX', ky: 'copyrightY'},
			{name: 'ICON', spr: icon, kx: 'iconX', ky: null},
			{name: '1 PLAYER', spr: player, kx: 'playerX', ky: 'playerY'},
			{name: 'OPTIONS', spr: options, kx: 'optionsX', ky: 'optionsY'}
		];

		for (i in 0...targets.length)
		{
			var tt:FlxText = new FlxText(listX, camY + i * LIST_ROW, LIST_W, '', 12);
			tt.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT);
			add(tt);
			targetTexts.push(tt);
		}

		var hint:FlxText = new FlxText(listX, camY + targets.length * LIST_ROW + 8, LIST_W, 'Click: select\nRight click: hide', 10);
		hint.setFormat(Paths.font('vcr.ttf'), 10, 0xFF8A8AB0, LEFT);
		add(hint);

		var sideX:Float = camX + VIEW_W + 10;
		sideText = new FlxText(sideX, camY, previewX + previewW - sideX - 6, '', 12);
		sideText.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT);
		add(sideText);

		warnText = new FlxText(sideX, camY + 190, previewX + previewW - sideX - 6, '', 12);
		warnText.setFormat(Paths.font('vcr.ttf'), 12, 0xFFFFA040, LEFT);
		add(warnText);

		infoText = new FlxText(previewX + 10, camY + VIEW_H + 8, previewW - 20, '', 12);
		infoText.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT);
		add(infoText);
	}

	function put(s:FlxSprite):FlxSprite
	{
		s.cameras = [cam];
		add(s);
		return s;
	}

	function block(x:Float, y:Float, w:Float, h:Float, color:Int, a:Float):FlxSprite
	{
		var s:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, color);
		s.setGraphicSize(Std.int(w), Std.int(h));
		s.updateHitbox();
		s.alpha = a;
		s.antialiasing = false;
		return put(s);
	}

	function makeOutline(color:Int, a:Float):Array<FlxSprite>
	{
		var out:Array<FlxSprite> = [];
		for (i in 0...4)
		{
			var o:FlxSprite = new FlxSprite(0, 0).makeGraphic(1, 1, color);
			o.alpha = a;
			o.visible = false;
			put(o);
			out.push(o);
		}
		return out;
	}

	function buildGrid():FlxSprite
	{
		var bmd:BitmapData = new BitmapData(LOGICAL_W, LOGICAL_H, true, 0x00000000);
		for (x in 0...LOGICAL_W)
			for (y in 0...LOGICAL_H)
			{
				var c:Int = 0;
				if (x == LOGICAL_W >> 1 || y == LOGICAL_H >> 1) c = 0xAA40D8FF;
				else if (x % 32 == 0 || y % 32 == 0) c = 0x66FFFFFF;
				else if (x % 8 == 0 || y % 8 == 0) c = 0x26FFFFFF;
				if (c != 0) bmd.setPixel32(x, y, c);
			}
		var g:FlxSprite = new FlxSprite(0, 0);
		g.loadGraphic(bmd);
		g.antialiasing = false;
		return g;
	}

	function applyView()
	{
		viewCX = Math.max(-160, Math.min(480, viewCX));
		viewCY = Math.max(-120, Math.min(344, viewCY));
		cam.zoom = zoomLevels[zoomIdx];
		cam.scroll.set(viewCX - VIEW_W / 2, viewCY - VIEW_H / 2);
	}

	function changeZoom(dir:Int)
	{
		var n:Int = Std.int(Math.max(0, Math.min(zoomLevels.length - 1, zoomIdx + dir)));
		if (n == zoomIdx) return;
		zoomIdx = n;
		applyView();
		setStatus('Zoom x' + zoomLevels[zoomIdx]);
		refreshPreview();
	}

	function cycleZoom()
	{
		zoomIdx = (zoomIdx + 1) % zoomLevels.length;
		applyView();
		setStatus('Zoom x' + zoomLevels[zoomIdx]);
		refreshPreview();
	}

	function resetView()
	{
		viewCX = LOGICAL_W / 2;
		viewCY = LOGICAL_H / 2;
		zoomIdx = 1;
		applyView();
		setStatus('View reset');
		refreshPreview();
	}

	function toggleGrid()
	{
		showGrid = !showGrid;
		grid.visible = showGrid;
		setStatus('Grid: ' + (showGrid ? 'ON' : 'OFF'));
		refreshPreview();
	}

	function toggleMask()
	{
		showMask = !showMask;
		for (m in maskParts)
			m.visible = showMask;
		setStatus('Screen mask: ' + (showMask ? 'ON' : 'OFF'));
		refreshPreview();
	}

	function cycleSnap()
	{
		snapIdx = (snapIdx + 1) % snapSizes.length;
		setStatus('Snap: ' + (snapSizes[snapIdx] > 0 ? snapSizes[snapIdx] + 'px' : 'OFF'));
		refreshPreview();
	}

	function toggleHidden(i:Int)
	{
		if (i < 0 || i >= targets.length) return;
		var s:FlxSprite = targets[i].spr;
		s.visible = !s.visible;
		setStatus(targets[i].name + (s.visible ? ' shown' : ' hidden'));
		refreshPreview();
	}

	function showAllLayers()
	{
		for (t in targets)
			t.spr.visible = true;
		setStatus('All layers shown');
		refreshPreview();
	}

	function setLayerAlpha(a:Float)
	{
		for (s in [bg, sonic, logo, copyright, icon, player, options])
			s.alpha = a;
	}

	function languageKey():String
	{
		return languages[langIdx];
	}

	function playerSheet():String
	{
		return switch (languageKey())
		{
			case 'PORTUGUESE': 'titlescreen3/languages/1PlayerPTBR';
			case 'ESPANOL': 'titlescreen3/languages/1PlayerES';
			default: 'titlescreen3/1Player';
		}
	}

	function optionsSheet():String
	{
		return switch (languageKey())
		{
			case 'PORTUGUESE': 'titlescreen3/languages/OptionsPTBR';
			case 'ESPANOL': 'titlescreen3/languages/OptionsES';
			default: 'titlescreen3/Options';
		}
	}

	function loadMenuSprite(s:FlxSprite, path:String, idlePrefix:String, selectPrefix:String)
	{
		var f = Paths.getSparrowAtlas(path);
		if (f == null) return;
		s.frames = f;
		s.animation.addByPrefix('idle', idlePrefix, 12, true);
		s.animation.addByPrefix('select', selectPrefix, 24, false);
		s.antialiasing = false;
	}

	function loadMenuSprites()
	{
		loadMenuSprite(player, playerSheet(), '1PlayerNot', '1PlayerSelect');
		loadMenuSprite(options, optionsSheet(), 'OptionsNot', 'OptionsSelect');
		refreshMenuAnims();
	}

	function refreshMenuAnims()
	{
		if (player.animation.getByName(menuSel == 1 ? 'select' : 'idle') != null)
			player.animation.play(menuSel == 1 ? 'select' : 'idle', true);
		if (options.animation.getByName(menuSel == 2 ? 'select' : 'idle') != null)
			options.animation.play(menuSel == 2 ? 'select' : 'idle', true);
	}

	function toggleMenuSel()
	{
		menuSel = menuSel == 1 ? 2 : 1;
		refreshMenuAnims();
		refreshPreview();
	}

	function nextLanguage()
	{
		langIdx = (langIdx + 1) % languages.length;
		loadMenuSprites();
		refreshPreview();
		setStatus('Language: ' + languageKey());
	}

	function playWink()
	{
		if (sonic.animation.getByName('wink') == null) return;
		sonic.animation.play('wink', true);
		sonic.animation.finishCallback = function(name:String)
		{
			sonic.animation.finishCallback = null;
			sonic.animation.play('finger', true);
		};
	}

	function currentPeriod():String
	{
		var t:String = str('timeOfDay');
		if (t == 'Dawn' || t == 'Day' || t == 'Sunset' || t == 'Night') return t;
		var now:Date = Date.now();
		return Sonic3TitleStateV2.timeOfDayFor(now.getHours() * 60 + now.getMinutes());
	}

	function currentMoon():String
	{
		var m:String = str('moonPhase');
		if (Sonic3TitleStateV2.MOON_PHASES.indexOf(m) >= 0) return m;
		return Sonic3TitleStateV2.moonFor(Date.now().getTime() / 1000);
	}

	function moonShort():String
	{
		var m:String = StringTools.replace(currentMoon(), 'titleBgNight', '');
		return m == '' ? 'Full' : m;
	}

	function refreshBackground()
	{
		var period:String = currentPeriod();
		var key:String = period == 'Night' ? 'Night:' + currentMoon() : period;
		if (key == bgKey) return;
		bgKey = key;

		var sheet:String = 'titleBg';
		var prefix:String = 'titleIdle';
		switch (period)
		{
			case 'Dawn':
				sheet = 'titleBgDawn';
			case 'Sunset':
				sheet = 'titleBgSunset';
			case 'Night':
				sheet = currentMoon();
				if (['titleBgNightNew', 'titleBgNightCrescent', 'titleBgNightQuarter'].indexOf(sheet) >= 0) prefix = 'titleBg';
			default:
		}

		var f = Paths.getSparrowAtlas('titlescreen3/' + sheet);
		if (f == null)
		{
			setStatus('Missing background: ' + sheet);
			return;
		}
		bg.frames = f;
		bg.animation.addByPrefix('idle', prefix, 12, true);
		bg.animation.play('idle');
	}

	function startBounce()
	{
		var start:Float = num('logoStartY');
		var apex:Float = num('logoApexY');
		var frames:Int = Std.int(Math.max(2, num('logoRiseFrames')));
		var rise:Float = (2 * (start - apex)) / (frames - 1);

		bounceY = start;
		bounceVel = -rise;
		bounceDecel = rise / frames;
		bounceTimer = 0;
		bounceSteps = 0;
		bounceRising = true;
		bounceActive = true;
		dragging = false;
		settleStage = 0;
		settleFrame = 0;
		targets[1].ky = 'logoFinalY';
		logo.y = Math.round(bounceY);
		setStatus('Replaying logo bounce');
	}

	function stepSettle()
	{
		var points:Array<String> = ['logoRestY', 'logoUnfinalY', 'logoBeforeY', 'logoFinalY'];
		var from:Float = num(points[settleStage - 1]);
		var to:Float = num(points[settleStage]);
		var total:Int = from == to ? 1 : Std.int(Math.max(1, num('logoSettleFrames')));

		settleFrame++;
		bounceY = from + (to - from) * Math.min(1, settleFrame / total);
		logo.y = Math.round(bounceY);
		if (settleFrame < total) return;

		settleFrame = 0;
		settleStage++;
		if (settleStage > 3)
		{
			bounceActive = false;
			refreshPreview();
		}
	}

	function stepBounce()
	{
		if (settleStage > 0)
		{
			stepSettle();
			return;
		}

		bounceSteps++;
		if (bounceSteps > BOUNCE_MAX_STEPS)
		{
			bounceActive = false;
			refreshPreview();
			return;
		}

		if (bounceRising)
		{
			bounceVel += bounceDecel;
			bounceY += bounceVel;
			if (bounceVel >= 0)
			{
				bounceY = num('logoApexY');
				bounceVel = 0;
				bounceRising = false;
			}
			logo.y = Math.round(bounceY);
			return;
		}

		bounceVel += num('logoGravity');
		bounceY += bounceVel;

		var rest:Float = num('logoRestY');
		if (bounceY >= rest)
		{
			bounceY = rest;
			bounceVel = -bounceVel * num('logoBounce');
			if (-bounceVel < BOUNCE_MIN_SPEED) settleStage = 1;
		}
		logo.y = Math.round(bounceY);
	}

	function bounceStats():String
	{
		var start:Float = num('logoStartY');
		var apex:Float = num('logoApexY');
		var rest:Float = num('logoRestY');
		var frames:Int = Std.int(Math.max(2, num('logoRiseFrames')));
		var gravity:Float = num('logoGravity');
		var damp:Float = num('logoBounce');
		var rise:Float = (2 * (start - apex)) / (frames - 1);
		var y:Float = start;
		var v:Float = -rise;
		var d:Float = rise / frames;
		var rising:Bool = true;
		var steps:Int = 0;
		var hits:Int = 0;
		var settled:Bool = false;

		while (steps < BOUNCE_MAX_STEPS)
		{
			steps++;
			if (rising)
			{
				v += d;
				y += v;
				if (v >= 0)
				{
					y = apex;
					v = 0;
					rising = false;
				}
				continue;
			}
			v += gravity;
			y += v;
			if (y >= rest)
			{
				y = rest;
				v = -v * damp;
				hits++;
				if (-v < BOUNCE_MIN_SPEED)
				{
					settled = true;
					break;
				}
			}
		}

		var settle:Int = Std.int(Math.max(1, num('logoSettleFrames')));
		var last:Float = rest;
		for (k in ['logoUnfinalY', 'logoBeforeY', 'logoFinalY'])
		{
			steps += num(k) == last ? 1 : settle;
			last = num(k);
		}

		var secs:Float = Math.round(steps / 60 * 100) / 100;
		return steps + 'f / ' + secs + 's\n' + hits + ' hits' + (settled ? '' : ' (no rest)');
	}

	function warnings():Array<String>
	{
		var out:Array<String> = [];
		if (num('logoApexY') >= num('logoRestY')) out.push('Logo apex must be above rest');
		if (num('logoStartY') <= num('logoApexY')) out.push('Logo start must be below apex');
		for (t in targets)
		{
			if (t.name == 'LOGO') continue;
			var s:FlxSprite = t.spr;
			if (s.x < -SCREEN_MARGIN || s.y < -SCREEN_MARGIN || s.x + s.width > LOGICAL_W + SCREEN_MARGIN || s.y + s.height > LOGICAL_H + SCREEN_MARGIN)
				out.push(t.name + ' is off screen');
		}
		if (player.x < options.x + options.width && player.x + player.width > options.x && player.y < options.y + options.height && player.y + player.height > options.y)
			out.push('Menu items overlap');
		return out;
	}

	function commit()
	{
		var now:String = snapshot();
		if (committed == null)
		{
			committed = now;
			return;
		}
		if (now == committed) return;
		undoStack.push(committed);
		if (undoStack.length > UNDO_LIMIT) undoStack.shift();
		redoStack = [];
		committed = now;
	}

	function snapshot():String
	{
		return Json.stringify(entries[curEntry]);
	}

	function applySnapshot(s:String)
	{
		var o:Dynamic = Json.parse(s);
		for (k in Reflect.fields(o))
			Reflect.setField(entries[curEntry], k, Reflect.field(o, k));
		committed = s;
		unsaved = true;
		loadEntryToUI();
	}

	function undo()
	{
		if (undoStack.length < 1)
		{
			setStatus('Nothing to undo');
			return;
		}
		redoStack.push(committed);
		applySnapshot(undoStack.pop());
		setStatus('Undo (' + undoStack.length + ' left)');
	}

	function redo()
	{
		if (redoStack.length < 1)
		{
			setStatus('Nothing to redo');
			return;
		}
		undoStack.push(committed);
		applySnapshot(redoStack.pop());
		setStatus('Redo (' + redoStack.length + ' left)');
	}

	override function onFieldChanged(key:String)
	{
		commit();
	}

	override function resetAll()
	{
		super.resetAll();
		commit();
	}

	override function applyList(list:Array<Dynamic>)
	{
		super.applyList(list);
		commit();
	}

	function keysFor(t:TitleTarget):Array<String>
	{
		var ks:Array<String> = [t.kx];
		if (t.ky != null) ks.push(t.ky);
		if (t.name == 'LOGO') ks = ks.concat(['logoRestY', 'logoUnfinalY', 'logoBeforeY', 'logoSettleFrames', 'logoStartY', 'logoApexY', 'logoRiseFrames', 'logoGravity', 'logoBounce']);
		return ks;
	}

	function resetSelected()
	{
		var t:TitleTarget = targets[cur];
		for (k in keysFor(t))
			for (f in fields)
				if (f.key == k) setVal(k, f.def);
		unsaved = true;
		loadEntryToUI();
		commit();
		setStatus(t.name + ' reset to defaults');
	}

	function centerSelected(vertical:Bool)
	{
		var t:TitleTarget = targets[cur];
		var s:FlxSprite = t.spr;
		if (!vertical) setVal(t.kx, Math.round((LOGICAL_W - s.width) / 2));
		else if (t.ky != null) setVal(t.ky, Math.round((LOGICAL_H - s.height) / 2));
		else return;
		unsaved = true;
		loadEntryToUI();
		commit();
		setStatus(t.name + (vertical ? ' centered vertically' : ' centered horizontally'));
	}

	function cycleField(key:String, opts:Array<String>, dir:Int)
	{
		var i:Int = opts.indexOf(str(key));
		if (i < 0) i = 0;
		i = (i + dir + opts.length) % opts.length;
		setVal(key, opts[i]);
		unsaved = true;
		loadEntryToUI();
		commit();
		setStatus(key + ': ' + opts[i]);
	}

	function cycleLogoPoint()
	{
		if (bounceActive || introBusy()) return;
		var points:Array<String> = ['logoFinalY', 'logoBeforeY', 'logoUnfinalY', 'logoRestY'];
		cur = 1;
		targets[cur].ky = points[(points.indexOf(targets[cur].ky) + 1) % points.length];
		refreshPreview();
		setStatus('Editing ' + targets[cur].ky);
	}

	function introBusy():Bool
	{
		return introPhase > 0 && introPhase < 6;
	}

	function toggleIntro()
	{
		if (introPhase > 0)
		{
			stopIntro();
			setStatus('Intro stopped');
			return;
		}
		startIntro();
	}

	function startIntro()
	{
		bounceActive = false;
		dragging = false;
		introPhase = 1;
		introT = 0;
		segaDone = false;
		winkDone = false;
		setLayerAlpha(0);
		sonic.animation.play('finger', true);
		segaIntro.visible = true;
		segaIntro.alpha = 1;
		if (segaIntro.animation.getByName('intro') != null)
		{
			segaIntro.animation.play('intro', true);
			segaIntro.animation.pause();
		}
		blueFade.visible = true;
		blueFade.alpha = 1;
		blackFade.visible = true;
		blackFade.alpha = 1;
		introSound = FlxG.sound.play(Paths.sound('segaOpening'));
		setStatus('Playing intro (press I to stop)');
	}

	function stopIntro()
	{
		introPhase = 0;
		bounceActive = false;
		segaIntro.animation.finishCallback = null;
		segaIntro.visible = false;
		blueFade.visible = false;
		blackFade.visible = false;
		setLayerAlpha(1);
		sonic.animation.play('finger', true);
		refreshMenuAnims();
		if (introSound != null && introSound.playing) introSound.stop();
		introSound = null;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		refreshPreview();
	}

	function beginSega()
	{
		introPhase = 2;
		segaDone = false;
		FlxG.sound.playMusic(Paths.music('TitleScreenSonic3'), 1, true);
		if (segaIntro.animation.getByName('intro') == null)
		{
			segaDone = true;
			return;
		}
		segaIntro.animation.finishCallback = function(name:String)
		{
			segaIntro.animation.finishCallback = null;
			segaDone = true;
		};
		segaIntro.animation.play('intro', true);
	}

	function updateIntro(elapsed:Float)
	{
		introT += Math.min(elapsed, 0.1);
		switch (introPhase)
		{
			case 1:
				blueFade.alpha = Math.max(0, 1 - introT / 0.6);
				blackFade.alpha = Math.max(0, 1 - introT / 0.5);
				if (introT >= 2.9) beginSega();
			case 2:
				if (segaDone)
				{
					introPhase = 3;
					introT = 0;
				}
			case 3:
				if (introT >= 0.197)
				{
					logo.y = num('logoStartY');
					for (s in [bg, sonic, logo, copyright])
						s.alpha = 1;
					segaIntro.visible = false;
					introPhase = 4;
					introT = 0;
				}
			case 4:
				if (introT >= 0.05)
				{
					introPhase = 5;
					introT = 0;
					startBounce();
				}
			case 5:
				if (!bounceActive)
				{
					for (s in [player, options, icon])
						s.alpha = 1;
					refreshMenuAnims();
					introPhase = 6;
					introT = -0.05;
					winkDone = false;
					sonic.animation.play('finger', true);
					refreshPreview();
				}
			case 6:
				if (!winkDone && introT >= 1.2)
				{
					winkDone = true;
					sonic.animation.play('wink', true);
				}
				if (introT >= 2.5)
				{
					introT = 0;
					winkDone = false;
					sonic.animation.play('finger', true);
				}
			default:
		}
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (bg == null || infoText == null || sideText == null || warnText == null || targets.length < 1) return;

		refreshBackground();

		sonic.setPosition(num('sonicX'), num('sonicY'));
		logo.x = num('logoX');
		if (!bounceActive && (introPhase == 0 || introPhase == 6)) logo.y = num(targets[1].ky);
		copyright.setPosition(num('copyrightX'), num('copyrightY'));
		player.setPosition(num('playerX'), num('playerY'));
		options.setPosition(num('optionsX'), num('optionsY'));
		icon.setPosition(num('iconX'), menuSel == 1 ? num('playerY') : num('optionsY'));

		guides[0].y = num('logoStartY');
		guides[1].y = num('logoApexY');
		guides[2].y = num('logoRestY');
		guides[3].y = num('logoUnfinalY');
		guides[4].y = num('logoBeforeY');
		guides[5].y = num('logoFinalY');
		for (g in guides)
			g.visible = targets[cur].name == 'LOGO';

		updateOutline(outline, targets[cur].spr);
		updateList();
		updateInfo();
		updateSide();
	}

	function updateOutline(arr:Array<FlxSprite>, s:FlxSprite)
	{
		for (o in arr)
			o.visible = s != null;
		if (s == null) return;

		var th:Int = Std.int(Math.max(1, Math.round(2 / zoomLevels[zoomIdx])));
		var x:Float = s.x;
		var y:Float = s.y;
		var w:Float = Math.max(2, s.width);
		var h:Float = Math.max(2, s.height);

		arr[0].setPosition(x, y);
		arr[0].setGraphicSize(Std.int(w), th);
		arr[1].setPosition(x, y + h - th);
		arr[1].setGraphicSize(Std.int(w), th);
		arr[2].setPosition(x, y);
		arr[2].setGraphicSize(th, Std.int(h));
		arr[3].setPosition(x + w - th, y);
		arr[3].setGraphicSize(th, Std.int(h));
		for (o in arr)
			o.updateHitbox();
	}

	function updateList()
	{
		for (i in 0...targets.length)
		{
			var s:FlxSprite = targets[i].spr;
			targetTexts[i].text = (i == cur ? '> ' : '  ') + targets[i].name + (s.visible ? '' : ' (hidden)');
			targetTexts[i].color = i == cur ? 0xFFFFD800 : (s.visible ? 0xFFFFFFFF : 0xFF707080);
		}
	}

	function updateInfo()
	{
		var t:TitleTarget = targets[cur];
		var s:FlxSprite = t.spr;
		var pos:String = 'X ' + Std.int(num(t.kx)) + (t.ky != null ? '   Y ' + Std.int(num(t.ky)) : '');
		var snap:Int = snapSizes[snapIdx];
		var mouse:String = mouseInView() ? Std.int(mouseLX()) + ', ' + Std.int(mouseLY()) : '-';

		infoText.text = 'SELECTED: ' + t.name + '   ' + pos + '   SIZE ' + Std.int(s.width) + 'x' + Std.int(s.height) + (unsaved ? '   [UNSAVED]' : '') + '\n'
			+ 'ZOOM x' + zoomLevels[zoomIdx] + '   SNAP ' + (snap > 0 ? snap + 'px' : 'OFF') + '   GRID ' + (showGrid ? 'ON' : 'OFF') + '   MASK ' + (showMask ? 'ON' : 'OFF') + '   MOUSE ' + mouse + '\n'
			+ 'Drag: move  |  Arrows: nudge (SHIFT x10)  |  TAB / 1-6: select  |  V: hide layer (SHIFT+V: show all)\n'
			+ 'Wheel: zoom  |  Right drag: pan  |  F: reset view  |  C: center X (SHIFT+C: center Y)  |  BACKSPACE: defaults\n'
			+ 'R: replay bounce  |  I: play intro  |  M: menu item  |  L: language  |  W: wink  |  G: grid  |  N: snap  |  O: mask\n'
			+ 'Q / E: time of day  |  , / . : moon phase  |  ALT while dragging: no center snap  |  CTRL+Z / CTRL+Y: undo / redo  |  K: logo point';
	}

	function updateSide()
	{
		var period:String = currentPeriod();
		sideText.text = 'TIME: ' + period + '\n'
			+ (period == 'Night' ? 'MOON: ' + moonShort() + '\n' : '')
			+ 'LANG: ' + languageKey() + '\n'
			+ 'MENU: ' + (menuSel == 1 ? '1 PLAYER' : 'OPTIONS') + '\n\n'
			+ 'BOUNCE\n' + bounceStats() + '\n\n'
			+ 'UNDO: ' + undoStack.length + '\nREDO: ' + redoStack.length;

		var w:Array<String> = warnings();
		warnText.text = w.length > 0 ? 'WARNINGS\n' + w.join('\n') : '';
	}

	function mouseLX():Float
	{
		return viewCX + (FlxG.mouse.screenX - cam.x - VIEW_W / 2) / zoomLevels[zoomIdx];
	}

	function mouseLY():Float
	{
		return viewCY + (FlxG.mouse.screenY - cam.y - VIEW_H / 2) / zoomLevels[zoomIdx];
	}

	function mouseInView():Bool
	{
		return FlxG.mouse.screenX >= cam.x && FlxG.mouse.screenX < cam.x + VIEW_W && FlxG.mouse.screenY >= cam.y && FlxG.mouse.screenY < cam.y + VIEW_H;
	}

	function pickTarget(px:Float, py:Float):Int
	{
		var i:Int = targets.length - 1;
		while (i >= 0)
		{
			var s:FlxSprite = targets[i].spr;
			if (s.visible && s.alpha > 0 && px >= s.x && px <= s.x + s.width && py >= s.y && py <= s.y + s.height) return i;
			i--;
		}
		return -1;
	}

	function listRowAt(sx:Float, sy:Float):Int
	{
		if (sx < listX || sx > listX + LIST_W || sy < camY) return -1;
		var r:Int = Std.int((sy - camY) / LIST_ROW);
		return r >= 0 && r < targets.length ? r : -1;
	}

	function selectTarget(i:Int)
	{
		cur = (i + targets.length) % targets.length;
		refreshPreview();
	}

	override function handleKeys(elapsed:Float)
	{
		handleMouse();

		if (FlxG.keys.pressed.CONTROL)
		{
			if (FlxG.keys.justPressed.Z)
			{
				if (FlxG.keys.pressed.SHIFT) redo();
				else undo();
			}
			if (FlxG.keys.justPressed.Y) redo();
			return;
		}

		var shift:Bool = FlxG.keys.pressed.SHIFT;
		var nums:Array<Bool> = [
			FlxG.keys.justPressed.ONE,
			FlxG.keys.justPressed.TWO,
			FlxG.keys.justPressed.THREE,
			FlxG.keys.justPressed.FOUR,
			FlxG.keys.justPressed.FIVE,
			FlxG.keys.justPressed.SIX
		];
		for (i in 0...nums.length)
			if (nums[i] && i < targets.length) selectTarget(i);

		if (FlxG.keys.justPressed.TAB) selectTarget(cur + (shift ? -1 : 1));
		if (FlxG.keys.justPressed.R) startBounce();
		if (FlxG.keys.justPressed.K) cycleLogoPoint();
		if (FlxG.keys.justPressed.I) toggleIntro();
		if (FlxG.keys.justPressed.M) toggleMenuSel();
		if (FlxG.keys.justPressed.L) nextLanguage();
		if (FlxG.keys.justPressed.W) playWink();
		if (FlxG.keys.justPressed.G) toggleGrid();
		if (FlxG.keys.justPressed.N) cycleSnap();
		if (FlxG.keys.justPressed.O) toggleMask();
		if (FlxG.keys.justPressed.F) resetView();
		if (FlxG.keys.justPressed.V)
		{
			if (shift) showAllLayers();
			else toggleHidden(cur);
		}
		if (FlxG.keys.justPressed.C) centerSelected(shift);
		if (FlxG.keys.justPressed.BACKSPACE) resetSelected();
		if (FlxG.keys.justPressed.Q) cycleField('timeOfDay', timeOptions, -1);
		if (FlxG.keys.justPressed.E) cycleField('timeOfDay', timeOptions, 1);
		if (FlxG.keys.justPressed.COMMA) cycleField('moonPhase', moonOptions(), -1);
		if (FlxG.keys.justPressed.PERIOD) cycleField('moonPhase', moonOptions(), 1);

		handleNudge(elapsed);
	}

	function handleNudge(elapsed:Float)
	{
		var step:Float = FlxG.keys.pressed.SHIFT ? 10 : 1;
		var jp:Array<Bool> = [FlxG.keys.justPressed.LEFT, FlxG.keys.justPressed.RIGHT, FlxG.keys.justPressed.UP, FlxG.keys.justPressed.DOWN];
		var pr:Array<Bool> = [FlxG.keys.pressed.LEFT, FlxG.keys.pressed.RIGHT, FlxG.keys.pressed.UP, FlxG.keys.pressed.DOWN];
		var any:Bool = false;
		var t:TitleTarget = targets[cur];

		for (i in 0...4)
		{
			var fire:Bool = false;
			if (jp[i])
			{
				holdT[i] = -REPEAT_DELAY;
				fire = true;
			}
			else if (pr[i])
			{
				holdT[i] += elapsed;
				if (holdT[i] >= REPEAT_RATE)
				{
					holdT[i] -= REPEAT_RATE;
					fire = true;
				}
			}
			else holdT[i] = 0;

			if (pr[i]) any = true;
			if (!fire) continue;

			switch (i)
			{
				case 0:
					addNum(t.kx, -step);
				case 1:
					addNum(t.kx, step);
				case 2:
					if (t.ky != null) addNum(t.ky, -step);
				default:
					if (t.ky != null) addNum(t.ky, step);
			}
			pendingCommit = true;
		}

		if (pendingCommit && !any)
		{
			pendingCommit = false;
			commit();
		}
	}

	function handleMouse()
	{
		var inView:Bool = mouseInView();

		if (FlxG.mouse.justPressed)
		{
			var row:Int = listRowAt(FlxG.mouse.screenX, FlxG.mouse.screenY);
			if (row >= 0) selectTarget(row);
			else if (inView && !bounceActive && !introBusy())
			{
				var hit:Int = pickTarget(mouseLX(), mouseLY());
				if (hit >= 0)
				{
					cur = hit;
					dragging = true;
					dragStartX = mouseLX();
					dragStartY = mouseLY();
					dragValX = num(targets[cur].kx);
					dragValY = targets[cur].ky != null ? num(targets[cur].ky) : 0;
					refreshPreview();
				}
			}
		}

		if (FlxG.mouse.justPressedRight)
		{
			var row2:Int = listRowAt(FlxG.mouse.screenX, FlxG.mouse.screenY);
			if (row2 >= 0) toggleHidden(row2);
			else if (inView)
			{
				panning = true;
				panLastX = FlxG.mouse.screenX;
				panLastY = FlxG.mouse.screenY;
			}
		}

		if (!FlxG.mouse.pressedRight) panning = false;
		if (panning)
		{
			var z:Float = zoomLevels[zoomIdx];
			viewCX -= (FlxG.mouse.screenX - panLastX) / z;
			viewCY -= (FlxG.mouse.screenY - panLastY) / z;
			panLastX = FlxG.mouse.screenX;
			panLastY = FlxG.mouse.screenY;
			applyView();
		}

		if (inView && FlxG.mouse.wheel != 0) changeZoom(FlxG.mouse.wheel > 0 ? 1 : -1);

		if (!FlxG.mouse.pressed)
		{
			if (dragging) endDrag();
			return;
		}
		if (dragging) doDrag();
	}

	function endDrag()
	{
		dragging = false;
		snapV.visible = false;
		snapH.visible = false;
		commit();
	}

	function doDrag()
	{
		var t:TitleTarget = targets[cur];
		var s:FlxSprite = t.spr;
		var step:Int = snapSizes[snapIdx];
		var rawX:Float = dragValX + (mouseLX() - dragStartX);
		var rawY:Float = dragValY + (mouseLY() - dragStartY);
		var nx:Float = step > 0 ? Math.round(rawX / step) * step : Math.round(rawX);
		var ny:Float = step > 0 ? Math.round(rawY / step) * step : Math.round(rawY);
		var sv:Bool = false;
		var sh:Bool = false;

		if (!FlxG.keys.pressed.ALT)
		{
			if (Math.abs(nx + s.width / 2 - LOGICAL_W / 2) <= CENTER_SNAP)
			{
				nx = Math.round(LOGICAL_W / 2 - s.width / 2);
				sv = true;
			}
			if (t.ky != null && Math.abs(ny + s.height / 2 - LOGICAL_H / 2) <= CENTER_SNAP)
			{
				ny = Math.round(LOGICAL_H / 2 - s.height / 2);
				sh = true;
			}
		}

		snapV.visible = sv;
		snapH.visible = sh;

		var changed:Bool = nx != num(t.kx);
		setVal(t.kx, nx);
		if (t.ky != null)
		{
			if (ny != num(t.ky)) changed = true;
			setVal(t.ky, ny);
		}
		if (changed)
		{
			unsaved = true;
			loadEntryToUI();
		}
	}

	override function updatePreview(elapsed:Float)
	{
		if (cam == null || targets.length < 1) return;

		hoverIdx = mouseInView() && !dragging && !panning ? pickTarget(mouseLX(), mouseLY()) : -1;
		updateOutline(hoverOutline, hoverIdx >= 0 && hoverIdx != cur ? targets[hoverIdx].spr : null);

		if (introPhase > 0) updateIntro(elapsed);

		if (bounceActive)
		{
			bounceTimer += Math.min(elapsed, 0.1);
			while (bounceActive && bounceTimer >= BOUNCE_STEP)
			{
				bounceTimer -= BOUNCE_STEP;
				stepBounce();
			}
			updateOutline(outline, targets[cur].spr);
		}

		if (infoText != null) updateInfo();
	}

	override function destroy()
	{
		if (cam != null)
		{
			FlxG.cameras.remove(cam, true);
			cam = null;
		}
		super.destroy();
	}
}
