package states.editors.sonic;

import flash.net.FileFilter;

class CreditsEditorState extends SonicEditorBase
{
	override function setup()
	{
		editorName = 'Credits Editor';
		fileName = 'credits.txt';
		listMode = true;
		nameKey = 'name';
		loadFilter = new FileFilter('TXT', 'txt');
		fields = [
			fStr('name', 'Name', 'New Person'),
			fStr('icon', 'Icon', ''),
			fStr('description', 'Description', ''),
			fStr('link', 'Link', ''),
			fStr('color', 'Color (Hex)', 'FFFFFF')
		];
	}

	override function serialize():String
	{
		var lines:Array<String> = [];
		for (e in entries)
		{
			var d:Dynamic = e;
			if (d.icon == '' && d.description == '' && d.link == '') lines.push(d.name);
			else lines.push(d.name + '::' + d.icon + '::' + d.description + '::' + d.link + '::' + d.color);
		}
		return lines.join('\n');
	}

	override function deserialize(raw:String)
	{
		var list:Array<Dynamic> = [];
		for (line in raw.split('\n'))
		{
			var t:String = line.trim();
			if (t == '') continue;
			var p:Array<String> = t.split('::');
			var e:Dynamic = newEntry();
			e.name = p[0];
			e.icon = p.length > 1 ? p[1] : '';
			e.description = p.length > 2 ? p[2] : '';
			e.link = p.length > 3 ? p[3] : '';
			e.color = p.length > 4 ? p[4] : 'FFFFFF';
			list.push(e);
		}
		applyList(list);
	}

	override function summary():String
	{
		return serialize();
	}
}
