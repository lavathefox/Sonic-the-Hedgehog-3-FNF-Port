package states.editors.sonic;

class NoteSkinEditorState extends SonicEditorBase
{
	var notes:FlxTypedGroup<FlxSprite>;
	var dirs:Array<String> = ['left', 'down', 'up', 'right'];

	override function setup()
	{
		editorName = 'Note Skin Editor';
		fileName = 'noteSkin.json';
		fields = [
			fStr('texture', 'Texture', 'noteSkin/NOTE_assets'),
			fStr('splash', 'Splash', 'noteSplashes/noteSplashes'),
			fFloat('scale', 'Note Scale', 0.7, 0.1, 5, 0.05),
			fBool('antialiasing', 'Antialiasing', true),
			fStr('leftColor', 'Left Fill', 'C24B99'),
			fStr('leftOutline', 'Left Outline', '3C1F56'),
			fStr('downColor', 'Down Fill', '00FFFF'),
			fStr('downOutline', 'Down Outline', '1542B7'),
			fStr('upColor', 'Up Fill', '12FA05'),
			fStr('upOutline', 'Up Outline', '0A4447'),
			fStr('rightColor', 'Right Fill', 'F9393F'),
			fStr('rightOutline', 'Right Outline', '651038')
		];
	}

	override function createPreview()
	{
		notes = new FlxTypedGroup<FlxSprite>();
		add(notes);
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (notes == null) return;
		clearGroup(notes);
		var size:Int = Std.int(Math.max(16, 112 * num('scale')));
		for (i in 0...dirs.length)
		{
			var sx:Float = previewX + 60 + i * (size + 40);
			var sy:Float = previewY + 320;
			notes.add(new FlxSprite(sx, sy).makeGraphic(size, size, parseColor(str(dirs[i] + 'Outline'))));
			var inner:Int = Std.int(size * 0.7);
			var off:Float = (size - inner) / 2;
			notes.add(new FlxSprite(sx + off, sy + off).makeGraphic(inner, inner, parseColor(str(dirs[i] + 'Color'))));
		}
	}
}
