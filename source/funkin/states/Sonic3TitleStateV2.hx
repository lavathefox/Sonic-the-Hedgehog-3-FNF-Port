package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxTimer;
import flixel.util.FlxColor;

import backend.ClientPrefs;
import backend.MusicBeatState;
import backend.Paths;
import backend.MobileControls;

import options.Sonic3Options;

#if DISCORD_ALLOWED
import backend.Discord;
#end

class Sonic3TitleStateV2 extends MusicBeatState
{
	var LANGUAGE:String = 'ENGLISH';

	var canPressStart:Bool = false;
	var selectedStart:Bool = false;
	var segaFinished:Bool = false;

	var menuSelection:Int = 1;

	public static inline var LAYOUT_FILE:String = 'data/sonic3Title.json';

	var PLAYER_Y:Float = 196;
	var OPTIONS_Y:Float = 206;
	var PLAYER_X:Float = 108;
	var OPTIONS_X:Float = 108;
	var ICON_X:Float = 80;

	var sonicX:Float = 0;
	var sonicY:Float = -7;
	var logoX:Float = 0;
	var copyrightX:Float = 0;
	var copyrightY:Float = 7;

	var forceTime:String = 'Auto';
	var forceMoon:String = 'Auto';

	static inline var DAWN_START:Int = 330;
	static inline var DAY_START:Int = 360;
	static inline var SUNSET_START:Int = 1050;
	static inline var NIGHT_START:Int = 1110;

	var titleBg:FlxSprite;
	var titleBgDay:FlxSprite;
	var titleBgSunset:FlxSprite;
	var titleBgNight:FlxSprite;
	var titleBgDawn:FlxSprite;

	var moonBackgrounds:Map<String, FlxSprite> = new Map();

	var sonic:FlxSprite;
	var title:FlxSprite;
	var copyright:FlxSprite;

	var player:FlxSprite;
	var options:FlxSprite;
	var selectedIcon:FlxSprite;

	var blueFade:FlxSprite;
	var blackFade:FlxSprite;

	var segaIntro:FlxSprite;

	var LOGO_START_Y:Float = 260;
	var LOGO_APEX_Y:Float = -27;
	var LOGO_REST_Y:Float = -3;
	var LOGO_UNFINAL_Y:Float = -3;
	var LOGO_BEFORE_Y:Float = -3;
	var LOGO_FINAL_Y:Float = -3;
	var LOGO_SETTLE_FRAMES:Int = 8;
	var LOGO_RISE_FRAMES:Int = 23;
	var LOGO_GRAVITY:Float = 0.21875;
	var LOGO_BOUNCE_DAMPING:Float = 0.45;
	static inline var LOGO_MIN_BOUNCE_SPEED:Float = 0.5;
	static inline var LOGO_STEP:Float = 1 / 60;
	static inline var LOGO_MAX_ELAPSED:Float = 0.1;

	var logoActive:Bool = false;
	var logoRising:Bool = false;
	var logoY:Float = 0;
	var logoVelocity:Float = 0;
	var logoRiseDecel:Float = 0;
	var logoStepTimer:Float = 0;

	var settleStage:Int = 0;
	var settleFrame:Int = 0;

	public static var MOON_PHASES:Array<String> = [
		'titleBgNightNew',
		'titleBgNightCrescent',
		'titleBgNightQuarter',
		'titleBgNightWaxingGibbos',
		'titleBgNight',
		'titleBgNightWaningGibbos',
		'titleBgNightLastQuarter',
		'titleBgNightWaningCrescent'
	];

	public static function timeOfDayFor(total:Int):String
	{
		if (total >= DAWN_START && total < DAY_START)
			return 'Dawn';
		if (total >= DAY_START && total < SUNSET_START)
			return 'Day';
		if (total >= SUNSET_START && total < NIGHT_START)
			return 'Sunset';
		return 'Night';
	}

