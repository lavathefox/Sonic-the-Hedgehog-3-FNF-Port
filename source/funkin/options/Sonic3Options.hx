package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

import backend.ClientPrefs;
import backend.MusicBeatState;
import backend.MusicBeatSubstate;
import backend.Paths;
import backend.MobileControls;

import states.Sonic3TitleStateV2;

class Sonic3Options extends MusicBeatState
{
	var categorySelection:Int = 1;
	var canSelect:Bool = true;
	var isMoving:Bool = false;
	var subStateOpen:Bool = false;
	var leaving:Bool = false;

	var categories:Array<String> = [];
	var categoryIds:Array<String> = [];

	var categoryY:Float = 40;
	var categorySpacing:Float = 19;
	var categoryX:Float = 167;

	var letterScale:Float = 1;
	var letterSpacing:Float = 4;

	var cursorX:Float = 97;
	var cursorTweenTime:Float = 0.15;

	var categorySprites:Array<Array<FlxSprite>> = [];
	var letterCache:Map<String, FlxGraphic> = new Map();
	var selectedArrow:FlxSprite;
	var optionsSelect:FlxSprite;
	var background:FlxSprite;

	override public function create():Void
	{
		super.create();

		FlxG.camera.scroll.set(-320, -223);
		FlxG.camera.zoom = 3;
		FlxG.camera.pixelPerfectRender = true;

		guard('background', createBackground);
		guard('categories list', updateCategories);
		guard('options select', createOptionsSelect);
		guard('categories', createCategories);
		guard('cursor', createCursor);
		guard('cursor position', updateCategoryCursor);
		guard('mobile controls', setupMobileControls);
		guard('music', playMenuMusic);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		MobileControls.update();

		if (!canSelect || subStateOpen || isMoving || leaving)
			return;

		if (FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W || MobileControls.upJustPressed)
			changeCategory(-1);
		else if (FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S || MobileControls.downJustPressed)
			changeCategory(1);
		else if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.Z || MobileControls.aJustPressed)
			selectCategory();
		else if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE || MobileControls.bJustPressed)
			exitToTitle();
	}

	function guard(name:String, step:Void->Void):Void
	{
		try
		{
			step();
		}
		catch (error:Dynamic)
		{
			logError(name, error);
		}
	}

	function logError(name:String, error:Dynamic):Void
	{
		var message:String = 'Sonic3Options ' + name + ' failed: ' + Std.string(error) + haxe.CallStack.toString(haxe.CallStack.exceptionStack());

		trace(message);

		#if sys
		try
		{
			var output = sys.io.File.append('startup_log.txt', false);
			output.writeString(message + '\n');
			output.close();
		}
		catch (_:Dynamic) {}
		#end
	}

	function setupMobileControls():Void
	{
		MobileControls.create();
		MobileControls.addToState(this);
		MobileControls.setEnabled(true);
		MobileControls.setVisible(true);
	}

	function playMenuMusic():Void
	{
		var music = Paths.music('DataSelect');

		if (music != null)
			FlxG.sound.playMusic(music, 1, true);
	}

	function createBackground():Void
	{
		background = new FlxSprite(0, 0);

		var graphic:FlxGraphic = Paths.image('dataselect/dataSelect_BG');

		if (graphic != null)
			background.loadGraphic(graphic);
		else
			background.makeGraphic(FlxG.width, FlxG.height, 0xFF000000);

		background.antialiasing = false;
		add(background);
	}

	function getCurrentLanguage():String
	{
		var language:String = StringTools.trim(Std.string(ClientPrefs.data.language).toUpperCase());

		switch (language)
		{
			case 'PORTUGUESE', 'PORTUGUES', 'PORTUGUÊS', 'PT', 'PTBR', 'PT-BR', 'PT_BR', 'BRAZILIAN PORTUGUESE':
				return 'PORTUGUESE';

			case 'ESPANOL', 'ESPAÑOL', 'SPANISH', 'ES', 'ES-ES', 'ES_ES':
				return 'ESPANOL';

			default:
				return 'ENGLISH';
		}
	}

	function updateCategories():Void
	{
		switch (getCurrentLanguage())
		{
			case 'PORTUGUESE':
				categories = ['Preferencias', 'Jogabilidade', 'Controles', 'Graficos', 'Visuais', 'Idiomas'];

			case 'ESPANOL':
				categories = ['Preferencias', 'Jugabilidad', 'Controles', 'Graficos', 'Visuales', 'Idiomas'];

			default:
				categories = ['Preferences', 'Gameplay', 'Controls', 'Graphics', 'Visuals', 'Languages'];
		}

		categoryIds = ['preferences', 'gameplay', 'controls', 'graphics', 'visuals', 'language'];

		#if TOUCH_CONTROLS
		categories.push('Mobile Options');
		categoryIds.push('mobile');
		#end

		#if PC_OPTIONS
		categories.push('PC Options');
		categoryIds.push('pc');
		#end

		if (categorySelection < 1)
			categorySelection = 1;
		else if (categorySelection > categories.length)
			categorySelection = categories.length;
	}

	function getOptionsSelectPath():String
	{
		switch (getCurrentLanguage())
		{
			case 'PORTUGUESE':
				return 'dataselect/options/optionsPTBR_Select';

			case 'ESPANOL':
				return 'dataselect/options/optionsES_Select';

			default:
				return 'dataselect/options/options_Select';
		}
	}

	function createOptionsSelect():Void
	{
		optionsSelect = new FlxSprite(40, 180);
		applyOptionsSelectGraphic();
		add(optionsSelect);
	}

	function applyOptionsSelectGraphic():Void
	{
		if (optionsSelect == null)
			return;

		var graphic:FlxGraphic = Paths.image(getOptionsSelectPath());

		if (graphic != null)
			optionsSelect.loadGraphic(graphic);

		optionsSelect.antialiasing = false;
		optionsSelect.setPosition(40, 180);
	}

	function refreshOptionsSelect():Void
	{
		applyOptionsSelectGraphic();
	}

	function getLetterGraphic(char:String):FlxGraphic
	{
		char = char.toUpperCase();

		if (letterCache.exists(char))
			return letterCache.get(char);

		var graphic:FlxGraphic = Paths.image(LetterPath.get(char));

		letterCache.set(char, graphic);
		return graphic;
	}

	function getLetterWidth(char:String):Float
	{
		var graphic:FlxGraphic = getLetterGraphic(char);
		return graphic != null ? graphic.width * letterScale : 0;
	}

	function getCategoryWidth(text:String):Float
	{
		var total:Float = 0;

		text = text.toUpperCase();

		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);
			total += char == ' ' ? letterSpacing : getLetterWidth(char);
		}

		return total;
	}

	function createCategory(text:String, categoryIndex:Int):Void
	{
		text = text.toUpperCase();

		var offsetX:Float = -getCategoryWidth(text) / 2;
		var sprites:Array<FlxSprite> = [];
		var y:Float = categoryY + (categoryIndex - 1) * categorySpacing;

		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);

			if (char == ' ')
			{
				offsetX += letterSpacing;
				continue;
			}

			var graphic:FlxGraphic = getLetterGraphic(char);

			if (graphic == null)
				continue;

			var letter:FlxSprite = new FlxSprite(categoryX + offsetX, y);
			letter.loadGraphic(graphic);
			letter.scale.set(letterScale, letterScale);
			letter.updateHitbox();
			letter.antialiasing = false;

			add(letter);
			sprites.push(letter);

			offsetX += letter.width;
		}

		categorySprites[categoryIndex - 1] = sprites;
	}

	function createCategories():Void
	{
		categorySprites = [];

		for (i in 0...categories.length)
			createCategory(categories[i], i + 1);
	}

	function clearCategories():Void
	{
		for (category in categorySprites)
		{
			if (category == null)
				continue;

			for (letter in category)
			{
				if (letter != null)
				{
					remove(letter, true);
					letter.destroy();
				}
			}
		}

		categorySprites = [];
	}

	function refreshCategories():Void
	{
		clearCategories();
		updateCategories();
		createCategories();
		refreshOptionsSelect();
		updateCategoryCursor();
	}

	function createCursor():Void
	{
		selectedArrow = new FlxSprite(cursorX, categoryY);

		var graphic:FlxGraphic = Paths.image('pauseMenuEXE/selectedArrow');

		if (graphic != null)
			selectedArrow.loadGraphic(graphic);
		else
			selectedArrow.makeGraphic(8, 8, 0xFFFFFFFF);

		selectedArrow.scale.set(1, 1);
		selectedArrow.updateHitbox();
		selectedArrow.antialiasing = false;

		add(selectedArrow);
	}

	function updateCategoryCursor():Void
	{
		if (selectedArrow == null)
			return;

		selectedArrow.y = categoryY + (categorySelection - 1) * categorySpacing;
	}

	function changeCategory(change:Int):Void
	{
		if (isMoving || !canSelect || subStateOpen || leaving || categories.length == 0)
			return;

		categorySelection += change;

		if (categorySelection < 1)
			categorySelection = categories.length;
		else if (categorySelection > categories.length)
			categorySelection = 1;

		FlxG.sound.play(Paths.sound('dataselectswitch'));

		if (selectedArrow == null)
			return;

		var y:Float = categoryY + (categorySelection - 1) * categorySpacing;

		isMoving = true;

		FlxTween.cancelTweensOf(selectedArrow);

		FlxTween.tween(selectedArrow, {y: y}, cursorTweenTime, {
			ease: FlxEase.quadOut,
			onComplete: function(twn:FlxTween)
			{
				if (!subStateOpen)
					isMoving = false;
			}
		});
	}

	function selectCategory():Void
	{
		if (isMoving || !canSelect || subStateOpen || leaving)
			return;

		if (categorySelection < 1 || categorySelection > categoryIds.length)
			return;

		switch (categoryIds[categorySelection - 1])
		{
			case 'preferences':
				openPreferences();

			case 'gameplay':
				openGameplay();

			case 'controls':
				openControls();

			case 'graphics':
				openGraphics();

			case 'language':
				openLanguage();

			#if TOUCH_CONTROLS
			case 'mobile':
				openMobileOptions();
			#end

			#if PC_OPTIONS
			case 'pc':
				openPCOptions();
			#end

			default:
		}
	}

	function openOptionsSubState(substate:MusicBeatSubstate):Void
	{
		if (subStateOpen || substate == null)
			return;

		FlxG.sound.play(Paths.sound('confirmMenu'));

		subStateOpen = true;
		canSelect = false;
		isMoving = false;

		if (selectedArrow != null)
			FlxTween.cancelTweensOf(selectedArrow);

		hideCategories();
		openSubState(substate);
	}

	function openPreferences():Void
	{
		openOptionsSubState(new options.SonicPreferencesSubstate());
	}

	function openGameplay():Void
	{
		openOptionsSubState(new options.SonicGameplayState());
	}

	function openControls():Void
	{
		openOptionsSubState(new options.SonicControlsSubstate());
	}

	function openGraphics():Void
	{
		openOptionsSubState(new options.SonicGraphicsSubstate());
	}

	function openLanguage():Void
	{
		openOptionsSubState(new options.SonicLanguageSubstate());
	}

	#if TOUCH_CONTROLS
	function openMobileOptions():Void
	{
		openOptionsSubState(new options.SonicMobileOptionsSubstate());
	}
	#end

	#if PC_OPTIONS
	function openPCOptions():Void
	{
		openOptionsSubState(new options.pc.SonicPCOptionsSubstate());
	}
	#end

	function setCategoriesVisible(value:Bool):Void
	{
		for (category in categorySprites)
		{
			if (category == null)
				continue;

			for (letter in category)
			{
				if (letter != null)
				{
					letter.visible = value;

					if (value)
						letter.alpha = 1;
				}
			}
		}

		if (selectedArrow != null)
		{
			selectedArrow.visible = value;

			if (value)
				selectedArrow.alpha = 1;
		}

		if (optionsSelect != null)
		{
			optionsSelect.visible = value;

			if (value)
				optionsSelect.alpha = 1;
		}
	}

	function hideCategories():Void
	{
		setCategoriesVisible(false);
	}

	function showCategories():Void
	{
		setCategoriesVisible(true);

		MobileControls.setEnabled(true);
		MobileControls.setVisible(true);

		updateCategoryCursor();
	}

	override public function closeSubState():Void
	{
		super.closeSubState();

		if (!subStateOpen)
			return;

		subStateOpen = false;
		canSelect = true;
		isMoving = false;

		guard('refresh categories', refreshCategories);
		showCategories();
	}

	function exitToTitle():Void
	{
		if (subStateOpen || !canSelect || leaving)
			return;

		leaving = true;
		canSelect = false;
		isMoving = false;

		if (selectedArrow != null)
			FlxTween.cancelTweensOf(selectedArrow);

		FlxG.sound.play(Paths.sound('cancelMenu'));

		new FlxTimer().start(0.2, function(timer:FlxTimer)
		{
			MobileControls.setVisible(false);
			MobileControls.setEnabled(false);
			MusicBeatState.switchState(new Sonic3TitleStateV2());
		});
	}

	override public function destroy():Void
	{
		if (selectedArrow != null)
			FlxTween.cancelTweensOf(selectedArrow);

		if (MobileControls.isAttachedTo(this))
			MobileControls.removeFromState(this);

		letterCache.clear();
		categorySprites = [];

		super.destroy();
	}
}
