package states.editors.sonic;

import states.Sonic3TitleStateV2;

typedef TitleTarget =
{
	var name:String;
	var spr:FlxSprite;
	var kx:String;
	var ky:String;
}

/**
 * Editor for the layout of Sonic3TitleStateV2.
 * Saves `sonic3Title.json`, which the title screen reads from `data/sonic3Title.json`.
 */
class TitleScreenEditorState extends SonicEditorBase
{
	static inline var ZOOM:Float = 1.5;
	static inline var VIEW_W:Int = 480;
	static inline var VIEW_H:Int = 336;
	static inline var LOGICAL_W:Int = 320;
	static inline var LOGICAL_H:Int = 224;
	static inline var BOUNCE_STEP:Float = 1 / 60;
	static inline var BOUNCE_MIN_SPEED:Float = 0.5;
	static inline var BOUNCE_MAX_STEPS:Int = 900;

	static var languages:Array<String> = ['ENGLISH', 'PORTUGUESE', 'ESPANOL'];

	var cam:FlxCamera;
	var camX:Float = 0;
	var camY:Float = 0;

	var bg:FlxSprite;
	var sonic:FlxSprite;
	var logo:FlxSprite;
	var copyright:FlxSprite;
	var icon:FlxSprite;
	var player:FlxSprite;
	var options:FlxSprite;

	var outline:Array<FlxSprite> = [];
	var guides:Array<FlxSprite> = [];
	var infoText:FlxText;

	var targets:Array<TitleTarget> = [];
	var cur:Int = 0;

	var menuSel:Int = 1;
	var langIdx:Int = 0;
	var bgKey:String = '';

	var dragging:Bool = false;
	var dragStartX:Float = 0;
	var dragStartY:Float = 0;
	var dragValX:Float = 0;
	var dragValY:Float = 0;

