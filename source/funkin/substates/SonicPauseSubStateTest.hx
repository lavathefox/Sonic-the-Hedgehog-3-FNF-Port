package substates;

import backend.Highscore;
import backend.Song;
import backend.Mods;
import backend.MobileControls;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

import states.DataSelectState;

typedef PauseRow =
{
	var sprites:Array<FlxSprite>;
	var left:Float;
	var width:Float;
	var y:Float;
	var height:Float;
}

class SonicPauseSubStateTest extends MusicBeatSubstate
{
	public static var songName:String = null;

	static inline var DEFAULT_PAUSE_MUSIC:String = 'TooSlowPause';
	static inline var MAX_MUSIC_VOLUME:Float = 0.5;
	static inline var MUSIC_FADE_SPEED:Float = 0.25;
	static inline var NAV_HOLD_DELAY:Float = 0.5;
	static inline var NAV_HOLD_INTERVAL:Float = 0.1;
	static inline var SKIP_STEP:Float = 1000;
	static inline var SKIP_HOLD_DELAY:Float = 0.5;
	static inline var SKIP_HOLD_SPEED:Float = 45000;
	static inline var ARROW_SPEED:Float = 18;
	static inline var ARROW_COLUMN_OFFSET:Float = 122;
	static inline var ARROW_GAP:Float = 40;
	static inline var SPACE_WIDTH:Float = 16;
	static inline var DIM_ALPHA:Float = 0.7;

	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Restart Song', 'Change Difficulty', 'Quit'];
	var chartMenuItems:Array<String> = ['Leave Charting Mode', 'End Song', 'Toggle Practice Mode', 'Toggle Botplay'];
	var difficultyChoices:Array<String> = [];

	var curSelected:Int = 0;
	var returnIndex:Int = 0;
	var currentPage:Int = 1;
	var totalPages:Int = 1;

	var inDifficultyMenu:Bool = false;

	var pauseMusic:FlxSound;

	var curTime:Float = Math.max(0, Conductor.songPosition);

	var pauseBG:FlxSprite;
	var pauseBAR:FlxSprite;
	var selectedArrow:FlxSprite;

	var infoText:FlxText;
	var pageText:FlxText;
	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	var letterScale:Float = 1.9;
	var letterPath:String = 'pauseMenuEXE/letters/';
	var alternateNumberPath:String = 'pauseMenuEXE/numbers/';

	var digitScale:Float = 1.9;
	var digitSpacing:Float = 15.2;
	var numberPath:String = 'hud/numbers/';

	var optionX:Float = 510;
	var skipLabelX:Float = 410;
	var skipDigitsX:Float = 680;

	var normalY:Array<Float> = [130, 230, 310, 390];
	var chartY:Array<Float> = [70, 160, 250, 340, 430];

	var rows:Array<PauseRow> = [];
	var skipTimeDigits:Array<FlxSprite> = [];
	var skipTimeIndex:Int = -1;
	var skipTimeShown:String = '';

	var glyphCache:Map<String, FlxGraphic> = new Map();
	var digitCache:Map<String, FlxGraphic> = new Map();

	var arrowTargetX:Float = 0;
	var arrowTargetY:Float = 0;

	var holdTime:Float = 0;
	var navHold:Float = 0;
	var navTick:Float = 0;
	var cantUnpause:Float = 0.1;

	var previousMouseVisible:Bool = false;

	override function create()
	{
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		if (Difficulty.list.length < 2)
			menuItemsOG.remove('Change Difficulty');

		totalPages = PlayState.chartingMode ? 2 : 1;
		currentPage = 1;

		for (i in 0...Difficulty.list.length)
			difficultyChoices.push(Difficulty.getString(i));

		difficultyChoices.push('BACK');

		setupPage();

		MobileControls.setEnabled(true);
		MobileControls.addToState(this);
		MobileControls.setVisible(true);

		createPauseMusic();
		createPauseVisuals();
		createInformation();
		createErrorText();

		#if !mobile
		previousMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;
		#end

		regenMenu();
		snapArrow();

		super.create();
	}

	function inSong():Bool
	{
		return PlayState.instance != null;
	}

