package states.editors.sonic;

class TitleScreenEditorState extends SonicEditorBase
{
	var frame:FlxSprite;
	var markers:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var names:Array<String> = ['TITLE', 'START', 'GF'];
	var colors:Array<Int> = [0xFFFFD800, 0xFF00C8FF, 0xFFFF4060];

	override function setup()
	{
		editorName = 'Title Screen Editor';
		fileName = 'gfDanceTitle.json';
		showSummary = false;
		fields = [
			fInt('titlex', 'Title X', -150, -2000, 2000),
			fInt('titley', 'Title Y', -100, -2000, 2000),
			fInt('startx', 'Start X', 100, -2000, 2000),
			fInt('starty', 'Start Y', 576, -2000, 2000),
			fInt('gfx', 'GF X', 512, -2000, 2000),
			fInt('gfy', 'GF Y', 40, -2000, 2000),
			fStr('backgroundSprite', 'Background Sprite', ''),
			fFloat('bpm', 'BPM', 102, 1, 999, 1)
		];
	}

	override function createPreview()
	{
		frame = new FlxSprite(previewX + 20, previewY + 20).makeGraphic(640, 360, 0xFF000000);
		add(frame);
		for (i in 0...3)
		{
			var m:FlxSprite = new FlxSprite().makeGraphic(60, 24, colors[i]);
			markers.push(m);
			add(m);
			var t:FlxText = new FlxText(0, 0, 0, names[i], 12);
			t.color = FlxColor.BLACK;
			labels.push(t);
			add(t);
		}
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (frame == null) return;
		var keys:Array<Array<String>> = [['titlex', 'titley'], ['startx', 'starty'], ['gfx', 'gfy']];
		for (i in 0...3)
		{
			markers[i].setPosition(frame.x + num(keys[i][0]) * 0.5, frame.y + num(keys[i][1]) * 0.5);
			labels[i].setPosition(markers[i].x + 4, markers[i].y + 4);
		}
	}
}