	var bounceActive:Bool = false;
	var bounceRising:Bool = false;
	var bounceY:Float = 0;
	var bounceVel:Float = 0;
	var bounceDecel:Float = 0;
	var bounceTimer:Float = 0;
	var bounceSteps:Int = 0;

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
			fList('timeOfDay', 'Time Of Day', ['Auto', 'Dawn', 'Day', 'Sunset', 'Night'], 'Auto'),
			fList('moonPhase', 'Moon Phase', ['Auto'].concat(Sonic3TitleStateV2.MOON_PHASES), 'Auto')
		];
		extraButtons = [
			{label: 'Replay', cb: startBounce},
			{label: 'Select', cb: toggleMenuSel},
			{label: 'Lang', cb: nextLanguage},
			{label: 'Wink', cb: playWink}
		];
	}

	// ---------------------------------------------------------------- preview

	override function createPreview()
	{
		camX = previewX + Math.floor((previewW - VIEW_W) / 2);
		camY = previewY + 12;

		var border:FlxSprite = new FlxSprite(camX - 3, camY - 3).makeGraphic(VIEW_W + 6, VIEW_H + 6, 0xFF6A6A90);
		add(border);

		cam = new FlxCamera(Std.int(camX), Std.int(camY), VIEW_W, VIEW_H);
		cam.bgColor = 0xFF000000;
		FlxG.cameras.add(cam, false);
		cam.zoom = ZOOM;
		// same trick the real title state uses: put world (0, 0) in the view's top-left corner
		cam.scroll.set(-VIEW_W * 0.5 * (1 - 1 / ZOOM), -VIEW_H * 0.5 * (1 - 1 / ZOOM));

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

		for (i in 0...3)
		{
			var g:FlxSprite = new FlxSprite(0, 0).makeGraphic(LOGICAL_W, 1, [0xFFFF4060, 0xFF40FF80, 0xFF40D8FF][i]);
			g.alpha = 0.7;
			g.visible = false;
			put(g);
			guides.push(g);
		}

		for (i in 0...4)
		{
			var o:FlxSprite = new FlxSprite(0, 0).makeGraphic(1, 1, 0xFFFFD800);
			put(o);
			outline.push(o);
		}

		targets = [
			{name: 'SONIC', spr: sonic, kx: 'sonicX', ky: 'sonicY'},
			{name: 'LOGO', spr: logo, kx: 'logoX', ky: 'logoRestY'},
			{name: 'COPYRIGHT', spr: copyright, kx: 'copyrightX', ky: 'copyrightY'},
			{name: 'ICON', spr: icon, kx: 'iconX', ky: null},
			{name: '1 PLAYER', spr: player, kx: 'playerX', ky: 'playerY'},
			{name: 'OPTIONS', spr: options, kx: 'optionsX', ky: 'optionsY'}
		];

		infoText = new FlxText(camX, camY + VIEW_H + 8, VIEW_W, '', 12);
		infoText.setFormat(Paths.font('vcr.ttf'), 12, FlxColor.WHITE, LEFT);
		add(infoText);
	}

	function put(s:FlxSprite):FlxSprite
	{
		s.cameras = [cam];
		add(s);
		return s;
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

	// ------------------------------------------------------------- background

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

	// ----------------------------------------------------------- logo bounce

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
		logo.y = Math.round(bounceY);
		setStatus('Replaying logo bounce');
	}

	function stepBounce()
	{
		bounceSteps++;
		if (bounceSteps > BOUNCE_MAX_STEPS)
		{
			bounceActive = false;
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
			if (-bounceVel < BOUNCE_MIN_SPEED)
			{
				bounceActive = false;
				refreshPreview();
				return;
			}
		}
		logo.y = Math.round(bounceY);
	}

	// ------------------------------------------------------------ preview sync

	override function refreshPreview()
	{
		super.refreshPreview();
		if (bg == null || infoText == null) return;

		refreshBackground();

		sonic.setPosition(num('sonicX'), num('sonicY'));
		logo.x = num('logoX');
		if (!bounceActive) logo.y = num('logoRestY');
		copyright.setPosition(num('copyrightX'), num('copyrightY'));
		player.setPosition(num('playerX'), num('playerY'));
		options.setPosition(num('optionsX'), num('optionsY'));
		icon.setPosition(num('iconX'), menuSel == 1 ? num('playerY') : num('optionsY'));

		guides[0].y = num('logoStartY');
		guides[1].y = num('logoApexY');
		guides[2].y = num('logoRestY');
		for (g in guides)
			g.visible = targets.length > 0 && targets[cur].name == 'LOGO';

		updateOutline();
		updateInfo();
	}

	function updateOutline()
	{
		if (targets.length < 1) return;
		var s:FlxSprite = targets[cur].spr;
		var x:Float = s.x;
		var y:Float = s.y;
		var w:Float = Math.max(2, s.width);
		var h:Float = Math.max(2, s.height);

		outline[0].setPosition(x, y);
		outline[0].setGraphicSize(Std.int(w), 1);
		outline[1].setPosition(x, y + h - 1);
		outline[1].setGraphicSize(Std.int(w), 1);
		outline[2].setPosition(x, y);
		outline[2].setGraphicSize(1, Std.int(h));
		outline[3].setPosition(x + w - 1, y);
		outline[3].setGraphicSize(1, Std.int(h));
		for (o in outline)
			o.updateHitbox();
	}

	function updateInfo()
	{
		var t:TitleTarget = targets[cur];
		var pos:String = 'X ' + Std.int(num(t.kx)) + (t.ky != null ? '   Y ' + Std.int(num(t.ky)) : '');
		infoText.text = 'SELECTED: ' + t.name + '   ' + pos + '   LANG: ' + languageKey() + '\n'
			+ 'Drag with mouse  |  Arrows: nudge (SHIFT x10)  |  TAB: next  |  R: replay bounce';
	}

	// ------------------------------------------------------------------ input

	function mouseLogical():FlxPoint
	{
		return FlxPoint.weak((FlxG.mouse.screenX - cam.x) / ZOOM, (FlxG.mouse.screenY - cam.y) / ZOOM);
	}

	function mouseInView():Bool
	{
		return FlxG.mouse.screenX >= cam.x && FlxG.mouse.screenX < cam.x + VIEW_W && FlxG.mouse.screenY >= cam.y && FlxG.mouse.screenY < cam.y + VIEW_H;
	}

	function pickTarget(p:FlxPoint):Int
	{
		var i:Int = targets.length - 1;
		while (i >= 0)
		{
			var s:FlxSprite = targets[i].spr;
			if (p.x >= s.x && p.x <= s.x + s.width && p.y >= s.y && p.y <= s.y + s.height) return i;
			i--;
		}
		return -1;
	}

	function selectTarget(i:Int)
	{
		cur = (i + targets.length) % targets.length;
		refreshPreview();
	}

	override function handleKeys(elapsed:Float)
	{
		if (FlxG.keys.justPressed.TAB) selectTarget(cur + (FlxG.keys.pressed.SHIFT ? -1 : 1));
		if (FlxG.keys.justPressed.R) startBounce();

		var t:TitleTarget = targets[cur];
		var step:Float = FlxG.keys.pressed.SHIFT ? 10 : 1;
		if (FlxG.keys.justPressed.LEFT) addNum(t.kx, -step);
		if (FlxG.keys.justPressed.RIGHT) addNum(t.kx, step);
		if (t.ky != null)
		{
			if (FlxG.keys.justPressed.UP) addNum(t.ky, -step);
			if (FlxG.keys.justPressed.DOWN) addNum(t.ky, step);
		}

		handleDrag();
	}

	function handleDrag()
	{
		if (FlxG.mouse.justPressed && mouseInView() && !bounceActive)
		{
			var p:FlxPoint = mouseLogical();
			var hit:Int = pickTarget(p);
			if (hit >= 0)
			{
				cur = hit;
				dragging = true;
				dragStartX = p.x;
				dragStartY = p.y;
				dragValX = num(targets[cur].kx);
				dragValY = targets[cur].ky != null ? num(targets[cur].ky) : 0;
				refreshPreview();
			}
		}

		if (!FlxG.mouse.pressed)
		{
			dragging = false;
			return;
		}
		if (!dragging) return;

		var p:FlxPoint = mouseLogical();
		var t:TitleTarget = targets[cur];
		var nx:Float = Math.round(dragValX + (p.x - dragStartX));
		var changed:Bool = nx != num(t.kx);
		setVal(t.kx, nx);
		if (t.ky != null)
		{
			var ny:Float = Math.round(dragValY + (p.y - dragStartY));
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
		if (!bounceActive) return;

		bounceTimer += Math.min(elapsed, 0.1);
		while (bounceActive && bounceTimer >= BOUNCE_STEP)
		{
			bounceTimer -= BOUNCE_STEP;
			stepBounce();
		}
	}

	// ------------------------------------------------------------------ misc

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
