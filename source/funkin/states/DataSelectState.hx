package states;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

import backend.Song;
import backend.Difficulty;
import backend.Paths;
import backend.MobileControls;
import backend.StageData;
import backend.SonicFadeTransition;
import backend.Mods;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef HudSlot =
{
	var sprites:Array<FlxSprite>;
	var relX:Array<Float>;
	var relY:Array<Float>;
	var shown:Array<Bool>;
}

class DataSelectState extends MusicBeatState
{
	static inline var SONG_ID:String = 'too-slow';
	static inline var SECRET_SONG_ID:String = 'uncontrolled-infinity';
	static inline var SECRET_SONG_DIFFICULTY:String = 'Hard';

	static inline var SAVE_COUNT:Int = 8;

	static inline var TOTAL_SLOTS:Int = SAVE_COUNT + 2;
	static inline var VISIBLE_SLOTS:Int = 3;

	static inline var SAVE_IMAGE_NORMAL:String = 'dataselectSave';
	static inline var SAVE_IMAGE_LARGE:String = 'dataSelectLarge';
	static inline var ARROW_IMAGE_NORMAL:String = 'dataselectarrow';
	static inline var ARROW_IMAGE_LARGE:String = 'dataSelectArrowLarge';

	static inline var COMPLETE_IMAGE:String = 'bf_saveData';

	static inline var CHOICE_ARROW_UP_IMAGE:String = 'dataArrowUp';
	static inline var CHOICE_ARROW_DOWN_IMAGE:String = 'dataArrowDown';

	static inline var HUD_LIFE_ICON:String = 'bfLifeIcon';
	static inline var HUD_COLON:String = 'colon';
	static inline var HUD_CONT_ICON:String = 'bfContinueIcon';
	static inline var HUD_NUMBER_PREFIX:String = 'number';

	static var HUD_FOLDERS:Array<String> = ['dataselect/', 'dataselect/hud/', 'dataselect/numbersData/', ''];

	static inline var LIVES_FILE:String = 'lives.dat';
	static inline var CONTINUES_FILE:String = 'continues.dat';

	static inline var LIVES_DIGITS:Int = 2;

	static inline var DEBUG_CODE:String = 'DEBUGER';

	var useLargeSaves:Bool = false;

	var portraitLargeOffsetY:Float = 0;

	var slotStartX:Float = 2;
	var slotY:Float = 36;

	var slotSpacing:Float = 111;

	var windowLeft:Float = 0;
	var windowRight:Float = 0;

	var newPortraitImages:Array<String> = [
		'newIcon',
		'newIcon',
		'newIcon',
		'newIcon',
		'newIcon',
		'newIcon',
		'newIcon',
		'newIcon'
	];

	var usedPortraitImages:Array<String> = [
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait',
		'aiz_savePortrait'
	];

	var choicePortraitImages:Array<String> = ['aiz_savePortrait', 'majin_savePortrait'];

	var choiceSongs:Array<String> = [SONG_ID, SECRET_SONG_ID];

	var choiceDifficulties:Array<String> = [null, SECRET_SONG_DIFFICULTY];

	var choiceArrowUpOffsetX:Float = 0;
	var choiceArrowUpOffsetY:Float = 0;
	var choiceArrowDownOffsetX:Float = 0;
	var choiceArrowDownOffsetY:Float = 0;

	var choiceArrowDisabledAlpha:Float = 0.35;

	var cursorAnchor:Int = 1;

	var scrollIndex:Int = 0;
	var scrollX:Float = 0;
	var scrollTween:FlxTween;

	var selection:Int = 2;
	var isMoving:Bool = false;
	var doFlicker:Bool = true;
	var confirming:Bool = false;

	var globalTimer:Int = 1;

	var saveLift:Float = 6;
	var moveTime:Float = 0.2;

	var portraitX:Float = 5;
	var portraitY:Float = 5;

	var arrowX:Float = 5;
	var arrowY:Float = -10;

	var otherSaveOffsetX:Float = 0;
	var otherSaveOffsetY:Float = 0;

	var otherSaveLift:Float = 0;

	var noSaveTextX:Float = 14;
	var noSaveTextY:Float = 90;

	var deleteTextX:Float = 14;

	var otherArrowX:Float = 0;
	var otherArrowY:Float = 0;

	var bfX:Float = 22;
	var bfY:Float = 54;

	var bfOtherOffsetX:Float = 0;
	var bfOtherOffsetY:Float = 0;

	var hudLivesOffsetY:Float = 47;

	var hudContinueOffsetY:Float = 18;

	var hudOnlySelected:Bool = false;

	var hudShowOnUnusedSaves:Bool = false;

	var hudGap:Float = 1;
	var hudDigitGap:Float = 0;

	var continuesValue:Int = 0;

	var continuesPath:String = null;

	var livesValue:Int = -1;

	var livesPath:String = null;

	var digitGraphics:Array<FlxGraphic> = [];
	var huds:Array<HudSlot> = [];

	var hudMissingImages:Array<String> = [];

	var uiMissingImages:Array<String> = [];

	var uiReady:Bool = false;

	var eggCenterOffsetX:Float = -4;
	var eggCenterOffsetY:Float = -4;

	var eggArrowOffsetX:Float = 10;

	var eggBlend:Float = 0;
	var eggBlendTween:FlxTween;

	var eggSelectDelay:Float = 0.4;

	var eggman:FlxSprite;
	var eggTimer:FlxTimer;

	var deleteMode:Bool = false;

	var deleteConfirm:Bool = false;

	var saveUsed:Array<Bool> = [];

	var completed:Array<String> = [];

	var slotChoice:Array<Int> = [];

	var secretBuffer:String = '';
	var secretActive:Bool = false;

	var debugBuffer:String = '';
	var debugOpening:Bool = false;

	var mobileCode:Array<String> = ['right', 'right', 'up', 'up', 'down', 'down', 'a'];
	var mobileStep:Int = 0;

	var arrowDownX:Float = 60;
	var arrowDownY:Float = 75;

	var bfJumpHeight:Float = 20;
	var bfFallDistance:Float = 300;

	var delayReveal:Float = 1;
	var delayConfused:Float = 1.8;
	var delayArrowDown:Float = 2;
	var delayBalanceHead:Float = 2.1;
	var delayLookDown:Float = 2;
	var delayJump:Float = 2;

	var secretTimers:Array<FlxTimer> = [];
	var secretFadeDone:Bool = false;
	var secretCam:FlxCamera;
	var cover:FlxSprite;
	var arrowDown:FlxSprite;

	var savePos:Array<Array<Float>> = [];

	var bg:FlxSprite;
	var text:FlxSprite;
	var arrow:FlxSprite;
	var bfDataSelect:FlxSprite;
	var noSaveText:FlxSprite;
	var deleteText:FlxSprite;

	var choiceArrowUp:FlxSprite;
	var choiceArrowDown:FlxSprite;

	var arrowGraphic:FlxGraphic;
	var otherArrowGraphic:FlxGraphic;
	var arrowIsOther:Bool = false;

	var saves:Array<FlxSprite> = [];
	var portraits:Array<FlxSprite> = [];
	var statics:Array<FlxSprite> = [];
	var completeSprites:Array<FlxSprite> = [];

	var errorCam:FlxCamera;
	var errorText:FlxText;

	var bfMissingAnims:Array<String> = [];
	var bfAtlasPrefixes:Map<String, Bool> = new Map();

	var pendingKind:String = null;
	var pendingSong:String = null;

	var completionActive:Bool = false;
	var completionClosing:Bool = false;
	var completionKind:String = 'song';
	var completionTime:Float = 0;
	var completionCam:FlxCamera;
	var completionDim:FlxSprite;
	var completionBg:FlxSprite;
	var completionHint:FlxText;
	var completionItems:Array<FlxSprite> = [];
	var completionLetters:Array<FlxText> = [];
	var completionLetterBaseY:Array<Float> = [];
	var completionLetterIndex:Array<Int> = [];
	var completionLetterRainbow:Array<Bool> = [];
	var completionConfetti:Array<FlxSprite> = [];

