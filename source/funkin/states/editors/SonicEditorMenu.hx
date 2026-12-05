package states.editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxColor;

import backend.WeekData;
import backend.ClientPrefs;
import backend.MobileControls;

import objects.Character;

import options.LetterPath;

import states.MainMenuState;
import states.FreeplayState;
import states.editors.sonic.CameraEditorState;
import states.editors.sonic.AnimationOffsetEditorState;
import states.editors.sonic.NoteSkinEditorState;
import states.editors.sonic.ScriptBuilderEditorState;
import states.editors.sonic.TitleScreenEditorState;
import states.editors.sonic.ModPackEditorState;
import states.editors.sonic.AchievementEditorState;
import states.editors.sonic.ColorPaletteEditorState;
import states.editors.sonic.CreditsEditorState;
import states.editors.sonic.StagePhysicsEditorState;

typedef EditorEntry =
{
	var id:String;
	var en:String;
	var pt:String;
	var es:String;
	var descEn:String;
	var descPt:String;
	var descEs:String;
}

class SonicEditorMenu extends MusicBeatState
{
	static inline var VISIBLE_ROWS:Int = 4;

	static var lastSelected:Int = 0;

	var entries:Array<EditorEntry> = [];
	var selected:Int = 0;
	var firstRow:Int = 0;
	var canSelect:Bool = true;

	var labels:Array<Array<FlxSprite>> = [];
	var titleSprites:Array<FlxSprite> = [];
	var counterSprites:Array<FlxSprite> = [];
	var descSprites:Array<FlxSprite> = [];
	var dirSprites:Array<FlxSprite> = [];
	var selectedArrow:FlxSprite;
	var moreUp:FlxSprite;
	var moreDown:FlxSprite;
	var letterWidths:Map<String, Float> = new Map();

	var language:String = 'ENGLISH';

	var directories:Array<String> = [null];
	var curDirectory:Int = 0;

	var optionY:Float = 270;
	var optionSpacing:Float = 90;
	var labelX:Float = 180;
	var labelMaxWidth:Float = 900;
	var letterScale:Float = 2;
	var letterSpacing:Float = 8;

	override public function create():Void
	{
		super.create();

		FlxG.camera.bgColor = FlxColor.BLACK;

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Editors Main Menu", null);
		#end

		language = getCurrentLanguage();
		buildEntries();

		var background:FlxSprite = new FlxSprite(0, 0);
		background.loadGraphic(Paths.image('dataselect/dataSelect_BG'));
		background.antialiasing = false;
		var fit:Float = Math.max(FlxG.width / background.frameWidth, FlxG.height / background.frameHeight);
		background.scale.set(fit, fit);
		background.updateHitbox();
		background.screenCenter();
		background.scrollFactor.set();
		add(background);

		var shade:FlxSprite = new FlxSprite(0, 0);
		shade.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		shade.alpha = 0.6;
		shade.scrollFactor.set();
		add(shade);

		var title:String = tr('EDITORS', 'EDITORES', 'EDITORES');
		createTextSprites(title, titleSprites, (FlxG.width - getTextWidth(title, 3)) / 2, 125, 3);

		selectedArrow = new FlxSprite(115, optionY);
		selectedArrow.loadGraphic(Paths.image('pauseMenuEXE/selectedArrow'));
		selectedArrow.antialiasing = false;
		selectedArrow.scale.set(2, 2);
		selectedArrow.updateHitbox();
		selectedArrow.scrollFactor.set();
		add(selectedArrow);

		for (i in 0...entries.length)
			createOption(i);

		moreUp = createMoreArrow(-90);
		moreDown = createMoreArrow(90);

		#if MODS_ALLOWED
		for (folder in Mods.getModDirectories())
			directories.push(folder);

		var found:Int = directories.indexOf(Mods.currentModDirectory);
		if (found > -1)
			curDirectory = found;
		changeDirectory();
		#end

		selected = Std.int(Math.min(lastSelected, entries.length - 1));
		firstRow = Std.int(Math.max(0, Math.min(selected - VISIBLE_ROWS + 1, entries.length - VISIBLE_ROWS)));
		layoutRows();
		refreshDescription();
		refreshCounter();

		FlxG.mouse.visible = false;

		MobileControls.create();
		MobileControls.addToState(this);
		MobileControls.setEnabled(true);
		MobileControls.setVisible(true);

		FlxG.sound.playMusic(Paths.music('DataSelect'), 1, true);
	}