	public static function moonFor(unixSeconds:Float):String
	{
		var knownNewMoon:Float = 947182440;
		var lunarCycle:Float = 29.530588853;

		var moonAge:Float = ((unixSeconds - knownNewMoon) / 86400) % lunarCycle;
		if (moonAge < 0)
			moonAge += lunarCycle;

		if (moonAge < 1.85 || moonAge >= 27.68)
			return 'titleBgNightNew';
		if (moonAge < 7.38)
			return 'titleBgNightCrescent';
		if (moonAge < 11.07)
			return 'titleBgNightQuarter';
		if (moonAge < 14.77)
			return 'titleBgNightWaxingGibbos';
		if (moonAge < 18.46)
			return 'titleBgNight';
		if (moonAge < 22.15)
			return 'titleBgNightWaningGibbos';
		if (moonAge < 25.84)
			return 'titleBgNightLastQuarter';
		return 'titleBgNightWaningCrescent';
	}

	function layoutNum(root:Dynamic, key:String, def:Float):Float
	{
		if (root == null || !Reflect.hasField(root, key))
			return def;

		var value:Float = Std.parseFloat(Std.string(Reflect.field(root, key)));
		return Math.isNaN(value) ? def : value;
	}

	function layoutStr(root:Dynamic, key:String, def:String):String
	{
		if (root == null || !Reflect.hasField(root, key))
			return def;

		var value:Dynamic = Reflect.field(root, key);
		return value == null ? def : Std.string(value);
	}

	function loadLayout():Void
	{
		var raw:String = null;

		try
		{
			if (Paths.fileExists(LAYOUT_FILE, TEXT))
				raw = Paths.getTextFromFile(LAYOUT_FILE);
		}
		catch (e:Dynamic) {}

		if (raw == null || StringTools.trim(raw) == '')
			return;

		var root:Dynamic = null;

		try
		{
			root = haxe.Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			trace('Invalid ' + LAYOUT_FILE + ': ' + e);
			return;
		}

		sonicX = layoutNum(root, 'sonicX', sonicX);
		sonicY = layoutNum(root, 'sonicY', sonicY);
		logoX = layoutNum(root, 'logoX', logoX);
		LOGO_START_Y = layoutNum(root, 'logoStartY', LOGO_START_Y);
		LOGO_APEX_Y = layoutNum(root, 'logoApexY', LOGO_APEX_Y);
		LOGO_REST_Y = layoutNum(root, 'logoRestY', LOGO_REST_Y);
		LOGO_UNFINAL_Y = layoutNum(root, 'logoUnfinalY', LOGO_REST_Y);
		LOGO_BEFORE_Y = layoutNum(root, 'logoBeforeY', LOGO_UNFINAL_Y);
		LOGO_FINAL_Y = layoutNum(root, 'logoFinalY', LOGO_REST_Y);
		LOGO_SETTLE_FRAMES = Std.int(Math.max(1, layoutNum(root, 'logoSettleFrames', LOGO_SETTLE_FRAMES)));
		LOGO_RISE_FRAMES = Std.int(Math.max(2, layoutNum(root, 'logoRiseFrames', LOGO_RISE_FRAMES)));
		LOGO_GRAVITY = layoutNum(root, 'logoGravity', LOGO_GRAVITY);
		LOGO_BOUNCE_DAMPING = layoutNum(root, 'logoBounce', LOGO_BOUNCE_DAMPING);
		copyrightX = layoutNum(root, 'copyrightX', copyrightX);
		copyrightY = layoutNum(root, 'copyrightY', copyrightY);
		ICON_X = layoutNum(root, 'iconX', ICON_X);
		PLAYER_X = layoutNum(root, 'playerX', PLAYER_X);
		PLAYER_Y = layoutNum(root, 'playerY', PLAYER_Y);
		OPTIONS_X = layoutNum(root, 'optionsX', OPTIONS_X);
		OPTIONS_Y = layoutNum(root, 'optionsY', OPTIONS_Y);
		forceTime = layoutStr(root, 'timeOfDay', forceTime);
		forceMoon = layoutStr(root, 'moonPhase', forceMoon);
	}