	override public function create():Void
	{
		super.create();

		FlxG.camera.scroll.set(-320, -220);
		FlxG.camera.zoom = 3;
		FlxG.camera.pixelPerfectRender = true;

		loadSaveData();
		consumePendingCompletion();
		loadDigitGraphics();
		reloadLives();
		reloadContinues();

		bg = new FlxSprite(0, 3);
		bg.loadGraphic(Paths.image('dataselect/dataSelect_BG'));
		add(bg);

		text = new FlxSprite(100, 203);
		text.loadGraphic(Paths.image('dataselect/dataSelectText'));
		add(text);

		savePos = [];
		for (i in 0...TOTAL_SLOTS)
		{
			var offX:Float = isSpecialSlot(i) ? otherSaveOffsetX : 0;
			var offY:Float = isSpecialSlot(i) ? otherSaveOffsetY : 0;
			savePos.push([slotStartX + i * slotSpacing + offX, slotY + offY]);
		}

		windowLeft = slotStartX - 2;
		windowRight = slotStartX + VISIBLE_SLOTS * slotSpacing - 2;

		createSaveSlots();

		updateScrollTarget();
		scrollX = scrollIndex * slotSpacing;

		createArrow();
		createBfDataSelect();

		createHuds();

		createChoiceArrows();

		updateSelection(true);
		layoutSlots();

		uiReady = true;
		reportMissingUiImages();

		#if android
		MobileControls.create();
		MobileControls.addToState(this);
		MobileControls.setEnabled(true);
		MobileControls.setVisible(true);
		#end

		FlxG.sound.playMusic(
			Paths.music('DataSelect'),
			1,
			true
		);

		if (pendingKind != null)
			startCompletion(pendingKind, pendingSong);
	}

	inline function leftPressed():Bool
	{
		return controls.UI_LEFT_P || MobileControls.leftJustPressed;
	}

	inline function rightPressed():Bool
	{
		return controls.UI_RIGHT_P || MobileControls.rightJustPressed;
	}

	inline function upPressed():Bool
	{
		return controls.UI_UP_P || MobileControls.upJustPressed;
	}

	inline function downPressed():Bool
	{
		return controls.UI_DOWN_P || MobileControls.downJustPressed;
	}

	inline function acceptPressed():Bool
	{
		return controls.ACCEPT || MobileControls.aJustPressed;
	}

	inline function backPressed():Bool
	{
		return controls.BACK || MobileControls.bJustPressed;
	}

	inline function isOtherSave(index:Int):Bool
	{
		return index == 0;
	}

	inline function isDeleteSlot(index:Int):Bool
	{
		return index == TOTAL_SLOTS - 1;
	}

	inline function isSpecialSlot(index:Int):Bool
	{
		return index == 0 || index == TOTAL_SLOTS - 1;
	}

	function portraitOffsetY():Float
	{
		return portraitY + (useLargeSaves ? portraitLargeOffsetY : 0);
	}

	function loadStyleImage(normalImage:String, largeImage:String):FlxGraphic
	{
		if (useLargeSaves)
		{
			var large:FlxGraphic = Paths.image('dataselect/' + largeImage);

			if (large != null)
				return large;

			trace('Data Select: image dataselect/' + largeImage + ' not found, using dataselect/' + normalImage);
		}

		return Paths.image('dataselect/' + normalImage);
	}

	function loadSaveData():Void
	{
		saveUsed = [for (i in 0...TOTAL_SLOTS) false];

		var stored:Array<Bool> = FlxG.save.data.dataSelectUsedSlots;
		if (stored != null)
		{
			for (i in 0...TOTAL_SLOTS)
				if (i < stored.length && stored[i] == true)
					saveUsed[i] = true;
		}

		saveUsed[0] = false;
		saveUsed[TOTAL_SLOTS - 1] = false;

		completed = [];

		var storedDone:Array<String> = FlxG.save.data.dataSelectCompleted;
		if (storedDone != null)
		{
			for (key in storedDone)
				if (completed.indexOf(key) < 0)
					completed.push(key);
		}

		slotChoice = [for (i in 0...TOTAL_SLOTS) 0];
	}

	function storeSaveData():Void
	{
		FlxG.save.data.dataSelectUsedSlots = saveUsed.copy();
		FlxG.save.flush();
	}

	function storeCompletion():Void
	{
		FlxG.save.data.dataSelectCompleted = completed.copy();
		FlxG.save.flush();
	}

	function markSlotUsed(index:Int):Void
	{
		if (index < 1 || index > SAVE_COUNT || saveUsed[index])
			return;

		saveUsed[index] = true;
		storeSaveData();
		refreshPortrait(index);

		reloadLives();
		reloadContinues();
		refreshHud(index);
	}

	static inline function completionKey(slot:Int, songId:String):String
	{
		return slot + ':' + songId;
	}

	static function rememberPlaying(slot:Int, songId:String):Void
	{
		var data:Dynamic = FlxG.save.data;

		data.dataSelectCurrentSlot = (slot >= 1 && slot <= SAVE_COUNT) ? slot : -1;
		data.dataSelectCurrentSong = songId;
		FlxG.save.flush();
	}

	@:keep
	public static function markSongCompleted(songName:String):Bool
	{
		var data:Dynamic = FlxG.save.data;

		var slot:Int = (data.dataSelectCurrentSlot != null) ? data.dataSelectCurrentSlot : -1;
		var current:String = data.dataSelectCurrentSong;
		var songId:String = Paths.formatToSongPath(songName);

		if (slot < 1 || slot > SAVE_COUNT || current != songId)
			return false;

		var list:Array<String> = (data.dataSelectCompleted != null) ? data.dataSelectCompleted : [];
		var key:String = completionKey(slot, songId);

		if (list.indexOf(key) < 0)
		{
			list.push(key);
			data.dataSelectCompleted = list;
		}

		var saveDone:Bool = list.indexOf(completionKey(slot, SONG_ID)) >= 0 && list.indexOf(completionKey(slot, SECRET_SONG_ID)) >= 0;

		data.dataSelectPendingScreen = (saveDone && songId == SECRET_SONG_ID) ? 'save' : 'song';
		data.dataSelectPendingSong = songId;
		data.dataSelectPendingSlot = slot;
		FlxG.save.flush();

		return true;
	}

	function consumePendingCompletion():Void
	{
		var data:Dynamic = FlxG.save.data;

		pendingKind = data.dataSelectPendingScreen;
		pendingSong = data.dataSelectPendingSong;

		if (pendingKind == null)
			return;

		var slot:Int = (data.dataSelectPendingSlot != null) ? data.dataSelectPendingSlot : -1;
		if (slot >= 1 && slot <= SAVE_COUNT)
			selection = slot + 1;

		Reflect.deleteField(data, 'dataSelectPendingScreen');
		Reflect.deleteField(data, 'dataSelectPendingSong');
		Reflect.deleteField(data, 'dataSelectPendingSlot');
		FlxG.save.flush();
	}

	inline function isSongDone(slot:Int, songId:String):Bool
	{
		return completed.indexOf(completionKey(slot, songId)) >= 0;
	}

	function isSlotComplete(index:Int):Bool
	{
		if (index < 1 || index > SAVE_COUNT || !saveUsed[index])
			return false;

		return isSongDone(index, SONG_ID) && isSongDone(index, SECRET_SONG_ID);
	}

	function clearSlotCompletion(index:Int):Void
	{
		var prefix:String = index + ':';

		completed = completed.filter(function(key:String):Bool
		{
			return key.indexOf(prefix) != 0;
		});

		slotChoice[index] = 0;
		storeCompletion();
	}

	function refreshPortrait(index:Int):Void
	{
		if (portraits[index] == null)
			return;

		var name:String;

		if (isSlotComplete(index))
			name = choicePortraitImages[slotChoice[index]];
		else
			name = saveUsed[index] ? usedPortraitImages[index - 1] : newPortraitImages[index - 1];

		var graphic:FlxGraphic = Paths.image('dataselect/' + name);

		if (graphic == null)
		{
			trace('Data Select: image dataselect/' + name + ' not found');
			reportMissingUiImage(name);

			if (uiReady)
				reportMissingUiImages();

			return;
		}

		portraits[index].loadGraphic(graphic);
	}

