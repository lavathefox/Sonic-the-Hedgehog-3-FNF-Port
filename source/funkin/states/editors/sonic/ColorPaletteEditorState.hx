package states.editors.sonic;

class ColorPaletteEditorState extends SonicEditorBase
{
	var swatches:FlxTypedGroup<FlxSprite>;

	override function setup()
	{
		editorName = 'Color Palette Editor';
		fileName = 'palette.json';
		listMode = true;
		listKey = 'colors';
		nameKey = 'name';
		fields = [
			fStr('name', 'Color Name', 'color'),
			fInt('r', 'Red', 255, 0, 255),
			fInt('g', 'Green', 255, 0, 255),
			fInt('b', 'Blue', 255, 0, 255),
			fInt('a', 'Alpha', 255, 0, 255)
		];
		extraButtons.push({label: 'Export Hex', cb: exportHex});
	}

	function hexOf(e:Dynamic):String
	{
		return FlxColor.fromRGB(Std.int(e.r), Std.int(e.g), Std.int(e.b), Std.int(e.a)).toHexString(false, false);
	}

	override function summary():String
	{
		var lines:Array<String> = [];
		for (i in 0...entries.length)
		{
			var e:Dynamic = entries[i];
			lines.push((i == curEntry ? '> ' : '  ') + e.name + '  #' + hexOf(e));
		}
		return lines.join('\n');
	}

	override function createPreview()
	{
		swatches = new FlxTypedGroup<FlxSprite>();
		add(swatches);
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (swatches == null) return;
		clearGroup(swatches);
		for (i in 0...entries.length)
		{
			var e:Dynamic = entries[i];
			var sx:Float = previewX + 300 + (i % 8) * 60;
			var sy:Float = previewY + 20 + Std.int(i / 8) * 60;
			if (sy > previewY + previewH - 60) break;
			swatches.add(new FlxSprite(sx, sy).makeGraphic(52, 52, i == curEntry ? FlxColor.WHITE : 0xFF444444));
			var c:FlxSprite = new FlxSprite(sx + 3, sy + 3).makeGraphic(46, 46, FlxColor.fromRGB(Std.int(e.r), Std.int(e.g), Std.int(e.b), Std.int(e.a)));
			swatches.add(c);
		}
	}

	function exportHex()
	{
		var lines:Array<String> = [];
		for (e in entries)
		{
			var d:Dynamic = e;
			lines.push(d.name + '=' + hexOf(d));
		}
		saveText('palette.txt', lines.join('\n'));
	}
}