	override public function create():Void
	{
		super.create();

		LANGUAGE = getCurrentLanguage();
		loadLayout();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence(
			tr('In the Title Screen', 'Na Tela de Título', 'En la Pantalla de Título'),
			'Sonic the Hedgehog 3 FNF Port'
		);
		#end

		FlxG.camera.scroll.set(-320, -223);
		FlxG.camera.zoom = 3;
		FlxG.camera.pixelPerfectRender = true;

		createBackgrounds();
		createSprites();
		createFades();
		createSegaIntro();

		setupVisibility();
		setupTimeBackground();

		FlxG.sound.play(Paths.sound('segaOpening'));

		#if android
		MobileControls.create();
		MobileControls.setEnabled(false);
		MobileControls.setVisible(false);
		#end

		FlxTween.tween(blueFade, {alpha: 0}, 0.6, {ease: FlxEase.sineOut});
		FlxTween.tween(blackFade, {alpha: 0}, 0.5, {ease: FlxEase.sineOut});

		new FlxTimer().start(2.9, function(timer:FlxTimer)
		{
			playSegaIntro();
		});
	}

	function getCurrentLanguage():String
	{
		var language:String = StringTools.trim(Std.string(ClientPrefs.data.language).toUpperCase());

		switch (language)
		{
			case 'PORTUGUESE', 'PORTUGUES', 'PORTUGUÊS', 'PTBR', 'PT-BR', 'PT_BR', 'BRAZILIAN PORTUGUESE':
				return 'PORTUGUESE';

			case 'ESPANOL', 'ESPAÑOL', 'SPANISH', 'ES', 'ES-ES', 'ES_ES':
				return 'ESPANOL';

			default:
				return 'ENGLISH';
		}
	}

	function tr(en:String, pt:String, es:String):String
	{
		switch (LANGUAGE)
		{
			case 'PORTUGUESE':
				return pt;

			case 'ESPANOL':
				return es;

			default:
				return en;
		}
	}

	function getPlayerLanguageSprite():String
	{
		switch (LANGUAGE)
		{
			case 'PORTUGUESE':
				return 'titlescreen3/languages/1PlayerPTBR';

			case 'ESPANOL':
				return 'titlescreen3/languages/1PlayerES';

			default:
				return 'titlescreen3/1Player';
		}
	}

	function getOptionsLanguageSprite():String
	{
		switch (LANGUAGE)
		{
			case 'PORTUGUESE':
				return 'titlescreen3/languages/OptionsPTBR';

			case 'ESPANOL':
				return 'titlescreen3/languages/OptionsES';

			default:
				return 'titlescreen3/Options';
		}
	}

	public function setLanguage(language:String):Void
	{
		if (language != 'PORTUGUESE' && language != 'ENGLISH' && language != 'ESPANOL')
			return;

		LANGUAGE = language;

		var newPlayer:FlxSprite = createMenuSprite(player.x, player.y, getPlayerLanguageSprite(), '1PlayerNot', '1PlayerSelect');
		newPlayer.animation.play(menuSelection == 1 ? 'select' : 'idle');
		replaceMenuSprite(player, newPlayer);
		player = newPlayer;

		var newOptions:FlxSprite = createMenuSprite(options.x, options.y, getOptionsLanguageSprite(), 'OptionsNot', 'OptionsSelect');
		newOptions.animation.play(menuSelection == 2 ? 'select' : 'idle');
		replaceMenuSprite(options, newOptions);
		options = newOptions;
	}

	function addBackground(path:String, prefix:String):FlxSprite
	{
		var sprite:FlxSprite = createAnimatedSprite(path, prefix, 12, true);
		sprite.visible = false;
		add(sprite);
		return sprite;
	}

	function addMoonBackground(name:String, prefix:String):FlxSprite
	{
		var sprite:FlxSprite = addBackground('titlescreen3/' + name, prefix);
		moonBackgrounds.set(name, sprite);
		return sprite;
	}

	function createBackgrounds():Void
	{
		titleBg = addBackground('titlescreen3/titleBg', 'titleIdle');
		titleBg.visible = true;

		titleBgDay = addBackground('titlescreen3/titleBg', 'titleIdle');
		titleBgSunset = addBackground('titlescreen3/titleBgSunset', 'titleIdle');
		titleBgNight = addMoonBackground('titleBgNight', 'titleIdle');
		titleBgDawn = addBackground('titlescreen3/titleBgDawn', 'titleIdle');

		addMoonBackground('titleBgNightNew', 'titleBg');
		addMoonBackground('titleBgNightCrescent', 'titleBg');
		addMoonBackground('titleBgNightQuarter', 'titleBg');
		addMoonBackground('titleBgNightWaxingGibbos', 'titleIdle');
		addMoonBackground('titleBgNightLastQuarter', 'titleIdle');
		addMoonBackground('titleBgNightWaningCrescent', 'titleIdle');
		addMoonBackground('titleBgNightWaningGibbos', 'titleIdle');
	}

