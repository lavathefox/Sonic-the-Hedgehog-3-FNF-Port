package states.editors.sonic;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import backend.Sonic3Storage;
import haxe.io.Path;

typedef CamBrowserEntry =
{
	var name:String;
	var dir:Bool;
}

class CamFileBrowser extends FlxGroup
{
	static inline var BX:Int = 140;
	static inline var BY:Int = 40;
	static inline var BW:Int = 1000;
	static inline var BH:Int = 640;
	static inline var LIST_TOP:Int = 110;
	static inline var LIST_BOTTOM:Int = 616;

	public var open(default, null):Bool = false;

	var cam:FlxCamera;
	var rowH:Int;
	var visibleRows:Int;

	var dir:String = '';
	var exts:Array<String> = [];
	var entries:Array<CamBrowserEntry> = [];
	var scrollIdx:Int = 0;
	var skipFrame:Bool = false;
	var errorMsg:String = '';

	var pickCb:String->Void;
	var finishCb:Void->Void;

	var titleText:FlxText;
	var pathText:FlxText;
	var countText:FlxText;
	var rowBg:Array<FlxSprite> = [];
	var rowText:Array<FlxText> = [];
	var scrollBar:FlxSprite;
	var cursor:Int = -1;
	var hoverIdx:Int = -1;

	var pressActive:Bool = false;
	var dragging:Bool = false;
	var pressY:Float = 0;
	var startScroll:Int = 0;

	public function new(cam:FlxCamera, rowHeight:Int = 30)
	{
		super();
		this.cam = cam;
		rowH = rowHeight;
		visibleRows = Std.int((LIST_BOTTOM - LIST_TOP) / rowH);

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xCC000000);
		var box:FlxSprite = new FlxSprite(BX, BY).makeGraphic(BW, BH, 0xFF22222F);
		var bar:FlxSprite = new FlxSprite(BX, BY).makeGraphic(BW, 36, 0xFF3C3C5C);
		var listBg:FlxSprite = new FlxSprite(BX + 8, LIST_TOP).makeGraphic(BW - 16, LIST_BOTTOM - LIST_TOP, 0xFF161620);
		for (o in [dim, box, bar, listBg])
			reg(o);