	function reportMissingUiImage(name:String):Void
	{
		if (uiMissingImages.indexOf(name) < 0)
			uiMissingImages.push(name);
	}

	function reportMissingUiImages():Void
	{
		if (uiMissingImages.length == 0)
			return;

		var previous:String = (errorText != null && errorText.text != '') ? errorText.text + '\n\n' : '';

		showError(
			previous
			+ 'Completed save images not found (images/dataselect/):\n'
			+ uiMissingImages.join(', ')
		);
	}

	function changeChoice(direction:Int):Void
	{
		var index:Int = selection - 1;

		if (!isSlotComplete(index))
			return;

		var next:Int = Std.int(Math.max(0, Math.min(choicePortraitImages.length - 1, slotChoice[index] + direction)));

		if (next == slotChoice[index])
			return;

		slotChoice[index] = next;
		refreshPortrait(index);

		FlxG.sound.play(
			Paths.sound('dataselectswitch')
		);
	}

	function reportMissingHudImage(name:String):Void
	{
		if (hudMissingImages.indexOf(name) < 0)
			hudMissingImages.push(name);
	}

	function loadHudImage(name:String):FlxGraphic
	{
		for (folder in HUD_FOLDERS)
		{
			var g:FlxGraphic = Paths.image(folder + name);

			if (g != null)
				return g;
		}

		reportMissingHudImage(name);
		trace('Data Select: HUD image "' + name + '" not found in any of these folders: ' + HUD_FOLDERS.join(', '));
		return null;
	}

	function loadDigitGraphics():Void
	{
		digitGraphics = [];
		hudMissingImages = [];

		for (d in 0...10)
			digitGraphics.push(loadHudImage(HUD_NUMBER_PREFIX + d));
	}

	function searchFile(dir:String, name:String, depth:Int):String
	{
		#if sys
		try
		{
			if (depth < 0 || !FileSystem.exists(dir) || !FileSystem.isDirectory(dir))
				return null;

			var base:String = (dir.charAt(dir.length - 1) == '/') ? dir : dir + '/';

			var direct:String = base + name;
			if (FileSystem.exists(direct) && !FileSystem.isDirectory(direct))
				return direct;

			for (entry in FileSystem.readDirectory(dir))
			{
				var path:String = base + entry;

				if (FileSystem.isDirectory(path))
				{
					var found:String = searchFile(path, name, depth - 1);
					if (found != null)
						return found;
				}
			}
		}
		catch (e:Dynamic)
		{
			trace('Data Select (searching ' + name + ' in ' + dir + '): ' + e);
		}
		#end

		return null;
	}

	function findDatFile(fileName:String, cached:String):String
	{
		#if sys
		if (cached != null && FileSystem.exists(cached))
			return cached;

		var roots:Array<String> = ['data', 'mods', 'assets', 'example_mods'];
		var cwd:String = Sys.getCwd();

		for (base in ['', cwd])
		{
			for (r in roots)
			{
				var found:String = searchFile(base + r, fileName, 6);
				if (found != null)
					return found;
			}
		}

		return searchFile(cwd, fileName, 6);
		#else
		return null;
		#end
	}

	function readDatNumber(path:String):Int
	{
		#if sys
		if (path == null)
			return -1;

		try
		{
			var content:String = File.getContent(path);
			var digits:EReg = ~/[0-9]+/;

			if (digits.match(content))
			{
				var n:Null<Int> = Std.parseInt(digits.matched(0));
				if (n != null)
					return n;
			}
		}
		catch (e:Dynamic)
		{
			trace('Data Select (reading ' + path + '): ' + e);
		}
		#end

		return -1;
	}

	function reloadLives():Void
	{
		livesPath = findDatFile(LIVES_FILE, livesPath);
		livesValue = readDatNumber(livesPath);
	}

	function reloadContinues():Void
	{
		continuesPath = findDatFile(CONTINUES_FILE, continuesPath);

		var n:Int = readDatNumber(continuesPath);
		continuesValue = (n >= 0) ? n : 0;
	}