	function isPractice():Bool
	{
		return inSong() && PlayState.instance.practiceMode;
	}

	function isBotplay():Bool
	{
		return inSong() && PlayState.instance.cpuControlled;
	}

	function isSkipSelected():Bool
	{
		return !inDifficultyMenu && skipTimeIndex >= 0 && curSelected == skipTimeIndex;
	}

	function clampIndex(index:Int):Int
	{
		if (rows.length == 0)
			return 0;

		if (index < 0)
			return 0;

		if (index >= rows.length)
			return rows.length - 1;

		return index;
	}

	function setupPage():Void
	{
		curSelected = 0;

		if (currentPage == 2 && PlayState.chartingMode)
		{
			menuItems = chartMenuItems.copy();

			if (inSong() && !PlayState.instance.startingSong)
				menuItems.push('Skip Time');
		}
		else
		{
			menuItems = menuItemsOG.copy();
		}
	}

	function changePage(direction:Int):Void
	{
		if (!PlayState.chartingMode || inDifficultyMenu)
			return;

		var newPage:Int = currentPage + direction;

		if (newPage < 1)
			newPage = totalPages;

		if (newPage > totalPages)
			newPage = 1;

		if (newPage == currentPage)
			return;

		currentPage = newPage;

		setupPage();
		regenMenu();
		snapArrow();

		playScroll();
	}

