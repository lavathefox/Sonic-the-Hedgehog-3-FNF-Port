package states.editors.sonic;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import haxe.io.Path;
#if sys
import sys.FileSystem;
#end

typedef BrowserEntry =
{
	var name:String;
	var path:String;
	var dir:Bool;
}

class CameraFileBrowser extends FlxGroup
{
	static inline var ROW_H:Int = 36;
	static inline var BOX_W:Int = 780;
	static inline var BOX_H:Int = 560;
	static inline var HEAD_H:Int = 78;
	static inline var FOOT_H:Int = 10;

	public var isOpen(default, null):Bool = false;

	var cam:FlxCamera;
	var ext:String = '.json';
	var roots:Array<String> = [];
	var cur:String = null;
	var list:Array<BrowserEntry> = [];
	var rows:Array<FlxText> = [];
	var titleText:FlxText;
	var pathText:FlxText;
	var emptyText:FlxText;
	var boxX:Float = 0;
	var boxY:Float = 0;
	var listY:Float = 0;
	var listH:Float = 0;
	var scroll:Float = 0;
	var dragging:Bool = false;
	var dragMoved:Bool = false;
	var dragY:Float = 0;
	var dragScroll:Float = 0;
	var onPick:String->Void;
	var onClose:Void->Void;

	public function new(cam:FlxCamera)
	{
		super();
		this.cam = cam;

		boxX = (FlxG.width - BOX_W) / 2;
		boxY = (FlxG.height - BOX_H) / 2;
		listY = boxY + HEAD_H;
		listH = BOX_H - HEAD_H - FOOT_H;

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xCC000000);
		var box:FlxSprite = new FlxSprite(boxX, boxY).makeGraphic(BOX_W, BOX_H, 0xFF22222F);
		dim.cameras = [cam];
		box.cameras = [cam];
		add(dim);
		add(box);

