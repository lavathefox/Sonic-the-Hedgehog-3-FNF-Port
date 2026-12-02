package states.editors;

import backend.WeekData;

import objects.Character;

import states.MainMenuState;
import states.FreeplayState;
import states.editors.sonic.CameraEditorState;
import states.editors.sonic.AnimationOffsetEditorState;
import states.editors.sonic.NoteSkinEditorState;
import states.editors.sonic.ScriptBuilderEditorState;
import states.editors.sonic.TitleScreenEditorState;
import states.editors.sonic.ModPackEditorState;

class SonicEditorMenu extends MusicBeatState
{
	static var lastSelected:Int = 0;

	var options:Array<String> = [
		'Chart Editor',
		'Character Editor',
		'Stage Editor',
		'Camera Editor',
		'Animation Offset Editor',
		'Note Skin Editor',
		'Script Builder',
		'Title Screen Editor',
		'Week Editor',
		'Mod Pack Editor'
	];

	var descriptions:Map<String, String> = [
		'Chart Editor' => 'Create and edit song charts, events and sections',
		'Character Editor' => 'Edit characters, animations, offsets and icons',
		'Stage Editor' => 'Place and edit stage objects and layers',
		'Camera Editor' => 'Open a chart and keyframe camera position, zoom and angle on a timeline',
		'Animation Offset Editor' => 'Tune animation offsets in real time',
		'Note Skin Editor' => 'Customize note skins and strum visuals',
		'Script Builder' => 'Build Lua scripts without writing code',
		'Title Screen Editor' => 'Edit the title screen layout and timing',
		'Week Editor' => 'Create and edit story mode weeks',
		'Mod Pack Editor' => 'Package your mod for sharing'
	];

	private var grpTexts:FlxTypedGroup<Alphabet>;
	private var directories:Array<String> = [null];

	private var curSelected = 0;
	private var curDirectory = 0;
	private var directoryTxt:FlxText;
	private var countTxt:FlxText;
	private var descTxt:FlxText;
	private var titleTxt:FlxText;

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Editors Main Menu", null);
		#end

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.scrollFactor.set();
		bg.color = 0xFF353535;
		add(bg);

		grpTexts = new FlxTypedGroup<Alphabet>();
		add(grpTexts);

		for (i in 0...options.length)
		{
			var leText:Alphabet = new Alphabet(90, 320, options[i], true);
			leText.isMenuItem = true;
			leText.targetY = i;
			grpTexts.add(leText);
			leText.snapToPosition();
		}

		titleTxt = new FlxText(20, 10, 0, 'EDITORS', 24);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, LEFT);
		titleTxt.scrollFactor.set();
		add(titleTxt);

		countTxt = new FlxText(0, 10, FlxG.width - 20, '', 24);
		countTxt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, RIGHT);
		countTxt.scrollFactor.set();
		add(countTxt);

		var barH:Int = #if MODS_ALLOWED 84 #else 42 #end;
		var textBG:FlxSprite = new FlxSprite(0, FlxG.height - barH).makeGraphic(FlxG.width, barH, 0xFF000000);
		textBG.alpha = 0.6;
		add(textBG);

		descTxt = new FlxText(0, textBG.y + 8, FlxG.width, '', 24);
		descTxt.setFormat(Paths.font("vcr.ttf"), 24, 0xFFD8D8F0, CENTER);
		descTxt.scrollFactor.set();
		add(descTxt);

		#if MODS_ALLOWED
		directoryTxt = new FlxText(0, textBG.y + 46, FlxG.width, '', 28);
		directoryTxt.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, CENTER);
		directoryTxt.scrollFactor.set();
		add(directoryTxt);

		for (folder in Mods.getModDirectories())
		{
			directories.push(folder);
		}

		var found:Int = directories.indexOf(Mods.currentModDirectory);
		if(found > -1) curDirectory = found;
		changeDirectory();
		#end

		curSelected = Std.int(Math.min(lastSelected, options.length - 1));
		changeSelection();

		FlxG.mouse.visible = false;
		super.create();
	}

	override function update(elapsed:Float)
	{
		if (controls.UI_UP_P)
		{
			changeSelection(-1);
		}
		if (controls.UI_DOWN_P)
		{
			changeSelection(1);
		}
		#if MODS_ALLOWED
		if(controls.UI_LEFT_P)
		{
			changeDirectory(-1);
		}
		if(controls.UI_RIGHT_P)
		{
			changeDirectory(1);
		}
		#end

		if (controls.BACK)
		{
			MusicBeatState.switchState(new MainMenuState());
		}

		if (controls.ACCEPT)
		{
			lastSelected = curSelected;
			switch(options[curSelected]) {
				case 'Chart Editor':
					LoadingState.loadAndSwitchState(new ChartingState(), false);
				case 'Character Editor':
					LoadingState.loadAndSwitchState(new CharacterEditorState(Character.DEFAULT_CHARACTER, false));
				case 'Stage Editor':
					LoadingState.loadAndSwitchState(new StageEditorState());
				case 'Camera Editor':
					MusicBeatState.switchState(new CameraEditorState());
				case 'Animation Offset Editor':
					MusicBeatState.switchState(new AnimationOffsetEditorState());
				case 'Note Skin Editor':
					MusicBeatState.switchState(new NoteSkinEditorState());
				case 'Script Builder':
					MusicBeatState.switchState(new ScriptBuilderEditorState());
				case 'Title Screen Editor':
					MusicBeatState.switchState(new TitleScreenEditorState());
				case 'Week Editor':
					MusicBeatState.switchState(new WeekEditorState());
				case 'Mod Pack Editor':
					MusicBeatState.switchState(new ModPackEditorState());
			}
			if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
			FreeplayState.destroyFreeplayVocals();
		}

		for (num => item in grpTexts.members)
		{
			item.targetY = num - curSelected;
			item.alpha = 0.6;
			if (item.targetY == 0)
				item.alpha = 1;
		}
		super.update(elapsed);
	}

	function changeSelection(change:Int = 0)
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		curSelected = FlxMath.wrap(curSelected + change, 0, options.length - 1);
		countTxt.text = (curSelected + 1) + ' / ' + options.length;

		var desc:String = descriptions.get(options[curSelected]);
		descTxt.text = desc == null ? '' : desc;
	}

	#if MODS_ALLOWED
	function changeDirectory(change:Int = 0)
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		curDirectory += change;

		if(curDirectory < 0)
			curDirectory = directories.length - 1;
		if(curDirectory >= directories.length)
			curDirectory = 0;

		WeekData.setDirectoryFromWeek();
		if(directories[curDirectory] == null || directories[curDirectory].length < 1)
			directoryTxt.text = '< No Mod Directory Loaded >';
		else
		{
			Mods.currentModDirectory = directories[curDirectory];
			directoryTxt.text = '< Loaded Mod Directory: ' + Mods.currentModDirectory + ' >';
		}
		directoryTxt.text = directoryTxt.text.toUpperCase();
	}
	#end
}