	function makeHudSprite(?image:String, boxWidth:Int = 8, boxHeight:Int = 8, boxColor:FlxColor = FlxColor.MAGENTA):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, 0);

		if (image == null)
		{
			spr.makeGraphic(1, 1, FlxColor.TRANSPARENT);
			return spr;
		}

		var g:FlxGraphic = loadHudImage(image);

		if (g != null)
			spr.loadGraphic(g);
		else
			spr.makeGraphic(boxWidth, boxHeight, boxColor);

		return spr;
	}

	function setDigit(spr:FlxSprite, digit:Int):Void
	{
		var g:FlxGraphic = digitGraphics[digit];

		if (g != null)
			spr.loadGraphic(g);
		else
			spr.makeGraphic(6, 8, FlxColor.GRAY);
	}

	function createHud():HudSlot
	{
		var list:Array<FlxSprite> = [];

		list.push(makeHudSprite(HUD_LIFE_ICON, 8, 8, FlxColor.LIME));
		list.push(makeHudSprite(HUD_COLON, 3, 8, FlxColor.WHITE));

		for (d in 0...LIVES_DIGITS)
			list.push(makeHudSprite());

		list.push(makeHudSprite(HUD_CONT_ICON, 8, 8, FlxColor.CYAN));
		list.push(makeHudSprite());

		for (s in list)
		{
			s.visible = false;
			add(s);
		}

		return {
			sprites: list,
			relX: [for (_ in list) 0.0],
			relY: [for (_ in list) 0.0],
			shown: [for (_ in list) false]
		};
	}

	function createHuds():Void
	{
		huds = [];

		for (i in 0...TOTAL_SLOTS)
		{
			if (isSpecialSlot(i))
			{
				huds.push(null);
				continue;
			}

			huds.push(createHud());
			refreshHud(i);
		}

		if (hudMissingImages.length > 0)
		{
			var previous:String = (errorText != null && errorText.text != '') ? errorText.text + '\n\n' : '';

			showError(
				previous
				+ 'HUD images not found (searched in: ' + HUD_FOLDERS.join(', ') + '):\n'
				+ hudMissingImages.join(', ')
			);
		}
	}

	function refreshHud(index:Int):Void
	{
		var hud:HudSlot = huds[index];
		if (hud == null)
			return;

		var sp:Array<FlxSprite> = hud.sprites;

		var livesY:Float = hudLivesOffsetY;
		var contY:Float = hudLivesOffsetY + hudContinueOffsetY;

		var x:Float = 0;

		hud.relX[0] = x;
		hud.relY[0] = livesY;
		hud.shown[0] = true;
		x += sp[0].width + hudGap;

		hud.relX[1] = x;
		hud.relY[1] = livesY;
		hud.shown[1] = true;
		x += sp[1].width + hudGap;

		var livesText:String = (livesValue >= 0) ? Std.string(Std.int(Math.min(livesValue, 99))) : '';

		for (d in 0...LIVES_DIGITS)
		{
			var k:Int = 2 + d;

			if (d < livesText.length)
			{
				var digit:Int = Std.parseInt(livesText.charAt(d));
				setDigit(sp[k], digit);

				hud.relX[k] = x;
				hud.relY[k] = livesY;
				hud.shown[k] = true;
				x += sp[k].width + hudDigitGap;
			}
			else
			{
				hud.shown[k] = false;
			}
		}

		var contIcon:Int = 2 + LIVES_DIGITS;
		var cx:Float = 0;

		hud.relX[contIcon] = cx;
		hud.relY[contIcon] = contY;
		hud.shown[contIcon] = true;
		cx += sp[contIcon].width + hudGap;

		setDigit(sp[contIcon + 1], Std.int(Math.max(0, Math.min(9, continuesValue))));
		hud.relX[contIcon + 1] = cx;
		hud.relY[contIcon + 1] = contY;
		hud.shown[contIcon + 1] = true;
	}

	function createSaveSlots():Void
	{
		for (i in 0...TOTAL_SLOTS)
		{
			var x:Float = savePos[i][0];
			var y:Float = savePos[i][1];

			if (isSpecialSlot(i))
			{
				var other:FlxSprite = new FlxSprite(x, y);
				other.loadGraphic(Paths.image('dataselect/otherSave'));
				add(other);
				saves.push(other);

				portraits.push(null);
				statics.push(null);
				completeSprites.push(null);

				if (isOtherSave(i))
				{
					noSaveText = new FlxSprite(x + noSaveTextX, y + noSaveTextY);
					noSaveText.loadGraphic(Paths.image('dataselect/noSaveText'));
					add(noSaveText);
				}
				else
				{
					deleteText = new FlxSprite(x + deleteTextX, savePos[0][1] + noSaveTextY);
					deleteText.loadGraphic(Paths.image('dataselect/deleteText'));
					add(deleteText);

					createEggman();
				}

				continue;
			}

			var save:FlxSprite = new FlxSprite(x, y);
			save.loadGraphic(loadStyleImage(SAVE_IMAGE_NORMAL, SAVE_IMAGE_LARGE));
			add(save);
			saves.push(save);

			var portrait:FlxSprite = new FlxSprite(
				x + portraitX,
				y + portraitOffsetY()
			);

			portrait.visible = false;

			add(portrait);
			portraits.push(portrait);
			refreshPortrait(i);

			var staticSprite:FlxSprite = new FlxSprite(
				x + portraitX,
				y + portraitOffsetY()
			);

			staticSprite.frames = Paths.getSparrowAtlas('dataselect/dataStatic');

			if (addAtlasAnim(staticSprite, 'idle', 12, true, 'dataStatic'))
				staticSprite.animation.play('idle', true);

			staticSprite.visible = false;

			add(staticSprite);
			statics.push(staticSprite);

			var completeSprite:FlxSprite = new FlxSprite(
				x + portraitX,
				y + portraitOffsetY()
			);

			var completeGraphic:FlxGraphic = Paths.image('dataselect/' + COMPLETE_IMAGE);

			if (completeGraphic != null)
			{
				completeSprite.loadGraphic(completeGraphic);
			}
			else
			{
				completeSprite.makeGraphic(32, 32, FlxColor.YELLOW);
				reportMissingUiImage(COMPLETE_IMAGE);
			}

			completeSprite.visible = false;

			add(completeSprite);
			completeSprites.push(completeSprite);
		}
	}

	function createChoiceArrows():Void
	{
		var upGraphic:FlxGraphic = Paths.image('dataselect/' + CHOICE_ARROW_UP_IMAGE);
		var downGraphic:FlxGraphic = Paths.image('dataselect/' + CHOICE_ARROW_DOWN_IMAGE);

		choiceArrowUp = new FlxSprite(0, 0);

		if (upGraphic != null)
		{
			choiceArrowUp.loadGraphic(upGraphic);
		}
		else
		{
			choiceArrowUp.makeGraphic(9, 6, FlxColor.WHITE);
			reportMissingUiImage(CHOICE_ARROW_UP_IMAGE);
		}

		choiceArrowDown = new FlxSprite(0, 0);

		if (downGraphic != null)
		{
			choiceArrowDown.loadGraphic(downGraphic);
		}
		else if (upGraphic != null)
		{
			trace('Data Select: image dataselect/' + CHOICE_ARROW_DOWN_IMAGE + ' not found, using the up arrow flipped');
			choiceArrowDown.loadGraphic(upGraphic);
			choiceArrowDown.flipY = true;
		}
		else
		{
			choiceArrowDown.makeGraphic(9, 6, FlxColor.WHITE);
		}

		choiceArrowUp.visible = false;
		choiceArrowDown.visible = false;

		add(choiceArrowUp);
		add(choiceArrowDown);
	}

	function createEggman():Void
	{
		eggman = new FlxSprite(0, 0);

		eggman.frames = Paths.getSparrowAtlas('dataselect/eggmanDataSelect');

		addAtlasAnim(eggman, 'idle', 12, true, 'eggmanDataSelect');
		addAtlasAnim(eggman, 'eggSelect', 12, false, 'eggmanDataSelect');
		addAtlasAnim(eggman, 'eggDelete', 12, false, 'eggmanDataSelect');

		if (eggman.animation.exists('idle'))
			eggman.animation.play('idle', true);

		add(eggman);
	}

	function createArrow():Void
	{
		var index:Int = selection - 1;

		arrowGraphic = loadStyleImage(ARROW_IMAGE_NORMAL, ARROW_IMAGE_LARGE);
		otherArrowGraphic = Paths.image('dataselect/dataArrow');

		if (otherArrowGraphic == null)
		{
			trace('Data Select: image dataselect/dataArrow not found, using the normal arrow');
			otherArrowGraphic = arrowGraphic;
		}

		arrowIsOther = isSpecialSlot(index);

		arrow = new FlxSprite(
			arrowTargetX(index),
			arrowTargetY(index)
		);

		arrow.loadGraphic(arrowIsOther ? otherArrowGraphic : arrowGraphic);

		add(arrow);
	}

	function applyArrowGraphic(index:Int):Void
	{
		var wantOther:Bool = isSpecialSlot(index);

		if (wantOther == arrowIsOther)
			return;

		arrowIsOther = wantOther;
		arrow.loadGraphic(wantOther ? otherArrowGraphic : arrowGraphic);
	}

	function arrowTargetX(index:Int):Float
	{
		return slotScreenX(index) + (isSpecialSlot(index) ? otherArrowX : arrowX);
	}

	function arrowTargetY(index:Int):Float
	{
		return savePos[index][1] + (isSpecialSlot(index) ? otherArrowY : arrowY);
	}

	function bfTargetX(index:Int):Float
	{
		if (isSpecialSlot(index))
			return slotScreenX(index) + (saves[index].width - bfDataSelect.width) / 2 + bfOtherOffsetX;

		return slotScreenX(index) + bfX;
	}

	function bfTargetY(index:Int):Float
	{
		if (isSpecialSlot(index))
			return savePos[index][1] - otherSaveLift + (saves[index].height - bfDataSelect.height) / 2 + bfOtherOffsetY;

		return savePos[index][1] + bfY;
	}

	function updateBfVisibility():Void
	{
		bfDataSelect.visible = !(deleteMode || isDeleteSlot(selection - 1));
	}

	function createBfDataSelect():Void
	{
		bfDataSelect = new FlxSprite(0, 0);

		bfDataSelect.frames = Paths.getSparrowAtlas(
			'dataselect/BFDataSelect'
		);

		addBfAnim('idle', 24, true);
		addBfAnim('yeah', 12, false);

		addBfAnim('looking', 14, true);
		addBfAnim('confusedTransition', 12, false);
		addBfAnim('confused', 12, true);
		addBfAnim('lookAt', 12, false);
		addBfAnim('balanceHead', 12, true);
		addBfAnim('lookDown', 12, false);
		addBfAnim('landing', 12, false);
		addBfAnim('falling', 12, true);

		if (bfMissingAnims.length > 0)
		{
			showError(
				'BFDataSelect atlas is outdated or different!\n'
				+ 'Frames loaded: ' + bfDataSelect.frames.frames.length + '\n'
				+ 'Prefixes found: ' + [for (k in bfAtlasPrefixes.keys()) k].join(', ') + '\n'
				+ 'Missing: ' + bfMissingAnims.join(', ')
				+ inspectBfXmlFiles()
			);
		}

		bfDataSelect.animation.play('idle', true);

		add(bfDataSelect);
	}

	function inspectBfXmlFiles():String
	{
		#if sys
		var report:String = '\nXML copies on disk:';

		try
		{
			var candidates:Array<String> = [
				'assets/images/dataselect/BFDataSelect.xml',
				'assets/shared/images/dataselect/BFDataSelect.xml',
				'mods/images/dataselect/BFDataSelect.xml',
				'example_mods/images/dataselect/BFDataSelect.xml'
			];

			for (root in ['mods', 'example_mods'])
			{
				if (!FileSystem.exists(root) || !FileSystem.isDirectory(root))
					continue;

				for (dir in FileSystem.readDirectory(root))
					candidates.push(root + '/' + dir + '/images/dataselect/BFDataSelect.xml');
			}

			var found:Int = 0;

			for (path in candidates)
			{
				if (!FileSystem.exists(path))
					continue;

				found++;
				var hasNew:Bool = File.getContent(path).indexOf('looking0000') >= 0;
				report += '\n- ' + path + (hasNew ? '  [OK: has looking]' : '  [OUTDATED: no looking]');
			}

			if (found == 0)
				report += '\n(none found in the tested paths; cwd = ' + Sys.getCwd() + ')';
		}
		catch (e:Dynamic)
		{
			report += '\n(error while scanning: ' + e + ')';
		}

		return report;
		#else
		return '';
		#end
	}

	function findAtlasPrefix(spr:FlxSprite, name:String, existing:Map<String, Bool>):String
	{
		var prefix:String = null;
		var lower:String = name.toLowerCase();

		for (f in spr.frames.frames)
		{
			if (f.name == null)
				continue;

			if (f.name.length >= name.length && f.name.substr(0, name.length).toLowerCase() == lower)
			{
				prefix = f.name.substr(0, name.length);
				if (prefix == name)
					break;
			}

			var base:String = ~/[0-9]+$/.replace(f.name, '');
			existing.set(base, true);
		}

		return prefix;
	}

	function addAtlasAnim(spr:FlxSprite, name:String, fps:Int, loop:Bool, label:String):Bool
	{
		var existing:Map<String, Bool> = new Map();
		var prefix:String = findAtlasPrefix(spr, name, existing);

		if (prefix == null)
		{
			trace('Data Select: no frames for "' + name + '" in ' + label + '. Prefixes in the XML: ' + [for (k in existing.keys()) k].join(', '));
			return false;
		}

		spr.animation.addByPrefix(name, prefix, fps, loop);
		return true;
	}

	function addBfAnim(name:String, fps:Int, loop:Bool):Void
	{
		var existing:Map<String, Bool> = new Map();
		var prefix:String = findAtlasPrefix(bfDataSelect, name, existing);

		for (k in existing.keys())
			bfAtlasPrefixes.set(k, true);

		if (prefix == null)
		{
			trace('Data Select: no frames for "' + name + '". Prefixes in the XML: ' + [for (k in existing.keys()) k].join(', '));
			bfMissingAnims.push(name);
			return;
		}

		bfDataSelect.animation.addByPrefix(name, prefix, fps, loop);
	}

	function slotScreenX(index:Int):Float
	{
		return savePos[index][0] - scrollIndex * slotSpacing;
	}

	function updateScrollTarget():Bool
	{
		var index:Int = selection - 1;
		var old:Int = scrollIndex;

		var anchor:Int = Std.int(Math.max(0, Math.min(VISIBLE_SLOTS - 1, cursorAnchor)));
		var maxScroll:Int = TOTAL_SLOTS - VISIBLE_SLOTS;

		scrollIndex = Std.int(Math.max(0, Math.min(maxScroll, index - anchor)));

		return scrollIndex != old;
	}

	function scrollSlots():Void
	{
		if (scrollTween != null)
			scrollTween.cancel();

		scrollTween = FlxTween.num(
			scrollX,
			scrollIndex * slotSpacing,
			moveTime,
			{ease: FlxEase.quadOut},
			function(value:Float)
			{
				scrollX = value;
			}
		);
	}

	function layoutSlots():Void
	{
		for (i in 0...TOTAL_SLOTS)
		{
			var x:Float = savePos[i][0] - scrollX;

			saves[i].x = x;

			var saveInside:Bool = clipToWindow(saves[i]);
			saves[i].visible = saveInside;

			if (portraits[i] != null)
			{
				var selected:Bool = (i == selection - 1);
				var complete:Bool = isSlotComplete(i);

				portraits[i].x = x + portraitX;
				var portraitInside:Bool = clipToWindow(portraits[i]);
				portraits[i].visible = selected && portraitInside;

				statics[i].x = x + portraitX;
				var staticInside:Bool = clipToWindow(statics[i]);
				statics[i].visible = saveUsed[i] && !selected && !complete && staticInside;

				completeSprites[i].x = x + portraitX;
				var completeInside:Bool = clipToWindow(completeSprites[i]);
				completeSprites[i].visible = complete && !selected && completeInside;

				var hud:HudSlot = huds[i];

				if (hud != null)
				{
					var showHud:Bool = (saveUsed[i] || hudShowOnUnusedSaves) && !secretActive && (!hudOnlySelected || selected);

					for (k in 0...hud.sprites.length)
					{
						var s:FlxSprite = hud.sprites[k];

						s.x = x + bfX + hud.relX[k];
						s.y = savePos[i][1] + bfY + hud.relY[k];
						s.visible = showHud && hud.shown[k] && clipToWindow(s);
					}
				}
			}
		}

		if (noSaveText != null)
		{
			noSaveText.x = savePos[0][0] - scrollX + noSaveTextX;
			noSaveText.visible = clipToWindow(noSaveText);
		}

		if (deleteText != null)
		{
			deleteText.x = savePos[TOTAL_SLOTS - 1][0] - scrollX + deleteTextX;
			deleteText.visible = clipToWindow(deleteText);
		}

		if (eggman != null)
		{
			var last:Int = TOTAL_SLOTS - 1;

			var homeX:Float = saves[last].x + (saves[last].width - eggman.width) / 2 + eggCenterOffsetX;
			var followX:Float = (arrow != null) ? arrow.x + eggArrowOffsetX : homeX;

			eggman.x = homeX + (followX - homeX) * eggBlend;
			eggman.y = saves[last].y + (saves[last].height - eggman.height) / 2 + eggCenterOffsetY;

			if (deleteMode || eggBlend > 0)
			{
				if (eggman.clipRect != null)
					eggman.clipRect = null;

				eggman.visible = true;
			}
			else
			{
				eggman.visible = clipToWindow(eggman);
			}
		}

		updateChoiceArrows();
	}

	function updateChoiceArrows():Void
	{
		if (choiceArrowUp == null || choiceArrowDown == null)
			return;

		var index:Int = selection - 1;
		var show:Bool = isSlotComplete(index) && !deleteMode && !confirming && !secretActive && !completionActive;

		if (!show)
		{
			choiceArrowUp.visible = false;
			choiceArrowDown.visible = false;
			return;
		}

		var portrait:FlxSprite = portraits[index];
		var choice:Int = slotChoice[index];

		choiceArrowUp.x = portrait.x + (portrait.width - choiceArrowUp.width) / 2 + choiceArrowUpOffsetX;
		choiceArrowUp.y = portrait.y - choiceArrowUp.height + choiceArrowUpOffsetY;

		choiceArrowDown.x = portrait.x + (portrait.width - choiceArrowDown.width) / 2 + choiceArrowDownOffsetX;
		choiceArrowDown.y = portrait.y + portrait.height + choiceArrowDownOffsetY;

		choiceArrowUp.alpha = (choice > 0) ? 1 : choiceArrowDisabledAlpha;
		choiceArrowDown.alpha = (choice < choicePortraitImages.length - 1) ? 1 : choiceArrowDisabledAlpha;

		choiceArrowUp.visible = clipToWindow(choiceArrowUp);
		choiceArrowDown.visible = clipToWindow(choiceArrowDown);
	}

	function clipToWindow(s:FlxSprite):Bool
	{
		var left:Float = windowLeft - s.x;
		var right:Float = windowRight - s.x;

		if (left <= 0 && right >= s.frameWidth)
		{
			if (s.clipRect != null)
				s.clipRect = null;
			return true;
		}

		var clipLeft:Float = Math.max(0, left);
		var clipWidth:Float = Math.min(s.frameWidth, right) - clipLeft;

		if (clipWidth <= 0)
			return false;

		s.clipRect = new FlxRect(clipLeft, 0, clipWidth, s.frameHeight);
		return true;
	}

	function tweenY(obj:FlxSprite, y:Float):Void
	{
		FlxTween.cancelTweensOf(obj);
		FlxTween.tween(obj, {y: y}, moveTime, {ease: FlxEase.quadOut});
	}

	function updateEggFollow():Void
	{
		var target:Float = (deleteMode && !isDeleteSlot(selection - 1)) ? 1 : 0;

		if (eggBlendTween != null)
			eggBlendTween.cancel();

		eggBlendTween = FlxTween.num(
			eggBlend,
			target,
			moveTime,
			{ease: FlxEase.quadOut},
			function(value:Float)
			{
				eggBlend = value;
			}
		);
	}

	function moveCursor():Void
	{
		var index:Int = selection - 1;

		isMoving = true;

		updateEggFollow();

		if (updateScrollTarget())
			scrollSlots();

		applyArrowGraphic(index);

		updateBfVisibility();

		FlxTween.cancelTweensOf(arrow);
		FlxTween.cancelTweensOf(bfDataSelect);

		FlxTween.tween(
			arrow,
			{
				x: arrowTargetX(index),
				y: arrowTargetY(index)
			},
			moveTime,
			{
				ease: FlxEase.quadOut
			}
		);

		FlxTween.tween(
			bfDataSelect,
			{
				x: bfTargetX(index),
				y: bfTargetY(index)
			},
			moveTime,
			{
				ease: FlxEase.quadOut,
				onComplete: function(tween:FlxTween)
				{
					if (!confirming)
						isMoving = false;
				}
			}
		);

		FlxG.sound.play(
			Paths.sound('dataselectswitch')
		);
	}

	function updateSelection(first:Bool):Void
	{
		for (i in 0...TOTAL_SLOTS)
		{
			var y:Float = savePos[i][1];

			if (i == selection - 1)
				y -= isSpecialSlot(i) ? otherSaveLift : saveLift;

			if (first)
			{
				saves[i].y = y;

				if (portraits[i] != null)
				{
					portraits[i].y = y + portraitOffsetY();
					statics[i].y = y + portraitOffsetY();
					completeSprites[i].y = y + portraitOffsetY();
				}
			}
			else
			{
				tweenY(saves[i], y);

				if (portraits[i] != null)
				{
					tweenY(portraits[i], y + portraitOffsetY());
					tweenY(statics[i], y + portraitOffsetY());
					tweenY(completeSprites[i], y + portraitOffsetY());
				}
			}
		}

		if (first)
		{
			var index:Int = selection - 1;

			applyArrowGraphic(index);

			arrow.x = arrowTargetX(index);
			arrow.y = arrowTargetY(index);

			bfDataSelect.x = bfTargetX(index);
			bfDataSelect.y = bfTargetY(index);

			updateBfVisibility();
		}
	}

	function selectPrevious():Void
	{
		if (isMoving || confirming)
			return;

		var minSelection:Int = deleteMode ? 2 : 1;

		if (selection <= minSelection)
			return;

		selection--;
		moveCursor();
		updateSelection(false);
	}

	function selectNext():Void
	{
		if (isMoving || confirming)
			return;

		if (selection >= TOTAL_SLOTS)
			return;

		selection++;
		moveCursor();
		updateSelection(false);
	}

	function confirmSelection():Void
	{
		if (confirming)
			return;

		var index:Int = selection - 1;

		if (isDeleteSlot(index))
		{
			toggleDeleteMode();
			return;
		}

		if (deleteMode)
		{
			requestDelete(index);
			return;
		}

		var songId:String = SONG_ID;
		var songDifficulty:String = null;

		if (isSlotComplete(index))
		{
			songId = choiceSongs[slotChoice[index]];
			songDifficulty = choiceDifficulties[slotChoice[index]];
		}

		confirming = true;
		isMoving = true;
		doFlicker = false;

		arrow.visible = true;

		FlxG.sound.play(
			Paths.sound('confirmMenu')
		);

		bfDataSelect.animation.play('yeah', true);

		bfDataSelect.animation.finishCallback = function(name:String)
		{
			if (name == 'yeah')
			{
				markSlotUsed(index);
				startLevel(songId, songDifficulty);
			}
		};
	}

	function playEgg(name:String, ?onFinish:Void->Void):Void
	{
		eggman.animation.finishCallback = null;

		if (!eggman.animation.exists(name))
		{
			trace('Data Select: animation "' + name + '" not found in eggmanDataSelect (check the prefix in the XML)');

			showError('Missing Eggman animation: "' + name + '"');

			if (onFinish != null)
				onFinish();

			return;
		}

		eggman.animation.play(name, true);
		eggman.animation.curAnim.paused = false;

		if (onFinish != null)
		{
			eggman.animation.finishCallback = function(finished:String)
			{
				if (finished != name)
					return;

				eggman.animation.finishCallback = null;
				onFinish();
			};
		}
	}

	function cancelEggTimer():Void
	{
		if (eggTimer != null)
		{
			eggTimer.cancel();
			eggTimer = null;
		}

		if (eggman != null)
			eggman.animation.finishCallback = null;
	}

	function eggSelectCycle():Void
	{
		if (!deleteMode || deleteConfirm)
			return;

		playEgg('eggSelect', function()
		{
			if (!deleteMode || deleteConfirm)
				return;

			playEgg('idle');

			eggTimer = new FlxTimer().start(eggSelectDelay, function(_:FlxTimer)
			{
				eggTimer = null;
				eggSelectCycle();
			});
		});
	}

	function toggleDeleteMode():Void
	{
		FlxG.sound.play(
			Paths.sound('confirmMenu')
		);

		deleteMode = !deleteMode;
		deleteConfirm = false;

		cancelEggTimer();
		updateBfVisibility();
		updateEggFollow();

		if (deleteMode)
			eggSelectCycle();
		else
			playEgg('idle');
	}

	function requestDelete(index:Int):Void
	{
		if (index < 1 || index > SAVE_COUNT || !saveUsed[index])
			return;

		deleteConfirm = true;
		cancelEggTimer();

		FlxG.sound.play(
			Paths.sound('confirmMenu')
		);

		playEgg('eggDelete');
	}

	function acceptDelete():Void
	{
		var index:Int = selection - 1;

		saveUsed[index] = false;
		storeSaveData();

		clearSlotCompletion(index);
		refreshPortrait(index);

		deleteConfirm = false;

		FlxG.sound.play(
			Paths.sound('confirmMenu')
		);

		eggSelectCycle();
	}

	function cancelDelete():Void
	{
		deleteConfirm = false;
		deleteMode = false;

		cancelEggTimer();
		updateBfVisibility();
		updateEggFollow();

		FlxG.sound.play(
			Paths.sound('dataselectswitch')
		);

		playEgg('idle');
	}

	function wait(time:Float, callback:Void->Void):Void
	{
		if (time <= 0)
		{
			callback();
			return;
		}

		secretTimers.push(new FlxTimer().start(time, function(_:FlxTimer)
		{
			callback();
		}));
	}

	function playBf(name:String, ?onFinish:Void->Void):Void
	{
		bfDataSelect.animation.finishCallback = null;

		if (!bfDataSelect.animation.exists(name))
		{
			trace('Data Select: animation "' + name + '" not found in BFDataSelect (check the prefix in the XML)');

			showError('Missing BF animation: "' + name + '"');

			if (onFinish != null)
				onFinish();

			return;
		}

		bfDataSelect.animation.play(name, true);
		bfDataSelect.animation.curAnim.paused = false;

		if (onFinish != null)
		{
			bfDataSelect.animation.finishCallback = function(finished:String)
			{
				if (finished != name)
					return;

				bfDataSelect.animation.finishCallback = null;
				onFinish();
			};
		}
	}

	function checkSecretCode():Void
	{
		if (!FlxG.keys.justPressed.ANY)
			return;

		var key:Int = FlxG.keys.firstJustPressed();
		if (key == -1)
			return;

		var name:String = FlxKey.toStringMap.get(key);
		if (name == null || name.length != 1)
			return;

		var code:String = SonicFadeTransition.SECRET_CODE.toUpperCase();

		secretBuffer += name;
		if (secretBuffer.length > code.length)
			secretBuffer = secretBuffer.substr(secretBuffer.length - code.length);

		if (secretBuffer == code)
			startSecret();
	}

	function checkMobileCode():Bool
	{
		var pressed:String = null;

		if (MobileControls.rightJustPressed)
			pressed = 'right';
		else if (MobileControls.leftJustPressed)
			pressed = 'left';
		else if (MobileControls.upJustPressed)
			pressed = 'up';
		else if (MobileControls.downJustPressed)
			pressed = 'down';
		else if (MobileControls.aJustPressed)
			pressed = 'a';

		if (pressed == null)
			return false;

		if (pressed == mobileCode[mobileStep])
		{
			mobileStep++;

			if (mobileStep >= mobileCode.length)
			{
				mobileStep = 0;
				startSecret();
				return true;
			}
		}
		else
		{
			mobileStep = (pressed == mobileCode[0]) ? 1 : 0;
		}

		return false;
	}

	function checkDebugKeys():Void
	{
		if (debugOpening || confirming || secretActive)
			return;

		if (FlxG.keys.justPressed.SEVEN || FlxG.keys.justPressed.NUMPADSEVEN)
		{
			openDebugMenu();
			return;
		}

		if (!FlxG.keys.justPressed.ANY)
			return;

		var key:Int = FlxG.keys.firstJustPressed();
		if (key == -1)
			return;

		var name:String = FlxKey.toStringMap.get(key);
		if (name == null || name.length != 1)
			return;

		debugBuffer += name;
		if (debugBuffer.length > DEBUG_CODE.length)
			debugBuffer = debugBuffer.substr(debugBuffer.length - DEBUG_CODE.length);

		if (debugBuffer == DEBUG_CODE)
			openDebugMenu();
	}

	function openDebugMenu():Void
	{
		debugOpening = true;
		debugBuffer = '';

		FlxG.sound.play(Paths.sound('confirmMenu'));
		FlxG.sound.playMusic(Paths.music('freakyMenu'));
		MusicBeatState.switchState(new states.editors.SonicEditorMenu());
	}

	function startSecret():Void
	{
		secretActive = true;
		secretFadeDone = false;
		confirming = true;
		isMoving = true;
		doFlicker = false;

		SonicFadeTransition.finishCallback = onSecretFadeOutDone;
		openSubState(new SonicFadeTransition(0.5, false, true));
	}

	function onSecretFadeOutDone():Void
	{
		if (secretFadeDone)
			return;

		secretFadeDone = true;
		SonicFadeTransition.finishCallback = null;

		try
		{
			arrow.visible = false;

			secretCam = new FlxCamera();
			secretCam.bgColor = FlxColor.TRANSPARENT;
			FlxG.cameras.add(secretCam, false);

			cover = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
			cover.scrollFactor.set();
			cover.cameras = [secretCam];
			add(cover);
		}
		catch (e:Dynamic)
		{
			trace('Data Select (secret cover): ' + e);
		}

		playBf('looking');

		wait(delayReveal, revealSecret);

		wait(0.05, function()
		{
			try
			{
				if (subState != null)
					closeSubState();
			}
			catch (e:Dynamic)
			{
				trace('Data Select (closeSubState): ' + e);
			}
		});
	}

	function revealSecret():Void
	{
		try
		{
			var majinBg = Paths.image('dataselect/dataSelect_BGMajin');
			if (majinBg != null)
				bg.loadGraphic(majinBg);
			else
				trace('Data Select: image dataselect/dataSelect_BGMajin not found');
		}
		catch (e:Dynamic)
		{
			trace('Data Select (BGMajin): ' + e);
		}

		if (cover != null)
		{
			FlxTween.tween(cover, {alpha: 0}, 0.5, {
				ease: FlxEase.sineOut,
				onComplete: function(_:FlxTween)
				{
					cover.visible = false;
				}
			});
		}

		wait(delayConfused, function()
		{
			playBf('confusedTransition', function()
			{
				playBf('confused');

				wait(delayArrowDown, showArrowDown);
			});
		});
	}

	function showArrowDown():Void
	{
		var reference:FlxSprite = portraits[selection - 1];
		if (reference == null)
			reference = saves[selection - 1];

		arrowDown = new FlxSprite(
			reference.x + arrowDownX,
			reference.y + arrowDownY
		);
		var arrowDownGraphic = Paths.image('dataselect/arrow_Down');
		if (arrowDownGraphic != null)
			arrowDown.loadGraphic(arrowDownGraphic);
		else
			trace('Data Select: image dataselect/arrow_Down not found');
		arrowDown.alpha = 0;
		add(arrowDown);

		FlxTween.tween(arrowDown, {alpha: 1}, 0.5, {
			ease: FlxEase.sineOut,
			onComplete: function(_:FlxTween)
			{
				playBf('lookAt');

				wait(delayBalanceHead, function()
				{
					playBf('balanceHead');

					wait(delayLookDown, function()
					{
						playBf('lookDown', function()
						{
							playBf('landing');

							wait(delayJump, bfJumpOut);
						});
					});
				});
			}
		});
	}

	function bfJumpOut():Void
	{
		playBf('falling');

		FlxTween.tween(arrowDown, {alpha: 0}, 0.3);

		var startY:Float = bfDataSelect.y;

		FlxTween.tween(bfDataSelect, {y: startY - bfJumpHeight}, 0.25, {
			ease: FlxEase.quadOut,
			onComplete: function(_:FlxTween)
			{
				FlxTween.tween(bfDataSelect, {y: startY + bfFallDistance}, 0.7, {
					ease: FlxEase.quadIn,
					onComplete: function(_:FlxTween)
					{
						startLevel(SECRET_SONG_ID, SECRET_SONG_DIFFICULTY);
					}
				});
			}
		});
	}

	function addCompletionItem(s:FlxSprite):Void
	{
		s.cameras = [completionCam];
		add(s);
		completionItems.push(s);
	}

	function addCompletionLine(line:String, size:Int, y:Float, rainbow:Bool):Void
	{
		var probe:FlxText = new FlxText(0, 0, 0, 'M', size);
		probe.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT);
		var charWidth:Float = probe.width;
		probe.destroy();

		var startX:Float = (FlxG.width - line.length * charWidth) / 2;

		for (i in 0...line.length)
		{
			var c:String = line.charAt(i);

			if (c == ' ')
				continue;

			var letter:FlxText = new FlxText(startX + i * charWidth, y, 0, c, size);
			letter.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT);
			letter.setBorderStyle(OUTLINE, FlxColor.BLACK, 3);
			letter.alpha = 0;

			addCompletionItem(letter);
			completionLetters.push(letter);
			completionLetterBaseY.push(y);
			completionLetterIndex.push(i);
			completionLetterRainbow.push(rainbow);
		}
	}

	function songTitle(songId:String):String
	{
		if (songId == SECRET_SONG_ID)
			return 'UNCONTROLLED INFINITY';

		return 'TOO SLOW';
	}

	function startCompletion(kind:String, songId:String):Void
	{
		completionActive = true;
		completionClosing = false;
		completionKind = kind;
		completionTime = 0;

		completionCam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		completionCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(completionCam, false);

		completionDim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		completionDim.alpha = 0;
		addCompletionItem(completionDim);

		completionBg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		completionBg.alpha = 0;
		addCompletionItem(completionBg);

		if (kind == 'save')
		{
			for (i in 0...60)
			{
				var piece:FlxSprite = new FlxSprite(
					FlxG.random.float(0, FlxG.width),
					FlxG.random.float(-FlxG.height, 0)
				).makeGraphic(10, 10, FlxColor.WHITE);

				piece.color = FlxColor.fromHSB(FlxG.random.float(0, 360), 1, 1);
				piece.velocity.y = FlxG.random.float(90, 260);
				piece.velocity.x = FlxG.random.float(-30, 30);
				piece.angularVelocity = FlxG.random.float(-180, 180);

				addCompletionItem(piece);
				completionConfetti.push(piece);
			}

			addCompletionLine('SAVE COMPLETED,', 56, FlxG.height / 2 - 110, false);
			addCompletionLine("YOU'RE SO COOL!", 72, FlxG.height / 2 - 30, true);
			addCompletionLine('BOTH SONGS CLEARED', 28, FlxG.height / 2 + 80, false);
		}
		else
		{
			addCompletionLine('SONG COMPLETED', 64, FlxG.height / 2 - 70, false);
			addCompletionLine(songTitle(songId), 32, FlxG.height / 2 + 30, false);
		}

		completionHint = new FlxText(0, FlxG.height - 70, FlxG.width, 'PRESS ENTER TO CONTINUE', 24);
		completionHint.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER);
		completionHint.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
		completionHint.alpha = 0;
		addCompletionItem(completionHint);

		FlxG.sound.play(Paths.sound('confirmMenu'));
	}

	function updateCompletion(elapsed:Float):Void
	{
		completionTime += elapsed;

		if (!completionClosing)
			completionDim.alpha = Math.min(0.92, completionTime * 2);

		if (completionKind == 'save')
		{
			completionBg.color = FlxColor.fromHSB((completionTime * 70) % 360, 0.9, 1);
			completionBg.alpha = Math.min(1, completionTime) * (0.16 + 0.06 * Math.sin(completionTime * 3));
		}

		for (i in 0...completionLetters.length)
		{
			var letter:FlxText = completionLetters[i];
			var idx:Int = completionLetterIndex[i];

			letter.alpha = Math.max(0, Math.min(1, (completionTime - idx * 0.04) * 3));
			letter.y = completionLetterBaseY[i] + Math.sin(completionTime * 4 + idx * 0.5) * 8;

			if (completionLetterRainbow[i])
				letter.color = FlxColor.fromHSB((completionTime * 160 + idx * 28) % 360, 1, 1);
		}

		for (piece in completionConfetti)
		{
			if (piece.y > FlxG.height + 20)
			{
				piece.y = -20;
				piece.x = FlxG.random.float(0, FlxG.width);
			}
		}

		if (completionTime > 1.2)
			completionHint.alpha = 0.5 + 0.5 * Math.sin(completionTime * 5);

		if (completionTime > 1.2 && !completionClosing && (acceptPressed() || backPressed()))
			closeCompletion();
	}

	function closeCompletion():Void
	{
		completionClosing = true;

		FlxG.sound.play(Paths.sound('dataselectswitch'));

		FlxTween.num(
			1,
			0,
			0.4,
			{
				onComplete: function(_:FlxTween)
				{
					finishCompletion();
				}
			},
			function(value:Float)
			{
				if (completionCam != null)
					completionCam.alpha = value;
			}
		);
	}

	function finishCompletion():Void
	{
		for (s in completionItems)
		{
			if (s == null)
				continue;

			remove(s, true);
			s.destroy();
		}

		completionItems = [];
		completionLetters = [];
		completionLetterBaseY = [];
		completionLetterIndex = [];
		completionLetterRainbow = [];
		completionConfetti = [];

		if (completionCam != null)
		{
			FlxG.cameras.remove(completionCam);
			completionCam = null;
		}

		completionActive = false;
		completionClosing = false;
	}

	function loadChart(songId:String, fileId:String, errors:Array<String>):Bool
	{
		try
		{
			PlayState.SONG = Song.getChart(fileId, songId);
			if (PlayState.SONG != null)
			{
				Song.loadedSongName = songId;
				StageData.loadDirectory(PlayState.SONG);
				return true;
			}
			errors.push('Song.getChart returned null');
		}
		catch (e:Dynamic)
		{
			errors.push('Song.getChart: ' + e);
		}

		#if sys
		var paths:Array<String> = [
			Paths.json(songId + '/' + fileId),
			'example_mods/data/' + songId + '/' + fileId + '.json',
			'mods/Sonic the Hedgehog 3 (FNF Port)/data/' + songId + '/' + fileId + '.json',
			'mods/data/' + songId + '/' + fileId + '.json',
			'mods/' + songId + '/data/' + fileId + '.json'
		];

		var roots:Array<String> = ['', Sys.getCwd()];

		for (root in roots)
		{
			for (p in paths)
			{
				var full:String = root + p;
				try
				{
					if (!FileSystem.exists(full))
						continue;

					PlayState.SONG = Song.parseJSON(File.getContent(full), fileId);
					if (PlayState.SONG != null)
					{
						Song.chartPath = full;
						Song.loadedSongName = songId;
						StageData.loadDirectory(PlayState.SONG);
						return true;
					}
				}
				catch (e:Dynamic)
				{
					errors.push(full + ': ' + e);
				}
			}
		}

		errors.push('No ' + fileId + '.json file found in any of the tested paths');
		#else
		try
		{
			PlayState.SONG = Song.loadFromJson(fileId, songId);
			if (PlayState.SONG != null)
				return true;
		}
		catch (e:Dynamic)
		{
			errors.push('Song.loadFromJson: ' + e);
		}
		#end

		PlayState.SONG = null;
		return false;
	}

	function startLevel(songId:String, ?difficulty:String):Void
	{
		var errors:Array<String> = [];
		var fileId:String = songId;

		Mods.useModForFile('data/' + songId + '/');

		if (difficulty != null)
		{
			Difficulty.resetList();

			var index:Int = Difficulty.list.indexOf(difficulty);
			if (index < 0)
			{
				Difficulty.list.push(difficulty);
				index = Difficulty.list.length - 1;
			}

			PlayState.storyDifficulty = index;
			fileId = songId + Difficulty.getFilePath(index);
		}

		if (!loadChart(songId, fileId, errors))
		{
			failToStart('Could not load the chart "' + fileId + '".\n\n' + errors.join('\n'));
			return;
		}

		rememberPlaying(selection - 1, songId);

		try
		{
			if (FlxG.sound.music != null)
				FlxG.sound.music.fadeOut(0.4, 0);

			LoadingState.prepareToSong();
			LoadingState.loadAndSwitchState(new PlayState(), true);
		}
		catch (e:Dynamic)
		{
			failToStart('Error while opening PlayState:\n' + e);
		}
	}

	function failToStart(message:String):Void
	{
		trace('Data Select: ' + message);
		FlxG.log.error('Data Select: ' + message);

		bfDataSelect.animation.finishCallback = null;
		bfDataSelect.animation.play('idle', true);
		confirming = false;
		isMoving = false;
		doFlicker = true;

		showError(message);
	}

	function showError(message:String):Void
	{
		if (errorCam == null)
		{
			errorCam = new FlxCamera();
			errorCam.bgColor = FlxColor.TRANSPARENT;
			FlxG.cameras.add(errorCam, false);
		}

		if (errorText == null)
		{
			errorText = new FlxText(10, 10, FlxG.width - 20, '', 20);
			errorText.color = FlxColor.RED;
			errorText.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
			errorText.cameras = [errorCam];
			add(errorText);
		}

		errorText.text = message;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		#if android
		MobileControls.update();
		#end

		layoutSlots();

		globalTimer++;

		if (globalTimer >= 60)
			globalTimer = 0;

		if (doFlicker && globalTimer % 4 == 0)
			arrow.visible = !arrow.visible;

		if (completionActive)
		{
			updateCompletion(elapsed);
			return;
		}

		checkDebugKeys();
		if (debugOpening)
			return;

		if (!confirming && !secretActive && !deleteMode && !isDeleteSlot(selection - 1))
		{
			checkSecretCode();

			if (!secretActive && checkMobileCode())
				return;
		}

		if (isMoving || confirming)
			return;

		if (deleteConfirm)
		{
			if (leftPressed())
				acceptDelete();
			else if (rightPressed())
				cancelDelete();

			return;
		}

		if (leftPressed())
		{
			selectPrevious();
		}
		else if (rightPressed())
		{
			selectNext();
		}

		if (!isMoving && !deleteMode)
		{
			if (upPressed())
				changeChoice(-1);
			else if (downPressed())
				changeChoice(1);
		}

		if (acceptPressed())
			confirmSelection();
	}

	override public function destroy():Void
	{
		for (t in secretTimers)
			if (t != null)
				t.cancel();
		secretTimers = [];

		cancelEggTimer();

		if (scrollTween != null)
		{
			scrollTween.cancel();
			scrollTween = null;
		}

		if (eggBlendTween != null)
		{
			eggBlendTween.cancel();
			eggBlendTween = null;
		}

		if (arrow != null)
			FlxTween.cancelTweensOf(arrow);

		if (bfDataSelect != null)
			FlxTween.cancelTweensOf(bfDataSelect);

		if (completionCam != null)
		{
			FlxG.cameras.remove(completionCam);
			completionCam = null;
		}

		#if android
		if (MobileControls.isAttachedTo(this))
			MobileControls.removeFromState(this);
		#end

		super.destroy();
	}
}
