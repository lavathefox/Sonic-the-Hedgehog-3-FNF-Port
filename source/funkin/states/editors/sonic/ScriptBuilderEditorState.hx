package states.editors.sonic;

class ScriptBuilderEditorState extends SonicEditorBase
{
	override function setup()
	{
		editorName = 'Script Builder';
		fileName = 'script.json';
		fields = [
			fStr('name', 'Script Name', 'physics'),
			fList('language', 'Language', ['lua', 'hx']),
			fStr('target', 'Target Tag', 'boyfriend'),
			fStr('variables', 'Variables (name=value;name=value)', 'speed=5;jump=10'),
			fBool('onCreate', 'onCreate', true),
			fBool('onCreatePost', 'onCreatePost', true),
			fBool('onUpdate', 'onUpdate', true),
			fBool('onBeatHit', 'onBeatHit', false),
			fBool('onStepHit', 'onStepHit', false),
			fBool('onEvent', 'onEvent', false),
			fBool('onDestroy', 'onDestroy', false)
		];
		extraButtons.push({label: 'Export Script', cb: exportScript});
	}

	function build():String
	{
		var lua:Bool = str('language') == 'lua';
		var l:Array<String> = [];
		l.push(lua ? "local target = '" + str('target') + "'" : "var target = '" + str('target') + "';");
		for (v in str('variables').split(';'))
		{
			var p:Array<String> = v.split('=');
			if (p.length < 2 || p[0].trim() == '') continue;
			var name:String = p[0].trim();
			var value:String = p.slice(1).join('=').trim();
			l.push(lua ? 'local ' + name + ' = ' + value : 'var ' + name + ' = ' + value + ';');
		}
		l.push('');

		var callbacks:Array<Array<String>> = [
			['onCreate', '', ''],
			['onCreatePost', '', ''],
			['onUpdate', 'elapsed', 'elapsed:Float'],
			['onBeatHit', '', ''],
			['onStepHit', '', ''],
			['onEvent', 'name, value1, value2', 'name:String, value1:String, value2:String'],
			['onDestroy', '', '']
		];
		for (c in callbacks)
		{
			if (val(c[0]) != true) continue;
			if (lua)
			{
				l.push('function ' + c[0] + '(' + c[1] + ')');
				l.push('end');
			}
			else
			{
				l.push('function ' + c[0] + '(' + c[2] + ')');
				l.push('{');
				l.push('}');
			}
			l.push('');
		}
		return l.join('\n');
	}

	override function summary():String
	{
		return build();
	}

	function exportScript()
	{
		saveText(str('name') + '.' + str('language'), build());
	}
}