	function getCurrentLanguage():String
	{
		var lang:String = StringTools.trim(Std.string(ClientPrefs.data.language).toUpperCase());

		switch (lang)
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
		switch (language)
		{
			case 'PORTUGUESE':
				return pt;

			case 'ESPANOL':
				return es;

			default:
				return en;
		}
	}

	function entry(id:String, en:String, pt:String, es:String, descEn:String, descPt:String, descEs:String):EditorEntry
	{
		return {
			id: id,
			en: en,
			pt: pt,
			es: es,
			descEn: descEn,
			descPt: descPt,
			descEs: descEs
		};
	}

	function buildEntries():Void
	{
		entries = [
			entry('chart', 'CHART EDITOR', 'EDITOR DE CHARTS', 'EDITOR DE CHARTS',
				'CREATE AND EDIT SONG CHARTS AND EVENTS', 'CRIE E EDITE CHARTS E EVENTOS', 'CREA Y EDITA CHARTS Y EVENTOS'),
			entry('character', 'CHARACTER EDITOR', 'EDITOR DE PERSONAGEM', 'EDITOR DE PERSONAJE',
				'EDIT CHARACTERS ANIMATIONS OFFSETS AND ICONS', 'EDITE PERSONAGENS ANIMACOES OFFSETS E ICONES', 'EDITA PERSONAJES ANIMACIONES OFFSETS E ICONOS'),
			entry('stage', 'STAGE EDITOR', 'EDITOR DE STAGE', 'EDITOR DE ESCENARIO',
				'PLACE AND EDIT STAGE OBJECTS AND LAYERS', 'POSICIONE E EDITE OBJETOS E CAMADAS', 'COLOCA Y EDITA OBJETOS Y CAPAS'),
			entry('physics', 'STAGE PHYSICS EDITOR', 'EDITOR DE FISICA DO STAGE', 'EDITOR DE FISICA DEL ESCENARIO',
				'DRAW GROUND SLOPES LOOPS WALLS BLOCKS AND RINGS', 'DESENHE CHAO RAMPAS LOOPS PAREDES BLOCOS E RINGS', 'DIBUJA SUELO RAMPAS LOOPS PAREDES BLOQUES Y RINGS'),
			entry('camera', 'CAMERA EDITOR', 'EDITOR DE CAMERA', 'EDITOR DE CAMARA',
				'KEYFRAME CAMERA POSITION ZOOM AND ANGLE', 'KEYFRAMES DE POSICAO ZOOM E ANGULO', 'KEYFRAMES DE POSICION ZOOM Y ANGULO'),
			entry('anim', 'ANIMATION OFFSETS', 'OFFSETS DE ANIMACAO', 'OFFSETS DE ANIMACION',
				'TUNE ANIMATION OFFSETS IN REAL TIME', 'AJUSTE OFFSETS DE ANIMACAO EM TEMPO REAL', 'AJUSTA OFFSETS DE ANIMACION EN TIEMPO REAL'),
			entry('noteskin', 'NOTE SKIN EDITOR', 'EDITOR DE NOTE SKIN', 'EDITOR DE NOTE SKIN',
				'CUSTOMIZE NOTE SKINS AND STRUM VISUALS', 'PERSONALIZE NOTE SKINS E STRUMS', 'PERSONALIZA NOTE SKINS Y STRUMS'),
			entry('script', 'SCRIPT BUILDER', 'CRIADOR DE SCRIPT', 'CREADOR DE SCRIPT',
				'BUILD LUA SCRIPTS WITHOUT WRITING CODE', 'CRIE SCRIPTS LUA SEM ESCREVER CODIGO', 'CREA SCRIPTS LUA SIN ESCRIBIR CODIGO'),
			entry('title', 'TITLE SCREEN EDITOR', 'EDITOR DA TELA TITULO', 'EDITOR DE PANTALLA TITULO',
				'EDIT THE TITLE SCREEN LAYOUT AND TIMING', 'EDITE O LAYOUT E O TEMPO DA TELA TITULO', 'EDITA EL LAYOUT Y EL TIEMPO DEL TITULO'),
			entry('week', 'WEEK EDITOR', 'EDITOR DE WEEK', 'EDITOR DE WEEK',
				'CREATE AND EDIT STORY MODE WEEKS', 'CRIE E EDITE WEEKS DO MODO HISTORIA', 'CREA Y EDITA WEEKS DEL MODO HISTORIA'),
			entry('modpack', 'MOD PACK EDITOR', 'EDITOR DE MOD PACK', 'EDITOR DE MOD PACK',
				'PACKAGE YOUR MOD FOR SHARING', 'EMPACOTE SEU MOD PARA COMPARTILHAR', 'EMPAQUETA TU MOD PARA COMPARTIR'),
			entry('achievement', 'ACHIEVEMENT EDITOR', 'EDITOR DE CONQUISTAS', 'EDITOR DE LOGROS',
				'CREATE AND EDIT ACHIEVEMENTS', 'CRIE E EDITE CONQUISTAS', 'CREA Y EDITA LOGROS'),
			entry('credits', 'CREDITS EDITOR', 'EDITOR DE CREDITOS', 'EDITOR DE CREDITOS',
				'EDIT THE CREDITS LIST', 'EDITE A LISTA DE CREDITOS', 'EDITA LA LISTA DE CREDITOS'),
			entry('palette', 'COLOR PALETTE EDITOR', 'EDITOR DE PALETA', 'EDITOR DE PALETA',
				'EDIT COLOR PALETTES', 'EDITE PALETAS DE CORES', 'EDITA PALETAS DE COLORES')
		];
	}