	function playScroll():Void
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
	}

	function playConfirm():Void
	{
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
	}

	function playCancel():Void
	{
		FlxG.sound.play(Paths.sound('cancelMenu'));
	}

	function getPauseSongCandidates():Array<String>
	{
		var result:Array<String> = [];
		var preference:String = Paths.formatToSongPath(Std.string(ClientPrefs.data.pauseMusic));

		if (preference == 'none')
			return result;

		if (songName != null && songName.length > 0)
		{
			var formatted:String = Paths.formatToSongPath(songName);

			if (formatted == 'none')
				return result;

			result.push(songName);
			result.push(formatted);
		}

		result.push(DEFAULT_PAUSE_MUSIC);
		result.push(preference);

		return result;
	}

	function createPauseMusic():Void
	{
		for (key in getPauseSongCandidates())
		{
			var sound = Paths.returnSound('music/' + key, null, true, false);

			if (sound == null)
				continue;

			try
			{
				pauseMusic = new FlxSound();
				pauseMusic.loadEmbedded(sound, true, true);
				pauseMusic.volume = 0;

				var length:Float = pauseMusic.length;
				pauseMusic.play(false, length > 0 ? FlxG.random.int(0, Std.int(length / 2)) : 0);

				FlxG.sound.list.add(pauseMusic);
			}
			catch (error:Dynamic)
			{
				trace('Pause music failed: ' + Std.string(error));

				if (pauseMusic != null)
					pauseMusic.destroy();

				pauseMusic = null;
			}

			return;
		}
	}

	function updatePauseMusic(elapsed:Float):Void
	{
		if (pauseMusic != null && pauseMusic.volume < MAX_MUSIC_VOLUME)
			pauseMusic.volume = Math.min(MAX_MUSIC_VOLUME, pauseMusic.volume + MUSIC_FADE_SPEED * elapsed);
	}

	function loadSafe(paths:Array<String>):FlxGraphic
	{
		for (path in paths)
		{
			try
			{
				var graphic:FlxGraphic = Paths.image(path);

				if (graphic != null)
					return graphic;
			}
			catch (error:Dynamic)
			{
			}
		}

		return null;
	}

	function createPauseVisuals():Void
	{
		pauseBG = new FlxSprite(0, 0);

		var frames = Paths.getSparrowAtlas('pauseMenuEXE/exepauseBG');
		var backgroundAlpha:Float = 1;

		if (frames != null)
		{
			pauseBG.frames = frames;
			pauseBG.animation.addByPrefix('idle', 'idle', 12, true);
			pauseBG.animation.play('idle');
			pauseBG.scale.set(3.8, 3.8);
			pauseBG.updateHitbox();
		}
		else
		{
			pauseBG.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
			backgroundAlpha = 0.6;
		}

		pauseBG.antialiasing = false;
		pauseBG.scrollFactor.set();
		pauseBG.alpha = 0;
		add(pauseBG);

		FlxTween.tween(pauseBG, {alpha: backgroundAlpha}, 0.2, {ease: FlxEase.quadOut});

		pauseBAR = new FlxSprite(0, 0);

		var barGraphic:FlxGraphic = loadSafe(['pauseMenuEXE/pauseBAR']);

		if (barGraphic != null)
		{
			pauseBAR.loadGraphic(barGraphic);
			pauseBAR.scale.set(3.3, 3.3);
			pauseBAR.updateHitbox();
		}
		else
		{
			pauseBAR.makeGraphic(FlxG.width, 40, FlxColor.BLACK);
		}

		pauseBAR.antialiasing = false;
		pauseBAR.scrollFactor.set();
		pauseBAR.y = -pauseBAR.height - 10;
		add(pauseBAR);

		FlxTween.tween(pauseBAR, {y: 0}, 0.3, {ease: FlxEase.quadOut});

		selectedArrow = new FlxSprite(0, 0);

		var arrowGraphic:FlxGraphic = loadSafe(['pauseMenuEXE/selectedArrow']);

		if (arrowGraphic != null)
		{
			selectedArrow.loadGraphic(arrowGraphic);
			selectedArrow.scale.set(1.9, 1.8);
			selectedArrow.updateHitbox();
		}
		else
		{
			selectedArrow.makeGraphic(20, 20, FlxColor.WHITE);
		}

		selectedArrow.antialiasing = false;
		selectedArrow.scrollFactor.set();
		add(selectedArrow);
	}

	function makeInfoText(x:Float, width:Float, size:Int, alignment:FlxTextAlign):FlxText
	{
		var text:FlxText = new FlxText(x, 0, width, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, alignment, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 1.5;
		text.scrollFactor.set();
		add(text);
		return text;
	}

	function createInformation():Void
	{
		infoText = makeInfoText(16, FlxG.width - 340, 22, LEFT);
		pageText = makeInfoText(FlxG.width - 316, 300, 22, RIGHT);
		pageText.visible = false;
	}

	function createErrorText():Void
	{
		missingTextBG = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		missingTextBG.scale.set(FlxG.width, FlxG.height);
		missingTextBG.updateHitbox();
		missingTextBG.alpha = 0.6;
		missingTextBG.visible = false;
		missingTextBG.scrollFactor.set();
		add(missingTextBG);

		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingText.scrollFactor.set();
		missingText.visible = false;
		add(missingText);
	}

	function showError(message:String):Void
	{
		missingText.text = message;
		missingText.screenCenter(Y);
		missingText.visible = true;
		missingTextBG.visible = true;

		bringErrorToFront();
		playCancel();
	}

	function hideError():Void
	{
		missingText.visible = false;
		missingTextBG.visible = false;
	}

	function bringErrorToFront():Void
	{
		if (missingTextBG == null || missingText == null)
			return;

		remove(missingTextBG, true);
		add(missingTextBG);

		remove(missingText, true);
		add(missingText);
	}

	function getSongTitle():String
	{
		if (PlayState.SONG == null || PlayState.SONG.song == null)
			return '';

		return PlayState.SONG.song.toUpperCase();
	}

	function getDifficultyName():String
	{
		try
		{
			return Std.string(Difficulty.getString()).toUpperCase();
		}
		catch (error:Dynamic)
		{
			return '';
		}
	}

	function getSongLength():Float
	{
		var music = FlxG.sound.music;
		return music != null ? music.length : 0;
	}

	function updateInfo():Void
	{
		if (infoText == null)
			return;

		var lines:Array<String> = [];
		var title:Array<String> = [];

		if (getSongTitle() != '')
			title.push(getSongTitle());

		if (getDifficultyName() != '')
			title.push(getDifficultyName());

		if (title.length > 0)
			lines.push(title.join(' - '));

		lines.push('DEATHS: ' + PlayState.deathCounter);
		lines.push('TIME: ' + formatTime(Conductor.songPosition) + ' / ' + formatTime(getSongLength()));

		var flags:Array<String> = [];

		if (isPractice())
			flags.push('PRACTICE MODE');

		if (isBotplay())
			flags.push('BOTPLAY');

		if (PlayState.chartingMode)
			flags.push('CHARTING MODE');

		if (flags.length > 0)
			lines.push(flags.join('  |  '));

		infoText.text = lines.join('\n');
		infoText.y = FlxG.height - infoText.height - 14;

		if (pageText != null)
		{
			pageText.visible = PlayState.chartingMode && !inDifficultyMenu;
			pageText.text = '< PAGE ' + currentPage + '/' + totalPages + ' >  Q / E';
			pageText.y = FlxG.height - pageText.height - 14;
		}
	}

	function glyphPaths(char:String):Array<String>
	{
		var code:Null<Int> = char.charCodeAt(0);

		if (code == null)
			return [];

		if (code >= 65 && code <= 90)
			return [letterPath + char];

		if (code >= 48 && code <= 57)
			return [alternateNumberPath + char, numberPath + char];

		if (char == ':')
			return [alternateNumberPath + 'colon2', numberPath + 'colon3'];

		if (char == '-')
			return [numberPath + '-'];

		return [];
	}

	function digitPaths(char:String):Array<String>
	{
		var code:Null<Int> = char.charCodeAt(0);

		if (code == null)
			return [];

		if (code >= 48 && code <= 57)
			return [numberPath + char, alternateNumberPath + char];

		if (char == ':')
			return [numberPath + 'colon3', alternateNumberPath + 'colon2'];

		return [];
	}

	function getGlyph(char:String):FlxGraphic
	{
		if (glyphCache.exists(char))
			return glyphCache.get(char);

		var graphic:FlxGraphic = loadSafe(glyphPaths(char));

		glyphCache.set(char, graphic);
		return graphic;
	}

	function getDigitGraphic(char:String):FlxGraphic
	{
		if (digitCache.exists(char))
			return digitCache.get(char);

		var graphic:FlxGraphic = loadSafe(digitPaths(char));

		digitCache.set(char, graphic);
		return graphic;
	}

	function getGlyphWidth(char:String):Float
	{
		if (char == ' ')
			return SPACE_WIDTH * letterScale;

		var graphic:FlxGraphic = getGlyph(char);

		return graphic != null ? graphic.width * letterScale : SPACE_WIDTH * letterScale;
	}

	function buildText(text:String, centerX:Float, y:Float):PauseRow
	{
		text = text.toUpperCase();

		var widths:Array<Float> = [];
		var totalWidth:Float = 0;

		for (i in 0...text.length)
		{
			var width:Float = getGlyphWidth(text.charAt(i));
			widths.push(width);
			totalWidth += width;
		}

		var left:Float = centerX - totalWidth / 2;
		var offsetX:Float = left;
		var height:Float = 0;
		var sprites:Array<FlxSprite> = [];

		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);

			if (char != ' ')
			{
				var graphic:FlxGraphic = getGlyph(char);

				if (graphic != null)
				{
					var letter:FlxSprite = new FlxSprite(offsetX, y);
					letter.loadGraphic(graphic);
					letter.scale.set(letterScale, letterScale);
					letter.updateHitbox();
					letter.antialiasing = false;
					letter.scrollFactor.set();

					add(letter);
					sprites.push(letter);

					if (letter.height > height)
						height = letter.height;
				}
			}

			offsetX += widths[i];
		}

		return {
			sprites: sprites,
			left: left,
			width: totalWidth,
			y: y,
			height: height > 0 ? height : 32
		};
	}

	function buildDigits(value:String, x:Float, y:Float, target:Array<FlxSprite>):Void
	{
		clearSprites(target);

		var startX:Float = x - (value.length * digitSpacing) / 2;

		for (i in 0...value.length)
		{
			var graphic:FlxGraphic = getDigitGraphic(value.charAt(i));

			if (graphic == null)
				continue;

			var digit:FlxSprite = new FlxSprite(startX + i * digitSpacing, y);
			digit.loadGraphic(graphic);
			digit.scale.set(digitScale, digitScale);
			digit.updateHitbox();
			digit.antialiasing = false;
			digit.scrollFactor.set();

			add(digit);
			target.push(digit);
		}
	}

	function clearSprites(array:Array<FlxSprite>):Void
	{
		while (array.length > 0)
		{
			var sprite:FlxSprite = array.pop();

			if (sprite != null)
			{
				remove(sprite, true);
				sprite.destroy();
			}
		}
	}

	function clearRows():Void
	{
		for (row in rows)
			clearSprites(row.sprites);

		rows = [];

		clearSprites(skipTimeDigits);

		skipTimeIndex = -1;
		skipTimeShown = '';
	}

	function formatTime(time:Float):String
	{
		if (Math.isNaN(time) || time < 0)
			time = 0;

		var totalSeconds:Int = Math.floor(time / 1000);
		var minutes:Int = Math.floor(totalSeconds / 60);
		var seconds:Int = totalSeconds % 60;

		return (minutes < 10 ? '0' : '') + minutes + ':' + (seconds < 10 ? '0' : '') + seconds;
	}

	function getNormalLabel(option:String):String
	{
		switch (option)
		{
			case 'Restart Song':
				return 'RESTART';

			default:
				return option.toUpperCase();
		}
	}

	function getChartLabel(option:String):String
	{
		switch (option)
		{
			case 'Leave Charting Mode':
				return 'LEAVING CHARTING MODE';

			case 'Toggle Practice Mode':
				return isPractice() ? 'PRACTICE MODE ON' : 'TOGGLE PRACTICE MODE';

			case 'Toggle Botplay':
				return isBotplay() ? 'BOTPLAY ON' : 'TOGGLE BOTPLAY';

			default:
				return option.toUpperCase();
		}
	}

	function getLabel(option:String):String
	{
		if (inDifficultyMenu)
			return option.toUpperCase();

		if (currentPage == 2)
			return getChartLabel(option);

		return getNormalLabel(option);
	}

	function getRowY(index:Int, count:Int):Float
	{
		var table:Array<Float> = (currentPage == 2 && !inDifficultyMenu) ? chartY : normalY;

		if (count <= table.length)
			return table[index];

		var top:Float = table[0];
		var bottom:Float = FlxG.height - 120;

		return top + index * ((bottom - top) / (count - 1));
	}

	function buildSkipTimeRow(y:Float):PauseRow
	{
		var row:PauseRow = buildText('SKIP TIME', skipLabelX, y);

		skipTimeShown = formatTime(curTime);
		buildDigits(skipTimeShown, skipDigitsX, y + 3, skipTimeDigits);

		var digitsWidth:Float = skipTimeShown.length * digitSpacing;
		var digitsLeft:Float = skipDigitsX - digitsWidth / 2;
		var left:Float = Math.min(row.left, digitsLeft);
		var right:Float = Math.max(row.left + row.width, digitsLeft + digitsWidth);

		row.left = left;
		row.width = right - left;

		return row;
	}

	function regenMenu():Void
	{
		clearRows();

		var count:Int = menuItems.length;

		for (i in 0...count)
		{
			var y:Float = getRowY(i, count);

			if (menuItems[i] == 'Skip Time' && !inDifficultyMenu)
			{
				skipTimeIndex = i;
				rows.push(buildSkipTimeRow(y));
			}
			else
			{
				rows.push(buildText(getLabel(menuItems[i]), optionX, y));
			}
		}

		curSelected = clampIndex(curSelected);

		applyRowStyles();
		updateArrowTarget();
		updateInfo();
		bringErrorToFront();
	}

	function applyRowStyles():Void
	{
		for (i in 0...rows.length)
		{
			var alpha:Float = i == curSelected ? 1 : DIM_ALPHA;

			for (sprite in rows[i].sprites)
				sprite.alpha = alpha;

			if (i == skipTimeIndex)
			{
				for (sprite in skipTimeDigits)
					sprite.alpha = alpha;
			}
		}
	}

	function updateArrowTarget():Void
	{
		if (selectedArrow == null || rows.length == 0)
			return;

		var row:PauseRow = rows[clampIndex(curSelected)];
		var defaultX:Float = optionX - selectedArrow.width - ARROW_COLUMN_OFFSET;

		arrowTargetX = Math.min(defaultX, row.left - selectedArrow.width - ARROW_GAP);
		arrowTargetY = row.y + (row.height - selectedArrow.height) / 2;
	}

	function snapArrow():Void
	{
		if (selectedArrow == null)
			return;

		updateArrowTarget();

		selectedArrow.x = arrowTargetX;
		selectedArrow.y = arrowTargetY;
	}

	function updateArrow(elapsed:Float):Void
	{
		if (selectedArrow == null)
			return;

		var ratio:Float = FlxMath.bound(elapsed * ARROW_SPEED, 0, 1);

		selectedArrow.x = FlxMath.lerp(selectedArrow.x, arrowTargetX, ratio);
		selectedArrow.y = FlxMath.lerp(selectedArrow.y, arrowTargetY, ratio);
	}

	function setSelection(index:Int, ?silent:Bool = false):Void
	{
		if (rows.length == 0)
			return;

		curSelected = clampIndex(index);

		if (isSkipSelected())
		{
			curTime = Math.max(0, Conductor.songPosition);
			refreshSkipTime();
		}

		applyRowStyles();
		updateArrowTarget();

		if (!silent)
			playScroll();
	}

	function changeSelection(change:Int = 0):Void
	{
		if (rows.length == 0)
			return;

		var next:Int = curSelected + change;

		if (next < 0)
			next = rows.length - 1;

		if (next >= rows.length)
			next = 0;

		setSelection(next);
	}

	function refreshSkipTime():Void
	{
		if (skipTimeIndex < 0 || skipTimeIndex >= rows.length)
			return;

		var text:String = formatTime(curTime);

		if (text == skipTimeShown)
			return;

		skipTimeShown = text;

		buildDigits(text, skipDigitsX, rows[skipTimeIndex].y + 3, skipTimeDigits);
		applyRowStyles();
	}

	function changeSkipTime(amount:Float):Void
	{
		curTime += amount;

		if (curTime < 0)
			curTime = 0;

		var songLength:Float = getSongLength();

		if (songLength > 0 && curTime > songLength)
			curTime = songLength;

		refreshSkipTime();
	}

	function wrapSkipTime():Void
	{
		var songLength:Float = getSongLength();

		if (songLength <= 0)
		{
			curTime = Math.max(0, curTime);
			return;
		}

		if (curTime >= songLength)
			curTime -= songLength;
		else if (curTime < 0)
			curTime += songLength;

		curTime = FlxMath.bound(curTime, 0, songLength);
	}

	function openDifficultyMenu():Void
	{
		returnIndex = curSelected;
		inDifficultyMenu = true;
		menuItems = difficultyChoices;

		curSelected = Std.int(FlxMath.bound(PlayState.storyDifficulty, 0, difficultyChoices.length - 2));

		regenMenu();
		snapArrow();
		playConfirm();
	}

	function leaveDifficultyMenu():Void
	{
		inDifficultyMenu = false;
		currentPage = 1;

		setupPage();

		curSelected = Std.int(FlxMath.bound(returnIndex, 0, menuItems.length - 1));

		regenMenu();
		snapArrow();
	}

	function chooseDifficulty():Void
	{
		if (PlayState.SONG == null || PlayState.SONG.song == null)
			return;

		var previousSong = PlayState.SONG;
		var songLowercase:String = Paths.formatToSongPath(PlayState.SONG.song);
		var chart:String = Highscore.formatSong(songLowercase, curSelected);

		try
		{
			var loaded = Song.loadFromJson(chart, songLowercase);

			if (loaded == null)
				throw new haxe.Exception('Chart not found: ' + chart);

			PlayState.storyDifficulty = curSelected;

			MusicBeatState.resetState();

			if (FlxG.sound.music != null)
				FlxG.sound.music.volume = 0;

			PlayState.changedDifficulty = true;
			PlayState.chartingMode = false;
		}
		catch (e:haxe.Exception)
		{
			PlayState.SONG = previousSong;

			trace('ERROR! ${e.message}');

			var errorStr:String = e.message;

			if (errorStr.startsWith('[lime.utils.Assets] ERROR:'))
			{
				var start:Int = errorStr.indexOf(songLowercase);
				errorStr = 'Missing file: ' + (start >= 0 ? errorStr.substring(start, errorStr.length - 1) : errorStr);
			}
			else
				errorStr += '\n\n' + e.stack;

			showError('ERROR WHILE LOADING CHART:\n' + errorStr);
		}
	}

	function goBack():Void
	{
		if (inDifficultyMenu)
		{
			leaveDifficultyMenu();
			playCancel();
		}
		else
		{
			close();
		}
	}

	function acceptSelection():Void
	{
		if (menuItems.length == 0 || curSelected < 0 || curSelected >= menuItems.length)
			return;

		if (inDifficultyMenu)
		{
			if (curSelected >= difficultyChoices.length - 1)
			{
				leaveDifficultyMenu();
				playCancel();
				return;
			}

			playConfirm();
			chooseDifficulty();
			return;
		}

		switch (menuItems[curSelected])
		{
			case 'Resume':
				close();

			case 'Restart Song':
				restartSong(false);

			case 'Change Difficulty':
				openDifficultyMenu();

			case 'Quit':
				exitToDataSelect();

			case 'Leave Charting Mode':
				PlayState.chartingMode = false;
				close();

			case 'End Song':
				if (!inSong())
					return;

				close();

				PlayState.instance.notes.clear();
				PlayState.instance.unspawnNotes = [];

				PlayState.instance.finishSong(true);

			case 'Toggle Practice Mode':
				if (!inSong())
					return;

				PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
				PlayState.changedDifficulty = true;

				playConfirm();
				regenMenu();

			case 'Toggle Botplay':
				if (!inSong())
					return;

				PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
				PlayState.changedDifficulty = true;

				playConfirm();
				regenMenu();

			case 'Skip Time':
				applySkipTime();
		}
	}

	function applySkipTime():Void
	{
		if (!inSong())
			return;

		if (curTime < Conductor.songPosition)
		{
			PlayState.startOnTime = curTime;

			restartSong(true);
		}
		else
		{
			if (curTime != Conductor.songPosition)
			{
				PlayState.instance.clearNotesBefore(curTime);
				PlayState.instance.setSongTime(curTime);
			}

			close();
		}
	}

	function exitToDataSelect():Void
	{
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;

		if (inSong())
			PlayState.instance.canResync = false;

		Mods.loadTopMod();

		PlayState.changedDifficulty = false;
		PlayState.chartingMode = false;

		MusicBeatState.switchState(new DataSelectState());

		FlxG.camera.followLerp = 0;
	}

	public static function restartSong(noTrans:Bool = false):Void
	{
		if (PlayState.instance == null)
			return;

		PlayState.instance.paused = true;

		if (FlxG.sound.music != null)
			FlxG.sound.music.volume = 0;

		if (PlayState.instance.vocals != null)
			PlayState.instance.vocals.volume = 0;

		if (noTrans)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
		}

		MusicBeatState.resetState();
	}

	function reloadAll():Void
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;

		PlayState.nextReloadAll = true;

		MusicBeatState.resetState();
	}

	function updatePageInput():Bool
	{
		var left:Bool = FlxG.keys.justPressed.Q;
		var right:Bool = FlxG.keys.justPressed.E;

		if (!isSkipSelected())
		{
			left = left || controls.UI_LEFT_P || MobileControls.leftJustPressed;
			right = right || controls.UI_RIGHT_P || MobileControls.rightJustPressed;
		}

		if (left)
		{
			changePage(-1);
			return true;
		}

		if (right)
		{
			changePage(1);
			return true;
		}

		return false;
	}

	function updateNavigation(elapsed:Float):Void
	{
		if (controls.UI_UP_P || MobileControls.upJustPressed)
		{
			changeSelection(-1);
			navHold = 0;
			navTick = 0;
		}
		else if (controls.UI_DOWN_P || MobileControls.downJustPressed)
		{
			changeSelection(1);
			navHold = 0;
			navTick = 0;
		}
		else if (controls.UI_UP || controls.UI_DOWN)
		{
			navHold += elapsed;

			if (navHold > NAV_HOLD_DELAY)
			{
				navTick += elapsed;

				var direction:Int = controls.UI_UP ? -1 : 1;

				while (navTick >= NAV_HOLD_INTERVAL)
				{
					navTick -= NAV_HOLD_INTERVAL;
					changeSelection(direction);
				}
			}
		}
		else
		{
			navHold = 0;
			navTick = 0;
		}
	}

	function updateSkipTimeInput(elapsed:Float):Void
	{
		var left:Bool = controls.UI_LEFT_P || MobileControls.leftJustPressed;
		var right:Bool = controls.UI_RIGHT_P || MobileControls.rightJustPressed;

		if (left || right)
		{
			playScroll();
			changeSkipTime(left ? -SKIP_STEP : SKIP_STEP);
			holdTime = 0;
		}
		else if (controls.UI_LEFT || controls.UI_RIGHT)
		{
			holdTime += elapsed;

			if (holdTime > SKIP_HOLD_DELAY)
			{
				curTime += SKIP_HOLD_SPEED * elapsed * (controls.UI_LEFT ? -1 : 1);

				wrapSkipTime();
				refreshSkipTime();
			}
		}
		else
		{
			holdTime = 0;
		}
	}

	#if !mobile
	function getMouseRow():Int
	{
		var point:FlxPoint = FlxG.mouse.getScreenPosition(cameras[0]);
		var mouseX:Float = point.x;
		var mouseY:Float = point.y;

		point.put();

		for (i in 0...rows.length)
		{
			var row:PauseRow = rows[i];

			if (mouseX >= row.left - 40 && mouseX <= row.left + row.width + 40 && mouseY >= row.y - 10 && mouseY <= row.y + row.height + 10)
				return i;
		}

		return -1;
	}

	function updateMouse():Void
	{
		if (FlxG.mouse.wheel != 0)
		{
			changeSelection(-FlxG.mouse.wheel);
			return;
		}

		if (!FlxG.mouse.justMoved && !FlxG.mouse.justPressed)
			return;

		var hovered:Int = getMouseRow();

		if (hovered < 0)
			return;

		if (hovered != curSelected)
			setSelection(hovered);

		if (FlxG.mouse.justPressed)
			acceptSelection();
	}
	#end

	function canAccept():Bool
	{
		if (!(controls.ACCEPT || MobileControls.aJustPressed))
			return false;

		return cantUnpause <= 0 || !controls.controllerMode || MobileControls.aJustPressed;
	}

	override function update(elapsed:Float):Void
	{
		cantUnpause -= elapsed;

		updatePauseMusic(elapsed);

		MobileControls.update();

		super.update(elapsed);

		updateArrow(elapsed);

		if (missingTextBG != null && missingTextBG.visible)
		{
			if (controls.ACCEPT || controls.BACK || MobileControls.aJustPressed || MobileControls.bJustPressed)
				hideError();

			return;
		}

		if (controls.BACK || MobileControls.bJustPressed)
		{
			goBack();
			return;
		}

		if (FlxG.keys.justPressed.F5)
		{
			reloadAll();
			return;
		}

		if (!inDifficultyMenu && PlayState.chartingMode && updatePageInput())
			return;

		updateNavigation(elapsed);

		if (isSkipSelected())
			updateSkipTimeInput(elapsed);

		#if !mobile
		updateMouse();
		#end

		if (canAccept())
			acceptSelection();
	}

	override function destroy():Void
	{
		if (pauseBG != null)
			FlxTween.cancelTweensOf(pauseBG);

		if (pauseBAR != null)
			FlxTween.cancelTweensOf(pauseBAR);

		if (PlayState.instance != null)
		{
			MobileControls.addToState(PlayState.instance);
			MobileControls.setVisible(true);
		}

		if (pauseMusic != null)
		{
			FlxG.sound.list.remove(pauseMusic, true);
			pauseMusic.destroy();
			pauseMusic = null;
		}

		#if !mobile
		FlxG.mouse.visible = previousMouseVisible;
		#end

		clearRows();

		glyphCache.clear();
		digitCache.clear();

		super.destroy();
	}
}
