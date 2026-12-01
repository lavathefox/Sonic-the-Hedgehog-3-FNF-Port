package states.editors.sonic;

import haxe.Json;
import flash.net.FileFilter;

import states.editors.content.FileDialogHandler;
import states.editors.content.Prompt;

typedef SonicField =
{
	var key:String;
	var label:String;
	var type:String;
	var def:Dynamic;
	var min:Float;
	var max:Float;
	var step:Float;
	var options:Array<String>;
}

typedef SonicButton =
{
	var label:String;
	var cb:Void->Void;
}

typedef SonicBinding =
{
	var w:Dynamic;
	var f:SonicField;
}

class SonicEditorBase extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	var editorName:String = 'Sonic Editor';
	var fileName:String = 'data.json';
	var fields:Array<SonicField> = [];
	var entries:Array<Dynamic> = [];
	var listMode:Bool = false;
	var listKey:String = null;
	var nameKey:String = null;
	var extraRoot:Dynamic = null;
	var curEntry:Int = 0;
	var unsaved:Bool = false;
	var loading:Bool = false;
	var showSummary:Bool = true;
	var extraButtons:Array<SonicButton> = [];
	var loadFilter:FileFilter = null;
	var fileDialog:FileDialogHandler;
	var uiBox:PsychUIBox;
	var fileBox:PsychUIBox;
	var bindings:Array<SonicBinding> = [];
	var entryDrop:PsychUIDropDownMenu;
	var statusText:FlxText;
	var summaryText:FlxText;
	var previewX:Float = 20;
	var previewY:Float = 20;
	var previewW:Float = 0;
	var previewH:Float = 0;

	static function mk(key:String, label:String, type:String, def:Dynamic, min:Float = 0, max:Float = 0, step:Float = 1, ?options:Array<String>):SonicField
	{
		return {key: key, label: label, type: type, def: def, min: min, max: max, step: step, options: options};
	}

	static function fStr(key:String, label:String, def:String = ''):SonicField
	{
		return mk(key, label, 'string', def);
	}

	static function fInt(key:String, label:String, def:Int = 0, min:Float = 0, max:Float = 999, step:Float = 1):SonicField
	{
		return mk(key, label, 'int', def, min, max, step);
	}

	static function fFloat(key:String, label:String, def:Float = 0, min:Float = -99999, max:Float = 99999, step:Float = 0.1):SonicField
	{
		return mk(key, label, 'float', def, min, max, step);
	}

	static function fBool(key:String, label:String, def:Bool = false):SonicField
	{
		return mk(key, label, 'bool', def);
	}

	static function fList(key:String, label:String, options:Array<String>, ?def:String):SonicField
	{
		return mk(key, label, 'list', def != null ? def : options[0], 0, 0, 1, options);
	}

	function setup() {}

	function createPreview() {}

	function updatePreview(elapsed:Float) {}

	function handleKeys(elapsed:Float) {}

	function onFieldChanged(key:String) {}

	function getFileName():String
	{
		return fileName;
	}

	function newEntry():Dynamic
	{
		var o:Dynamic = {};
		for (f in fields)
			Reflect.setField(o, f.key, f.def);
		return o;
	}

	function defaultEntries():Array<Dynamic>
	{
		return [newEntry()];
	}

	function val(key:String):Dynamic
	{
		return Reflect.field(entries[curEntry], key);
	}

	function str(key:String):String
	{
		var v:Dynamic = val(key);
		return v == null ? '' : Std.string(v);
	}

	function num(key:String):Float
	{
		var n:Float = Std.parseFloat(str(key));
		return Math.isNaN(n) ? 0 : n;
	}

	function setVal(key:String, v:Dynamic)
	{
		Reflect.setField(entries[curEntry], key, v);
	}

	function addNum(key:String, delta:Float)
	{
		setVal(key, num(key) + delta);
		unsaved = true;
		loadEntryToUI();
	}

	function parseColor(s:String, def:Int = 0xFFFFFFFF):FlxColor
	{
		if (s == null || s.trim() == '') return FlxColor.fromInt(def);
		var t:String = s.trim();
		if (!t.startsWith('#') && !t.startsWith('0x')) t = '#' + t;
		var c:Null<FlxColor> = FlxColor.fromString(t);
		if (c == null) return FlxColor.fromInt(def);
		return c;
	}

	function clearGroup(g:FlxTypedGroup<FlxSprite>)
	{
		for (m in g.members)
			if (m != null) m.destroy();
		g.clear();
	}

	function setStatus(msg:String)
	{
		if (statusText != null) statusText.text = msg;
	}

	function summary():String
	{
		return Json.stringify(entries[curEntry], null, '  ');
	}

	function refreshPreview()
	{
		if (summaryText == null) return;
		summaryText.visible = showSummary;
		if (showSummary) summaryText.text = summary();
	}

	override function create()
	{
		setup();
		if (entries.length < 1) entries = defaultEntries();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence(editorName, null);
		#end

		previewW = FlxG.width - 470;
		previewH = FlxG.height - 210;

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF202030);
		bg.scrollFactor.set();
		add(bg);

		var canvas:FlxSprite = new FlxSprite(previewX, previewY).makeGraphic(Std.int(previewW), Std.int(previewH), 0xFF0E0E16);
		add(canvas);

		summaryText = new FlxText(previewX + 10, previewY + 10, previewW - 20, '', 14);
		summaryText.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		add(summaryText);

		createPreview();

		fileDialog = new FileDialogHandler();
		add(fileDialog);

		buildFieldsBox();
		buildFileBox();

		statusText = new FlxText(20, FlxG.height - 26, FlxG.width - 40, editorName + '  |  ESC: Exit  |  CTRL+S: Save', 14);
		statusText.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		statusText.scrollFactor.set();
		add(statusText);

		FlxG.mouse.visible = true;
		loadEntryToUI();
		super.create();
	}

	function buildFieldsBox()
	{
		uiBox = new PsychUIBox(FlxG.width - 430, 20, 410, 500, ['Fields']);
		uiBox.scrollFactor.set();
		var tab = uiBox.getTab('Fields').menu;

		var n:Int = fields.length;
		var cols:Int = n > 8 ? 2 : 1;
		var per:Int = Math.ceil(n / cols);
		var colW:Int = cols == 1 ? 340 : 175;
		var drops:Array<PsychUIDropDownMenu> = [];

		for (i in 0...n)
		{
			var f:SonicField = fields[i];
			var cx:Float = 10 + Std.int(i / per) * (colW + 15);
			var cy:Float = 20 + (i % per) * 42;
			var w:Dynamic = null;

			switch (f.type)
			{
				case 'bool':
					var cb:PsychUICheckBox = new PsychUICheckBox(cx, cy + 14, f.label, colW);
					tab.add(cb);
					w = cb;
				case 'int', 'float':
					var mn:Float = f.min == f.max ? -99999 : f.min;
					var mx:Float = f.min == f.max ? 99999 : f.max;
					var st:PsychUINumericStepper = new PsychUINumericStepper(cx, cy + 14, f.step, 0, mn, mx, f.type == 'int' ? 0 : 5);
					tab.add(new FlxText(cx, cy, 0, f.label));
					tab.add(st);
					w = st;
				case 'list':
					var dd:PsychUIDropDownMenu = new PsychUIDropDownMenu(cx, cy + 14, f.options, function(i:Int, l:String) {}, colW);
					tab.add(new FlxText(cx, cy, 0, f.label));
					drops.push(dd);
					w = dd;
				default:
					var it:PsychUIInputText = new PsychUIInputText(cx, cy + 14, colW, '', 8);
					tab.add(new FlxText(cx, cy, 0, f.label));
					tab.add(it);
					w = it;
			}
			bindings.push({w: w, f: f});
		}

		drops.reverse();
		for (d in drops)
			tab.add(d);

		add(uiBox);
	}

	function buildFileBox()
	{
		var tabs:Array<String> = ['File'];
		if (listMode) tabs.push('Entries');
		fileBox = new PsychUIBox(20, FlxG.height - 180, Std.int(previewW), 140, tabs);
		fileBox.scrollFactor.set();

		var ft = fileBox.getTab('File').menu;
		var btns:Array<SonicButton> = [
			{label: 'Save', cb: saveFile},
			{label: 'Load', cb: loadFile},
			{label: 'Reset', cb: resetAll}
		];
		btns = btns.concat(extraButtons);
		for (i in 0...btns.length)
		{
			var b:SonicButton = btns[i];
			ft.add(new PsychUIButton(10 + (i % 6) * 90, 20 + Std.int(i / 6) * 30, b.label, b.cb));
		}

		if (listMode)
		{
			var et = fileBox.getTab('Entries').menu;
			et.add(new FlxText(10, 12, 0, 'Entry'));
			et.add(new PsychUIButton(10, 60, 'Add', addEntry));
			et.add(new PsychUIButton(100, 60, 'Copy', copyEntry));
			et.add(new PsychUIButton(190, 60, 'Remove', removeEntry));
			et.add(new PsychUIButton(280, 60, 'Up', function() moveEntry(-1)));
			et.add(new PsychUIButton(370, 60, 'Down', function() moveEntry(1)));
			entryDrop = new PsychUIDropDownMenu(10, 28, entryLabels(), function(i:Int, l:String)
			{
				curEntry = i;
				loadEntryToUI();
			}, 260);
			et.add(entryDrop);
		}

		add(fileBox);
	}

	function entryLabels():Array<String>
	{
		var out:Array<String> = [];
		for (i in 0...entries.length)
		{
			var nm:String = '';
			if (nameKey != null)
			{
				var v:Dynamic = Reflect.field(entries[i], nameKey);
				if (v != null) nm = Std.string(v);
			}
			out.push(i + ': ' + nm);
		}
		return out;
	}

	function refreshEntryList()
	{
		if (entryDrop == null) return;
		entryDrop.list = entryLabels();
		entryDrop.selectedIndex = curEntry;
	}

	function setWidget(w:Dynamic, f:SonicField, v:Dynamic)
	{
		switch (f.type)
		{
			case 'bool':
				cast(w, PsychUICheckBox).checked = (v == true);
			case 'int', 'float':
				var n:Float = Std.parseFloat(Std.string(v));
				if (Math.isNaN(n)) n = Std.parseFloat(Std.string(f.def));
				cast(w, PsychUINumericStepper).value = n;
			case 'list':
				cast(w, PsychUIDropDownMenu).selectedLabel = (v == null ? f.options[0] : Std.string(v));
			default:
				cast(w, PsychUIInputText).text = (v == null ? '' : Std.string(v));
		}
	}

	function readWidget(w:Dynamic, f:SonicField)
	{
		var v:Dynamic = null;
		switch (f.type)
		{
			case 'bool':
				v = cast(w, PsychUICheckBox).checked;
			case 'int':
				v = Math.round(cast(w, PsychUINumericStepper).value);
			case 'float':
				v = cast(w, PsychUINumericStepper).value;
			case 'list':
				v = cast(w, PsychUIDropDownMenu).selectedLabel;
				if (v == null) return;
			default:
				v = cast(w, PsychUIInputText).text;
		}
		Reflect.setField(entries[curEntry], f.key, v);
		unsaved = true;
		if (f.key == nameKey) refreshEntryList();
		onFieldChanged(f.key);
		refreshPreview();
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		if (loading) return;
		for (b in bindings)
			if (b.w == sender)
				readWidget(b.w, b.f);
	}

	function loadEntryToUI()
	{
		loading = true;
		var e:Dynamic = entries[curEntry];
		for (b in bindings)
			setWidget(b.w, b.f, Reflect.field(e, b.f.key));
		refreshEntryList();
		loading = false;
		refreshPreview();
	}

	function addEntry()
	{
		entries.insert(curEntry + 1, newEntry());
		curEntry++;
		unsaved = true;
		loadEntryToUI();
	}

	function copyEntry()
	{
		entries.insert(curEntry + 1, Json.parse(Json.stringify(entries[curEntry])));
		curEntry++;
		unsaved = true;
		loadEntryToUI();
	}

	function removeEntry()
	{
		if (entries.length <= 1) return;
		entries.splice(curEntry, 1);
		curEntry = Std.int(Math.min(curEntry, entries.length - 1));
		unsaved = true;
		loadEntryToUI();
	}

	function moveEntry(dir:Int)
	{
		var t:Int = curEntry + dir;
		if (t < 0 || t >= entries.length) return;
		var e:Dynamic = entries[curEntry];
		entries[curEntry] = entries[t];
		entries[t] = e;
		curEntry = t;
		unsaved = true;
		loadEntryToUI();
	}

	function resetAll()
	{
		entries = defaultEntries();
		extraRoot = null;
		curEntry = 0;
		unsaved = true;
		loadEntryToUI();
	}

	function buildRoot():Dynamic
	{
		if (!listMode) return entries[0];
		if (listKey == null) return entries;
		var root:Dynamic = extraRoot != null ? Json.parse(Json.stringify(extraRoot)) : {};
		Reflect.setField(root, listKey, entries);
		return root;
	}

	function serialize():String
	{
		return Json.stringify(buildRoot(), null, '\t');
	}

	function applyList(list:Array<Dynamic>)
	{
		if (list == null || list.length < 1) return;
		for (item in list)
			for (f in fields)
				if (!Reflect.hasField(item, f.key))
					Reflect.setField(item, f.key, f.def);
		entries = list;
		curEntry = 0;
		loadEntryToUI();
	}

	function deserialize(raw:String)
	{
		var root:Dynamic = Json.parse(raw);
		if (!listMode)
		{
			applyList([root]);
			return;
		}
		if (listKey == null)
		{
			applyList(cast root);
			return;
		}
		extraRoot = Json.parse(Json.stringify(root));
		Reflect.deleteField(extraRoot, listKey);
		applyList(Reflect.field(root, listKey));
	}

	function saveText(name:String, data:String)
	{
		if (!fileDialog.completed) return;
		fileDialog.save(name, data, function() setStatus('Saved ' + name));
	}

	function saveFile()
	{
		if (!fileDialog.completed) return;
		fileDialog.save(getFileName(), serialize(), function()
		{
			unsaved = false;
			setStatus('Saved ' + getFileName());
		});
	}

	function loadFile()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Load ' + editorName, loadFilter != null ? [loadFilter] : null, function()
		{
			if (fileDialog.data == null) return;
			try
			{
				deserialize(fileDialog.data);
				unsaved = false;
				setStatus('Loaded ' + fileDialog.path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read file');
			}
		});
	}

	function exitEditor()
	{
		if (!unsaved)
		{
			MusicBeatState.switchState(new SonicEditorMenu());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
		}
		else openSubState(new ExitConfirmationPrompt());
	}

	override function update(elapsed:Float)
	{
		if (PsychUIInputText.focusOn == null)
		{
			ClientPrefs.toggleVolumeKeys(true);
			if (FlxG.keys.justPressed.ESCAPE) exitEditor();
			if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.S) saveFile();
			handleKeys(elapsed);
		}
		else ClientPrefs.toggleVolumeKeys(false);

		updatePreview(elapsed);
		super.update(elapsed);
	}
}