		var count:Int = Std.int(listH / ROW_H) + 2;
		for (i in 0...count)
		{
			var t:FlxText = new FlxText(boxX + 16, listY, BOX_W - 32, '', 18);
			t.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, LEFT);
			t.cameras = [cam];
			t.visible = false;
			rows.push(t);
			add(t);
		}

		var head:FlxSprite = new FlxSprite(boxX, boxY).makeGraphic(BOX_W, HEAD_H, 0xFF34344C);
		var foot:FlxSprite = new FlxSprite(boxX, boxY + BOX_H - FOOT_H).makeGraphic(BOX_W, FOOT_H, 0xFF34344C);
		head.cameras = [cam];
		foot.cameras = [cam];
		add(head);
		add(foot);

		titleText = new FlxText(boxX + 14, boxY + 8, BOX_W - 300, '', 20);
		titleText.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT);
		titleText.cameras = [cam];
		add(titleText);

		pathText = new FlxText(boxX + 14, boxY + 46, BOX_W - 28, '', 14);
		pathText.setFormat(Paths.font('vcr.ttf'), 14, 0xFFB0B0D0, LEFT);
		pathText.cameras = [cam];
		add(pathText);

		emptyText = new FlxText(boxX + 16, listY + 20, BOX_W - 32, 'Nothing here.', 18);
		emptyText.setFormat(Paths.font('vcr.ttf'), 18, 0xFF8080A0, LEFT);
		emptyText.cameras = [cam];
		emptyText.visible = false;
		add(emptyText);

		var up:PsychUIButton = new PsychUIButton(boxX + BOX_W - 250, boxY + 8, 'Up', goUp, 110, 34);
		var close:PsychUIButton = new PsychUIButton(boxX + BOX_W - 124, boxY + 8, 'Close', closeNow, 110, 34);
		up.cameras = [cam];
		close.cameras = [cam];
		add(up);
		add(close);

		visible = false;
		active = false;
	}

	public function open(title:String, rootDirs:Array<String>, extension:String, pick:String->Void, closed:Void->Void)
	{
		ext = extension.toLowerCase();
		roots = rootDirs;
		onPick = pick;
		onClose = closed;
		titleText.text = title;
		scroll = 0;
		dragging = false;
		isOpen = true;
		visible = true;
		active = true;
		if (roots.length == 1) enter(roots[0]);
		else enter(null);
	}

	public function close()
	{
		isOpen = false;
		visible = false;
		active = false;
		dragging = false;
	}

	function closeNow()
	{
		if (onClose != null) onClose();
	}

	function enter(dir:String)
	{
		cur = dir;
		scroll = 0;
		list = [];
		if (dir == null)
		{
			for (r in roots)
				list.push({name: r, path: r, dir: true});
		}
		else
		{
			#if sys
			var dirs:Array<BrowserEntry> = [];
			var files:Array<BrowserEntry> = [];
			try
			{
				for (n in FileSystem.readDirectory(dir))
				{
					var p:String = dir + '/' + n;
					var isDir:Bool = false;
					try
					{
						isDir = FileSystem.isDirectory(p);
					}
					catch (e:Dynamic) {}
					if (isDir) dirs.push({name: n, path: p, dir: true});
					else if (StringTools.endsWith(n.toLowerCase(), ext)) files.push({name: n, path: p, dir: false});
				}
			}
			catch (e:Dynamic) {}
			var cmp:BrowserEntry->BrowserEntry->Int = function(a:BrowserEntry, b:BrowserEntry):Int
			{
				var x:String = a.name.toLowerCase();
				var y:String = b.name.toLowerCase();
				return x < y ? -1 : (x > y ? 1 : 0);
			};
			dirs.sort(cmp);
			files.sort(cmp);
			list = dirs.concat(files);
			#end
		}
		pathText.text = cur == null ? 'Select a folder' : cur;
		emptyText.visible = list.length == 0;
		layoutRows();
	}

	function goUp()
	{
		if (cur == null) return;
		if (roots.indexOf(cur) >= 0)
		{
			if (roots.length > 1) enter(null);
			return;
		}
		var up:String = Path.directory(cur);
		if (up == '' || up == cur) enter(null);
		else enter(up);
	}

	function choose(e:BrowserEntry)
	{
		if (e.dir)
		{
			enter(e.path);
			return;
		}
		if (onPick != null) onPick(e.path);
	}

	function clampScroll()
	{
		var max:Float = Math.max(0, list.length * ROW_H - listH);
		scroll = Math.max(0, Math.min(max, scroll));
	}

	function layoutRows()
	{
		clampScroll();
		var first:Int = Std.int(scroll / ROW_H);
		for (i in 0...rows.length)
		{
			var idx:Int = first + i;
			var t:FlxText = rows[i];
			if (idx >= list.length)
			{
				t.visible = false;
				continue;
			}
			var e:BrowserEntry = list[idx];
			t.visible = true;
			t.y = listY + idx * ROW_H - scroll + 6;
			var label:String = e.dir ? '> ' + (cur == null ? e.name : e.name) + '/' : '   ' + e.name;
			if (t.text != label) t.text = label;
			t.color = e.dir ? 0xFF8CC8FF : 0xFFFFFFFF;
		}
	}

	override function update(elapsed:Float)
	{
		if (!isOpen) return;
		super.update(elapsed);

		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		var inList:Bool = mx >= boxX && mx < boxX + BOX_W && my >= listY && my < listY + listH;

		if (inList && FlxG.mouse.wheel != 0) scroll -= FlxG.mouse.wheel * ROW_H * 2;

		if (FlxG.mouse.justPressed && inList)
		{
			dragging = true;
			dragMoved = false;
			dragY = my;
			dragScroll = scroll;
		}

		if (dragging && FlxG.mouse.pressed)
		{
			var d:Float = my - dragY;
			if (Math.abs(d) > 10) dragMoved = true;
			if (dragMoved) scroll = dragScroll - d;
		}

		if (dragging && FlxG.mouse.justReleased)
		{
			dragging = false;
			if (!dragMoved)
			{
				var idx:Int = Std.int((my - listY + scroll) / ROW_H);
				if (idx >= 0 && idx < list.length) choose(list[idx]);
			}
		}

		layoutRows();
	}
}