	function entryLabel(e:EditorEntry):String
	{
		return tr(e.en, e.pt, e.es);
	}

	function entryDescription(e:EditorEntry):String
	{
		return tr(e.descEn, e.descPt, e.descEs);
	}

	function clean(text:String):String
	{
		text = text.toUpperCase();
		var out:StringBuf = new StringBuf();

		for (i in 0...text.length)
		{
			var c:Int = text.charCodeAt(i);
			if ((c >= 65 && c <= 90) || (c >= 48 && c <= 57) || c == 32 || c == 58 || c == 35 || c == 47)
				out.addChar(c);
		}

		return out.toString();
	}

	function getLetterPath(char:String):String
	{
		return LetterPath.get(char);
	}

	function getLetterWidth(char:String, scale:Float):Float
	{
		var key:String = char.toUpperCase() + '|' + scale;
		var cached:Null<Float> = letterWidths.get(key);

		if (cached != null)
			return cached;

		var letter:FlxSprite = new FlxSprite();
		letter.loadGraphic(Paths.image(getLetterPath(char)));
		letter.antialiasing = false;
		letter.scale.set(scale, scale);
		letter.updateHitbox();

		var width:Float = letter.width;
		letter.destroy();

		letterWidths.set(key, width);
		return width;
	}

	function getTextWidth(text:String, ?scale:Float = -1):Float
	{
		if (scale < 0)
			scale = letterScale;

		var total:Float = 0;
		text = clean(text);

		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);
			if (char == ' ')
				total += letterSpacing * (scale / letterScale);
			else
				total += getLetterWidth(char, scale);
		}

		return total;
	}

	function createTextSprites(text:String, target:Array<FlxSprite>, startX:Float, y:Float, ?scale:Float = -1):Void
	{
		if (scale < 0)
			scale = letterScale;

		text = clean(text);
		var offsetX:Float = startX;

		for (i in 0...text.length)
		{
			var char:String = text.charAt(i);

			if (char == ' ')
			{
				offsetX += letterSpacing * (scale / letterScale);
				continue;
			}

			var letter:FlxSprite = new FlxSprite(offsetX, y);
			letter.loadGraphic(Paths.image(getLetterPath(char)));
			letter.scale.set(scale, scale);
			letter.updateHitbox();
			letter.antialiasing = false;
			letter.scrollFactor.set();
			add(letter);
			target.push(letter);
			offsetX += letter.width;
		}
	}

	function destroyTextSprites(sprites:Array<FlxSprite>):Void
	{
		if (sprites == null)
			return;

		for (sprite in sprites)
		{
			if (sprite != null)
			{
				remove(sprite, true);
				sprite.destroy();
			}
		}
		sprites.resize(0);
	}

	function setCenteredText(target:Array<FlxSprite>, text:String, y:Float, scale:Float):Void
	{
		destroyTextSprites(target);

		var useScale:Float = scale;
		if (getTextWidth(text, useScale) > FlxG.width - 80)
			useScale = Math.max(1, Math.floor(scale / 2));

		createTextSprites(text, target, (FlxG.width - getTextWidth(text, useScale)) / 2, y, useScale);
	}

	function rowY(index:Int):Float
	{
		return optionY + (index - firstRow) * optionSpacing;
	}

	function isRowVisible(index:Int):Bool
	{
		return index >= firstRow && index < firstRow + VISIBLE_ROWS;
	}

	function createOption(index:Int):Void
	{
		var text:String = entryLabel(entries[index]);
		var scale:Float = getTextWidth(text, letterScale) > labelMaxWidth ? 1 : letterScale;
		var rowSprites:Array<FlxSprite> = [];

		createTextSprites(text, rowSprites, labelX, rowY(index), scale);
		labels[index] = rowSprites;
	}

	function createMoreArrow(angle:Float):FlxSprite
	{
		var arrow:FlxSprite = new FlxSprite(0, 0);
		arrow.loadGraphic(Paths.image('pauseMenuEXE/selectedArrow'));
		arrow.antialiasing = false;
		arrow.scale.set(2, 2);
		arrow.updateHitbox();
		arrow.angle = angle;
		arrow.scrollFactor.set();
		arrow.screenCenter(X);
		arrow.y = angle < 0 ? optionY - 55 : optionY + VISIBLE_ROWS * optionSpacing - 25;
		add(arrow);
		return arrow;
	}

	function layoutRows():Void
	{
		for (i in 0...entries.length)
		{
			var y:Float = rowY(i);
			var visibleRow:Bool = isRowVisible(i);

			for (sprite in labels[i])
			{
				sprite.y = y;
				sprite.visible = visibleRow;
			}
		}

		selectedArrow.y = rowY(selected);
		moreUp.visible = firstRow > 0;
		moreDown.visible = firstRow + VISIBLE_ROWS < entries.length;
		updateSelectionAlpha();
	}

	function updateSelectionAlpha():Void
	{
		for (i in 0...labels.length)
		{
			if (labels[i] == null)
				continue;

			var alpha:Float = i == selected ? 1 : 0.55;
			for (sprite in labels[i])
				sprite.alpha = alpha;
		}
	}

	function refreshDescription():Void
	{
		setCenteredText(descSprites, entryDescription(entries[selected]), FlxG.height - 110, 2);
	}

	function refreshCounter():Void
	{
		destroyTextSprites(counterSprites);

		var text:String = (selected + 1) + '/' + entries.length;
		createTextSprites(text, counterSprites, FlxG.width - getTextWidth(text) - 60, 125);
	}

	function changeSelection(change:Int):Void
	{
		selected = (selected + change + entries.length) % entries.length;

		if (selected < firstRow)
			firstRow = selected;
		else if (selected >= firstRow + VISIBLE_ROWS)
			firstRow = selected - VISIBLE_ROWS + 1;

		FlxG.sound.play(Paths.sound('dataselectswitch'));
		layoutRows();
		refreshDescription();
		refreshCounter();
	}

	#if MODS_ALLOWED
	function changeDirectory(change:Int = 0):Void
	{
		if (change != 0)
			FlxG.sound.play(Paths.sound('dataselectswitch'));

		curDirectory += change;

		if (curDirectory < 0)
			curDirectory = directories.length - 1;
		if (curDirectory >= directories.length)
			curDirectory = 0;

		WeekData.setDirectoryFromWeek();

		var text:String;
		if (directories[curDirectory] == null || directories[curDirectory].length < 1)
			text = tr('NO MOD DIRECTORY', 'SEM PASTA DE MOD', 'SIN CARPETA DE MOD');
		else
		{
			Mods.currentModDirectory = directories[curDirectory];
			text = 'MOD: ' + Mods.currentModDirectory;
		}

		setCenteredText(dirSprites, '< ' + text + ' >', FlxG.height - 60, 2);
	}
	#end

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		MobileControls.update();

		if (!canSelect)
			return;

		var up:Bool = FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W || MobileControls.upJustPressed;
		var down:Bool = FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S || MobileControls.downJustPressed;
		var left:Bool = FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A || MobileControls.leftJustPressed;
		var right:Bool = FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D || MobileControls.rightJustPressed;
		var confirm:Bool = FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.Z || MobileControls.aJustPressed;
		var back:Bool = FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE || MobileControls.bJustPressed;

		if (up)
			changeSelection(-1);
		else if (down)
			changeSelection(1);
		#if MODS_ALLOWED
		else if (left)
			changeDirectory(-1);
		else if (right)
			changeDirectory(1);
		#end
		else if (confirm)
			openEditor();
		else if (back)
			exitMenu();
	}

	function exitMenu():Void
	{
		if (!canSelect)
			return;

		canSelect = false;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		MobileControls.setVisible(false);
		MobileControls.setEnabled(false);
		MusicBeatState.switchState(new MainMenuState());
	}

	function openEditor():Void
	{
		if (!canSelect)
			return;

		canSelect = false;
		lastSelected = selected;
		FlxG.sound.play(Paths.sound('confirmMenu'));

		switch (entries[selected].id)
		{
			case 'chart':
				LoadingState.loadAndSwitchState(new ChartingState(), false);
			case 'character':
				LoadingState.loadAndSwitchState(new CharacterEditorState(Character.DEFAULT_CHARACTER, false));
			case 'stage':
				LoadingState.loadAndSwitchState(new StageEditorState());
			case 'physics':
				MusicBeatState.switchState(new StagePhysicsEditorState());
			case 'camera':
				MusicBeatState.switchState(new CameraEditorState());
			case 'anim':
				MusicBeatState.switchState(new AnimationOffsetEditorState());
			case 'noteskin':
				MusicBeatState.switchState(new NoteSkinEditorState());
			case 'script':
				MusicBeatState.switchState(new ScriptBuilderEditorState());
			case 'title':
				MusicBeatState.switchState(new TitleScreenEditorState());
			case 'week':
				MusicBeatState.switchState(new WeekEditorState());
			case 'modpack':
				MusicBeatState.switchState(new ModPackEditorState());
			case 'achievement':
				MusicBeatState.switchState(new AchievementEditorState());
			case 'credits':
				MusicBeatState.switchState(new CreditsEditorState());
			case 'palette':
				MusicBeatState.switchState(new ColorPaletteEditorState());
		}

		if (FlxG.sound.music != null)
			FlxG.sound.music.volume = 0;
		FreeplayState.destroyFreeplayVocals();
	}

	override public function destroy():Void
	{
		for (sprites in labels)
			destroyTextSprites(sprites);
		destroyTextSprites(titleSprites);
		destroyTextSprites(counterSprites);
		destroyTextSprites(descSprites);
		destroyTextSprites(dirSprites);

		letterWidths.clear();

		if (MobileControls.isAttachedTo(this))
			MobileControls.removeFromState(this);

		super.destroy();
	}
}