	function createAnimatedSprite(path:String, prefix:String, fps:Int, loop:Bool):FlxSprite
	{
		var sprite:FlxSprite = new FlxSprite(0, 0);

		sprite.frames = Paths.getSparrowAtlas(path);
		sprite.animation.addByPrefix('idle', prefix, fps, loop);
		sprite.animation.play('idle');
		sprite.antialiasing = false;

		return sprite;
	}

	function createSprites():Void
	{
		sonic = new FlxSprite(sonicX, sonicY);
		sonic.frames = Paths.getSparrowAtlas('titlescreen3/sonicTitleScreen');
		sonic.animation.addByPrefix('finger', 'sonicFinger', 12, true);
		sonic.animation.addByPrefix('wink', 'sonicWink', 12, false);
		sonic.animation.play('finger');
		add(sonic);

		title = new FlxSprite(logoX, LOGO_START_Y);
		title.loadGraphic(Paths.image('titlescreen3/FNFPortTitle'));
		title.antialiasing = false;
		add(title);

		copyright = new FlxSprite(copyrightX, copyrightY);
		copyright.loadGraphic(Paths.image('titlescreen3/copyright'));
		copyright.antialiasing = false;
		add(copyright);

		selectedIcon = new FlxSprite(ICON_X, PLAYER_Y);
		selectedIcon.loadGraphic(Paths.image('titlescreen3/selectedIcon'));
		selectedIcon.antialiasing = false;
		add(selectedIcon);

		createPlayerSprite();
		createOptionsSprite();
	}

	function createMenuSprite(x:Float, y:Float, path:String, idlePrefix:String, selectPrefix:String):FlxSprite
	{
		var sprite:FlxSprite = new FlxSprite(x, y);

		sprite.frames = Paths.getSparrowAtlas(path);
		sprite.animation.addByPrefix('idle', idlePrefix, 12, true);
		sprite.animation.addByPrefix('select', selectPrefix, 24, false);
		sprite.antialiasing = false;

		return sprite;
	}

	function replaceMenuSprite(oldSprite:FlxSprite, newSprite:FlxSprite):Void
	{
		newSprite.alpha = oldSprite.alpha;
		newSprite.visible = oldSprite.visible;

		var index:Int = members.indexOf(oldSprite);

		if (index >= 0)
			insert(index, newSprite);
		else
			add(newSprite);

		remove(oldSprite, true);
		oldSprite.destroy();
	}

	function createPlayerSprite():Void
	{
		player = createMenuSprite(PLAYER_X, PLAYER_Y, getPlayerLanguageSprite(), '1PlayerNot', '1PlayerSelect');
		player.animation.play('select');
		add(player);
	}

	function createOptionsSprite():Void
	{
		options = createMenuSprite(OPTIONS_X, OPTIONS_Y, getOptionsLanguageSprite(), 'OptionsNot', 'OptionsSelect');
		options.animation.play('idle');
		add(options);
	}

	function createFades():Void
	{
		blueFade = new FlxSprite(0, 0);
		blueFade.makeGraphic(FlxG.width, FlxG.height, FlxColor.fromRGB(0, 38, 255));
		blueFade.scrollFactor.set();
		blueFade.cameras = [FlxG.camera];
		add(blueFade);

		blackFade = new FlxSprite(0, 0);
		blackFade.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackFade.scrollFactor.set();
		blackFade.cameras = [FlxG.camera];
		add(blackFade);
	}

	function createSegaIntro():Void
	{
		segaIntro = new FlxSprite(0, 0);
		segaIntro.frames = Paths.getSparrowAtlas('titlescreen3/segaIntro');
		segaIntro.animation.addByPrefix('intro', 'segaIntro', 10, false);
		segaIntro.animation.play('intro');
		segaIntro.animation.pause();
		segaIntro.antialiasing = false;
		add(segaIntro);
	}

