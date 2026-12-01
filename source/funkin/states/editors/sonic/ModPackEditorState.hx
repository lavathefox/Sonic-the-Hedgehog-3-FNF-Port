package states.editors.sonic;

import haxe.Json;

class ModPackEditorState extends SonicEditorBase
{
	var swatch:FlxSprite;

	override function setup()
	{
		editorName = 'Mod Pack Editor';
		fileName = 'pack.json';
		fields = [
			fStr('name', 'Mod Name', 'Sonic 3 FNF Port'),
			fStr('description', 'Description', ''),
			fBool('restart', 'Restart Required', false),
			fBool('runsGlobally', 'Runs Globally', false),
			fInt('r', 'Color Red', 170, 0, 255),
			fInt('g', 'Color Green', 0, 0, 255),
			fInt('b', 'Color Blue', 255, 0, 255)
		];
	}

	function packObject():Dynamic
	{
		var e:Dynamic = entries[0];
		return {
			name: e.name,
			description: e.description,
			restart: e.restart,
			color: [e.r, e.g, e.b],
			runsGlobally: e.runsGlobally
		};
	}

	override function serialize():String
	{
		return Json.stringify(packObject(), null, '\t');
	}

	override function deserialize(raw:String)
	{
		var root:Dynamic = Json.parse(raw);
		var c:Array<Dynamic> = root.color != null ? root.color : [170, 0, 255];
		var e:Dynamic = newEntry();
		if (root.name != null) e.name = root.name;
		if (root.description != null) e.description = root.description;
		e.restart = root.restart == true;
		e.runsGlobally = root.runsGlobally == true;
		e.r = c[0];
		e.g = c[1];
		e.b = c[2];
		applyList([e]);
	}

	override function summary():String
	{
		return serialize();
	}

	override function createPreview()
	{
		swatch = new FlxSprite(previewX + 20, previewY + 300).makeGraphic(Std.int(previewW - 40), 60, FlxColor.WHITE);
		add(swatch);
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (swatch == null) return;
		swatch.color = FlxColor.fromRGB(Std.int(num('r')), Std.int(num('g')), Std.int(num('b')));
	}
}