		titleText = new FlxText(BX + 16, BY + 8, BW - 32, '', 18);
		titleText.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, LEFT);
		reg(titleText);

		pathText = new FlxText(BX + 16, BY + 46, BW - 200, '', 14);
		pathText.setFormat(Paths.font('vcr.ttf'), 14, 0xFFB8B8D8, LEFT);
		reg(pathText);

		countText = new FlxText(BX + BW - 190, BY + 46, 174, '', 14);
		countText.setFormat(Paths.font('vcr.ttf'), 14, 0xFF8080A0, RIGHT);
		reg(countText);

		for (i in 0...visibleRows)
		{
			var bg:FlxSprite = new FlxSprite(BX + 8, LIST_TOP + i * rowH).makeGraphic(BW - 16, rowH - 1, FlxColor.WHITE);
			bg.visible = false;
			rowBg.push(bg);
			reg(bg);
		}
		for (i in 0...visibleRows)
		{
			var t:FlxText = new FlxText(BX + 20, LIST_TOP + i * rowH + (rowH - 18) / 2, BW - 48, '', 16);
			t.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
			t.wordWrap = false;
			t.visible = false;
			rowText.push(t);
			reg(t);
		}

		scrollBar = new FlxSprite(BX + BW - 14, LIST_TOP).makeGraphic(6, 1, FlxColor.WHITE);
		scrollBar.color = 0xFF6A6AA0;
		reg(scrollBar);

		var by:Int = BY + BH - 50;
		var btnH:Int = 38;
		regBtn(new CamBtn(BX + 16, by, 'Up', goUp, 100, btnH));
		regBtn(new CamBtn(BX + 124, by, 'Mods', function() setDir(norm(Sonic3Storage.getModsFolder())), 110, btnH));
		regBtn(new CamBtn(BX + 242, by, 'Root', function() setDir(norm(Sonic3Storage.getRoot())), 110, btnH));
		regBtn(new CamBtn(BX + 360, by, 'Refresh', refresh, 110, btnH));
		regBtn(new CamBtn(BX + BW - 136, by, 'Cancel', cancel, 120, btnH, 0xFF8A2036));

		visible = false;
		active = false;
	}

	function reg(o:FlxBasic)
	{
		o.cameras = [cam];
		add(o);
	}

	function regBtn(b:CamBtn)
	{
		b.cameras = [cam];
		add(b);
	}

	public function show(title:String, startDir:String, extensions:Array<String>, onPick:String->Void, ?onFinish:Void->Void)
	{
		titleText.text = title;
		exts = extensions == null ? [] : extensions;
		pickCb = onPick;
		finishCb = onFinish;

		var d:String = norm(startDir);
		#if sys
		if (d == '' || !FileSystem.exists(d) || !FileSystem.isDirectory(d)) d = norm(Sonic3Storage.getRoot());
		if (!FileSystem.exists(d)) d = '/';
		#end

		open = true;
		visible = true;
		active = true;
		skipFrame = true;
		pressActive = false;
		dragging = false;
		setDir(d);
	}

	function close()
	{
		open = false;
		visible = false;
		active = false;
		pressActive = false;
		if (finishCb != null) finishCb();
	}

	function cancel()
	{
		pickCb = null;
		close();
	}

	function norm(p:String):String
	{
		if (p == null || p == '') return '';
		var s:String = p.split('\\').join('/');
		if (!StringTools.endsWith(s, '/')) s += '/';
		return s;
	}

	function goUp()
	{
		var d:String = dir;
		while (d.length > 1 && StringTools.endsWith(d, '/'))
			d = d.substr(0, d.length - 1);
		var i:Int = d.lastIndexOf('/');
		if (i < 0) return;
		setDir(i == 0 ? '/' : d.substr(0, i + 1));
	}

	function setDir(d:String)
	{
		dir = d;
		scrollIdx = 0;
		cursor = -1;
		hoverIdx = -1;
		readEntries();
		layoutRows();
	}

	function refresh()
	{
		var keep:Int = scrollIdx;
		setDir(dir);
		scrollTo(keep);
	}

	function matches(name:String):Bool
	{
		if (exts.length == 0) return true;
		return exts.contains(Path.extension(name).toLowerCase());
	}

	function cmp(a:CamBrowserEntry, b:CamBrowserEntry):Int
	{
		var x:String = a.name.toLowerCase();
		var y:String = b.name.toLowerCase();
		return x < y ? -1 : (x > y ? 1 : 0);
	}

	function readEntries()
	{
		entries = [];
		errorMsg = '';
		#if sys
		try
		{
			var dirs:Array<CamBrowserEntry> = [];
			var files:Array<CamBrowserEntry> = [];
			for (n in FileSystem.readDirectory(dir))
			{
				var isDir:Bool = false;
				try
				{
					isDir = FileSystem.isDirectory(dir + n);
				}
				catch (e:Dynamic) {}

				if (isDir) dirs.push({name: n, dir: true});
				else if (matches(n)) files.push({name: n, dir: false});
			}
			dirs.sort(cmp);
			files.sort(cmp);
			entries = dirs.concat(files);
		}
		catch (e:Dynamic)
		{
			errorMsg = 'Cannot read this folder (storage permission?)';
		}
		#end
	}

	function layoutRows()
	{
		var shown:String = dir.length > 70 ? '...' + dir.substr(dir.length - 67) : dir;
		pathText.text = shown;
		countText.text = errorMsg != '' ? 'error' : entries.length + ' item(s)';

		for (i in 0...visibleRows)
		{
			var idx:Int = scrollIdx + i;
			var has:Bool = idx < entries.length;
			rowBg[i].visible = has;
			rowText[i].visible = has;
			if (!has) continue;

			var e:CamBrowserEntry = entries[idx];
			var s:String = e.dir ? '> ' + e.name + '/' : '   ' + e.name;
			if (rowText[i].text != s) rowText[i].text = s;
		}

		if (entries.length == 0)
		{
			rowText[0].visible = true;
			rowText[0].text = errorMsg != '' ? errorMsg : '(empty folder)';
		}

		paintRows();
		layoutScrollBar();
	}

	function paintRows()
	{
		for (i in 0...visibleRows)
		{
			var idx:Int = scrollIdx + i;
			if (idx >= entries.length) continue;
			if (idx == cursor) rowBg[i].color = 0xFF2E7DB8;
			else if (idx == hoverIdx) rowBg[i].color = 0xFF3A3A58;
			else if (entries[idx].dir) rowBg[i].color = 0xFF26304A;
			else rowBg[i].color = i % 2 == 0 ? 0xFF1E1E2C : 0xFF242436;
		}
	}

	function layoutScrollBar()
	{
		var total:Int = entries.length;
		scrollBar.visible = total > visibleRows;
		if (!scrollBar.visible) return;

		var track:Float = visibleRows * rowH;
		var size:Float = Math.max(24, track * visibleRows / total);
		scrollBar.setGraphicSize(6, Std.int(size));
		scrollBar.updateHitbox();
		scrollBar.y = LIST_TOP + (track - size) * scrollIdx / (total - visibleRows);
	}

	function moveCursor(step:Int)
	{
		if (entries.length == 0) return;
		var from:Int = cursor < 0 ? scrollIdx - (step > 0 ? 1 : -1) : cursor;
		cursor = Std.int(Math.max(0, Math.min(entries.length - 1, from + step)));

		if (cursor < scrollIdx) scrollTo(cursor);
		else if (cursor >= scrollIdx + visibleRows) scrollTo(cursor - visibleRows + 1);
		paintRows();
	}

	function handleKeys():Bool
	{
		if (FlxG.keys.justPressed.UP) moveCursor(-1);
		if (FlxG.keys.justPressed.DOWN) moveCursor(1);
		if (FlxG.keys.justPressed.PAGEUP) moveCursor(-visibleRows);
		if (FlxG.keys.justPressed.PAGEDOWN) moveCursor(visibleRows);
		if (FlxG.keys.justPressed.HOME) moveCursor(-entries.length);
		if (FlxG.keys.justPressed.END) moveCursor(entries.length);
		if (FlxG.keys.justPressed.F5) refresh();
		if (FlxG.keys.justPressed.BACKSPACE)
		{
			goUp();
			return true;
		}
		if (FlxG.keys.justPressed.ENTER && cursor >= 0)
		{
			tapRow(cursor);
			return true;
		}
		return false;
	}

	function scrollTo(v:Int)
	{
		var maxScroll:Int = Std.int(Math.max(0, entries.length - visibleRows));
		var n:Int = Std.int(Math.max(0, Math.min(maxScroll, v)));
		if (n == scrollIdx) return;
		scrollIdx = n;
		layoutRows();
	}

	function tapRow(idx:Int)
	{
		if (idx < 0 || idx >= entries.length) return;
		var e:CamBrowserEntry = entries[idx];
		if (e.dir)
		{
			setDir(dir + e.name + '/');
			return;
		}

		var full:String = dir + e.name;
		var cb:String->Void = pickCb;
		pickCb = null;
		close();
		if (cb != null) cb(full);
	}

	override function update(elapsed:Float)
	{
		if (!open) return;
		if (skipFrame)
		{
			skipFrame = false;
			return;
		}

		super.update(elapsed);
		if (!open) return;

		#if android
		if (FlxG.android.justReleased.BACK)
		{
			cancel();
			return;
		}
		#end
		if (FlxG.keys.justPressed.ESCAPE)
		{
			cancel();
			return;
		}

		if (handleKeys()) return;

		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		var inList:Bool = mx >= BX + 8 && mx < BX + BW - 8 && my >= LIST_TOP && my < LIST_TOP + visibleRows * rowH;

		if (inList && FlxG.mouse.wheel != 0) scrollTo(scrollIdx - FlxG.mouse.wheel * 3);

		var over:Int = -1;
		#if !mobile
		if (inList) over = scrollIdx + Std.int((my - LIST_TOP) / rowH);
		#end
		if (over != hoverIdx)
		{
			hoverIdx = over;
			paintRows();
		}

		if (FlxG.mouse.justPressed && inList)
		{
			pressActive = true;
			dragging = false;
			pressY = my;
			startScroll = scrollIdx;
		}

		if (pressActive && FlxG.mouse.pressed)
		{
			var dy:Float = my - pressY;
			if (Math.abs(dy) > 12) dragging = true;
			if (dragging) scrollTo(startScroll - Std.int(dy / rowH));
		}

		if (pressActive && FlxG.mouse.justReleased)
		{
			pressActive = false;
			if (!dragging)
			{
				var row:Int = Std.int((pressY - LIST_TOP) / rowH);
				tapRow(scrollIdx + row);
			}
			dragging = false;
		}
	}
}