	function setupVisibility():Void
	{
		titleBg.alpha = 0;
		title.alpha = 0;
		sonic.alpha = 0;
		player.alpha = 0;
		options.alpha = 0;
		selectedIcon.alpha = 0;
		copyright.alpha = 0;

		segaIntro.alpha = 1;
		blueFade.alpha = 1;
		blackFade.alpha = 1;
	}

	function setupTimeBackground():Void
	{
		var now:Date = Date.now();
		var period:String = forceTime;

		if (period != 'Dawn' && period != 'Day' && period != 'Sunset' && period != 'Night')
			period = timeOfDayFor(now.getHours() * 60 + now.getMinutes());

		switch (period)
		{
			case 'Dawn':
				titleBgDawn.visible = true;
			case 'Day':
				titleBgDay.visible = true;
			case 'Sunset':
				titleBgSunset.visible = true;
			default:
				setMoonBackground(getMoonBackground());
		}
	}

	function getMoonBackground():String
	{
		if (forceMoon != 'Auto' && moonBackgrounds.exists(forceMoon))
			return forceMoon;

		return moonFor(Date.now().getTime() / 1000);
	}

	function setMoonBackground(name:String):Void
	{
		var background:FlxSprite = moonBackgrounds.get(name);

		if (background != null)
			background.visible = true;
	}

	function playSegaIntro():Void
	{
		segaIntro.animation.finishCallback = function(name:String)
		{
			segaIntro.animation.finishCallback = null;
			segaFinished = true;

			new FlxTimer().start(0.197, function(timer:FlxTimer)
			{
				startTitle();
			});
		};

		segaIntro.animation.play('intro', true);

		FlxG.sound.playMusic(Paths.music('TitleScreenSonic3'), 1, true);
	}

	function startTitle():Void
	{
		titleBg.alpha = 1;
		title.alpha = 1;
		sonic.alpha = 1;
		copyright.alpha = 1;

		segaIntro.alpha = 0;

		new FlxTimer().start(0.05, function(timer:FlxTimer)
		{
			startLogo();
		});
	}

	function startLogo():Void
	{
		var distance:Float = LOGO_START_Y - LOGO_APEX_Y;
		var riseSpeed:Float = (2 * distance) / (LOGO_RISE_FRAMES - 1);

		logoY = LOGO_START_Y;
		logoVelocity = -riseSpeed;
		logoRiseDecel = riseSpeed / LOGO_RISE_FRAMES;
		logoStepTimer = 0;
		logoRising = true;
		logoActive = true;
		settleStage = 0;
		settleFrame = 0;

		title.y = Math.round(logoY);
	}

	function stepSettle():Void
	{
		var points:Array<Float> = [LOGO_REST_Y, LOGO_UNFINAL_Y, LOGO_BEFORE_Y, LOGO_FINAL_Y];
		var from:Float = points[settleStage - 1];
		var to:Float = points[settleStage];
		var total:Int = from == to ? 1 : LOGO_SETTLE_FRAMES;

		settleFrame++;
		logoY = from + (to - from) * Math.min(1, settleFrame / total);
		title.y = Math.round(logoY);

		if (settleFrame < total)
			return;

		settleFrame = 0;
		settleStage++;

		if (settleStage > 3)
		{
			logoActive = false;
			showMenu();
		}
	}

	function stepLogo():Void
	{
		if (settleStage > 0)
		{
			stepSettle();
			return;
		}

		if (logoRising)
		{
			logoVelocity += logoRiseDecel;
			logoY += logoVelocity;

			if (logoVelocity >= 0)
			{
				logoY = LOGO_APEX_Y;
				logoVelocity = 0;
				logoRising = false;
			}

			title.y = Math.round(logoY);
			return;
		}

		logoVelocity += LOGO_GRAVITY;
		logoY += logoVelocity;

		if (logoY >= LOGO_REST_Y)
		{
			logoY = LOGO_REST_Y;
			logoVelocity = -logoVelocity * LOGO_BOUNCE_DAMPING;

			if (-logoVelocity < LOGO_MIN_BOUNCE_SPEED)
				settleStage = 1;
		}

		title.y = Math.round(logoY);
	}

	function showMenu():Void
	{
		player.alpha = 1;
		options.alpha = 1;
		selectedIcon.alpha = 1;

		player.animation.play('select', true);
		options.animation.play('idle', true);

		selectedIcon.y = PLAYER_Y;

		#if android
		MobileControls.addToState(this);
		MobileControls.setEnabled(true);
		MobileControls.setVisible(true);
		#end

		new FlxTimer().start(0.05, function(timer:FlxTimer)
		{
			playFinger();
		});
	}

	function playFinger():Void
	{
		sonic.animation.play('finger', true);

		new FlxTimer().start(1.2, function(timer:FlxTimer)
		{
			playWink();
		});
	}

	function playWink():Void
	{
		sonic.animation.play('wink', false);

		new FlxTimer().start(0.1, function(timer:FlxTimer)
		{
			if (!selectedStart)
				canPressStart = true;
		});

		new FlxTimer().start(1.3, function(timer:FlxTimer)
		{
			playFinger();
		});
	}

	function updateMenuSelection():Void
	{
		if (menuSelection == 1)
		{
			player.animation.play('select', true);
			options.animation.play('idle', true);

			selectedIcon.y = PLAYER_Y;
		}
		else
		{
			player.animation.play('idle', true);
			options.animation.play('select', true);

			selectedIcon.y = OPTIONS_Y;
		}

		FlxG.sound.play(Paths.sound('dataselectswitch'));
	}

	function changeMenuSelection(change:Int):Void
	{
		if (!canPressStart || selectedStart)
			return;

		menuSelection += change;

		if (menuSelection < 1)
			menuSelection = 2;
		else if (menuSelection > 2)
			menuSelection = 1;

		updateMenuSelection();
	}

	function selectMenu():Void
	{
		if (selectedStart || !canPressStart)
			return;

		if (menuSelection == 1)
		{
			selectedStart = true;
			canPressStart = false;

			#if android
			MobileControls.setEnabled(false);
			#end

			FlxG.sound.play(Paths.sound('confirmMenu'));

			player.animation.play('select', false);

			FlxTween.tween(blackFade, {alpha: 1}, 0.5, {ease: FlxEase.sineIn});
			FlxTween.tween(blueFade, {alpha: 1}, 0.6, {ease: FlxEase.sineIn});

			new FlxTimer().start(0.6, function(timer:FlxTimer)
			{
				goDataSelect();
			});
		}
		else if (menuSelection == 2)
		{
			canPressStart = false;

			FlxG.sound.play(Paths.sound('confirmMenu'));

			MusicBeatState.switchState(new Sonic3Options());
		}
	}

	function goDataSelect():Void
	{
		#if android
		if (MobileControls.isAttachedTo(this))
			MobileControls.removeFromState(this);
		#end

		MusicBeatState.switchState(new DataSelectState());
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (logoActive)
		{
			logoStepTimer += Math.min(elapsed, LOGO_MAX_ELAPSED);

			while (logoActive && logoStepTimer >= LOGO_STEP)
			{
				logoStepTimer -= LOGO_STEP;
				stepLogo();
			}
		}

		#if android
		MobileControls.update();
		#end

		if (!segaFinished)
			return;

		if (!canPressStart || selectedStart)
			return;

		var moveUp:Bool = FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W;
		var moveDown:Bool = FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S;
		var confirm:Bool = FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.Z;

		#if android
		moveUp = moveUp || MobileControls.upJustPressed;
		moveDown = moveDown || MobileControls.downJustPressed;
		confirm = confirm || MobileControls.aJustPressed;
		#end

		if (moveUp)
			changeMenuSelection(-1);
		else if (moveDown)
			changeMenuSelection(1);

		if (confirm)
			selectMenu();
	}

	override public function destroy():Void
	{
		#if android
		if (MobileControls.isAttachedTo(this))
			MobileControls.removeFromState(this);
		#end

		moonBackgrounds.clear();

		super.destroy();
	}
}
