package states.editors.sonic;

import haxe.Json;
import lime.system.Clipboard;
import flixel.math.FlxPoint;
import flixel.util.FlxSpriteUtil;
import states.editors.sonic.SonicEditorBase.SonicField;

typedef NSFall =
{
	var lane:Int;
	var d:Float;
	var hold:Float;
	var hit:Bool;
	var head:FlxSprite;
	var barO:FlxSprite;
	var barF:FlxSprite;
}

typedef NSFx =
{
	var spr:FlxSprite;
	var t:Float;
	var dur:Float;
	var s0:Float;
	var s1:Float;
}

typedef NSPreset =
{
	var name:String;
	var c:Array<String>;
}

class NoteSkinEditorState extends SonicEditorBase
{
	var notes:FlxTypedGroup<FlxSprite>;
	var dirs:Array<String> = ['left', 'down', 'up', 'right'];
	var laneNames:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];
	var laneAngles:Array<Float> = [-90, 180, 0, 90];
	var modeNames:Array<String> = ['Scroll', 'Static', 'Press', 'Confirm', 'Compare'];
	var bgNames:Array<String> = ['Dark', 'Gray', 'Light', 'Checker'];
	var bgColors:Array<Int> = [0xFF0E0E16, 0xFF4A4A56, 0xFFD8D8E0];
	var pattern:Array<Int> = [0, 1, 2, 3, 2, 1, 0, 3, 1, 2, 3, 0];
	var holdPat:Array<Float> = [0, 0, 0, 0, 0, 0, 1.5, 0, 0, 0, 1, 0];
	var beatT:Float = 0.42;
	var hintLine:String = 'Note Skin Editor  |  1-4 Lane  |  SPACE Play  |  TAB Mode  |  Q/E Preset  |  H Help  |  CTRL+Z/Y Undo  |  CTRL+S Save  |  ESC Exit';

	var presets:Array<NSPreset> = [
		{name: 'Default', c: ['C24B99', '3C1F56', '00FFFF', '1542B7', '12FA05', '0A4447', 'F9393F', '651038']},
		{name: 'Sonic Blue', c: ['1E6BFF', '08235E', '5CE1FF', '0B4A66', 'FFD60A', '6B5200', 'FF3B30', '5C0F0A']},
		{name: 'Neon', c: ['FF00E5', '4D0044', '00F0FF', '00404D', '7CFF00', '1F4D00', 'FFB300', '4D3500']},
		{name: 'Pastel', c: ['F4A6D7', '7A3E64', 'A6E1FA', '3E6F85', 'B5F0B5', '3F7A3F', 'FFD6A5', '85602F']},
		{name: 'Fire', c: ['FF9A00', '5C2E00', 'FF5E00', '5C1F00', 'FF2A00', '5C0F00', 'FFD000', '5C4A00']},
		{name: 'Ocean', c: ['2C7BFF', '0A2A5E', '00C2D1', '055560', '3DDC97', '145C3D', '8AE1FF', '2A5C75']},
		{name: 'Sunset', c: ['FF4D6D', '5C0F20', 'FF8A3D', '5C2A0A', 'FFD166', '5C4A1A', 'C77DFF', '3E1F5C']},
		{name: 'Emerald', c: ['00FF85', '00381F', '00D9A5', '00382B', '7DFF4D', '1F4D00', 'D4FF3D', '4D5C00']},
		{name: 'Monochrome', c: ['F2F2F2', '2B2B2B', 'CFCFCF', '242424', 'A8A8A8', '1C1C1C', '858585', '141414']}
	];

	var stripeG:FlxTypedGroup<FlxSprite>;
	var fallG:FlxTypedGroup<FlxSprite>;
	var fxG:FlxTypedGroup<FlxSprite>;
	var bgSprites:Array<FlxSprite> = [];
	var rec:Array<Array<FlxSprite>> = [];
	var tplNote:Array<FlxSprite> = [];
	var ringTpl:Array<FlxSprite> = [];
	var rowNotes:Array<FlxSprite> = [];
	var falls:Array<NSFall> = [];
	var fx:Array<NSFx> = [];
	var laneT:Array<Float> = [0, 0, 0, 0];
	var laneHold:Array<Bool> = [false, false, false, false];
	var popT:Array<Float> = [0, 0, 0, 0];

	var hdrTitle:FlxText;
	var hdrInfo:FlxText;
	var hdrState:FlxText;
	var accentBar:FlxSprite;
	var cardBorder:Array<FlxSprite> = [];
	var cardFillSw:Array<FlxSprite> = [];
	var cardOutSw:Array<FlxSprite> = [];
	var cardName:Array<FlxText> = [];
	var cardFillTxt:Array<FlxText> = [];
	var cardOutTxt:Array<FlxText> = [];
	var cardCrTxt:Array<FlxText> = [];
	var swatchF:Array<FlxSprite> = [];
	var swatchO:Array<FlxSprite> = [];
	var laneLabels:Array<FlxText> = [];
	var cmpTxtA:FlxText;
	var cmpTxtB:FlxText;
	var jsonPanel:FlxSprite;
	var jsonText:FlxText;
	var helpDim:FlxSprite;
	var helpPanel:FlxSprite;
	var helpText:FlxText;

	var modeDrop:PsychUIDropDownMenu;
	var bgDrop:PsychUIDropDownMenu;
	var presetDrop:PsychUIDropDownMenu;
	var playCb:PsychUICheckBox;
	var downCb:PsychUICheckBox;
	var sustCb:PsychUICheckBox;
	var jsonCb:PsychUICheckBox;
	var zoomStep:PsychUINumericStepper;
	var speedStep:PsychUINumericStepper;

	var viewMode:Int = 0;
	var prevMode:Int = 0;
	var bgMode:Int = 0;
	var selLane:Int = 1;
	var hoverLane:Int = -1;
	var heldLane:Int = -1;
	var presetIdx:Int = 0;
	var patIdx:Int = 0;
	var playing:Bool = true;
	var downscroll:Bool = false;
	var showSustains:Bool = true;
	var showJson:Bool = false;
	var showHelp:Bool = false;
	var fitted:Bool = false;
	var built:Bool = false;
	var syncing:Bool = false;
	var lastUnsaved:Bool = false;
	var viewZoom:Float = 1;
	var scrollSpeed:Float = 1;
	var spawnT:Float = 0;
	var modeTimer:Float = 0;
	var slideT:Float = 0;
	var statusT:Float = 0;
	var accent:FlxColor = FlxColor.WHITE;

	var laneW:Float = 112;
	var noteSize:Float = 105;
	var recY:Float = 0;
	var dirSign:Float = 1;
	var travelLen:Float = 300;
	var playTop:Float = 0;
	var playBot:Float = 0;
	var cxMid:Float = 0;

	var history:Array<String> = [];
	var histPos:Int = 0;
	var lastTag:String = null;
	var lastTime:Float = 0;
	var baseline:Dynamic = null;

	override function setup()
	{
		editorName = 'Note Skin Editor';
		fileName = 'noteSkin.json';
		showSummary = false;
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
		extraButtons = [
			{label: 'Undo', cb: undo},
			{label: 'Redo', cb: redo},
			{label: 'Revert', cb: revertSkin},
			{label: 'Snapshot', cb: takeSnapshot},
			{label: 'Copy JSON', cb: copyJson},
			{label: 'Paste JSON', cb: pasteJson}
		];
	}

	override function create()
	{
		super.create();
		history = [snap()];
		histPos = 0;
		baseline = Json.parse(snap());
		accent = laneFill(entries[0], selLane);
		syncView();
		applyOverlays();
		uiBox.x = FlxG.width - 430 + 70;
		fileBox.y = FlxG.height - 180 + 50;
		setStatus(hintLine);
	}

	override function setStatus(msg:String)
	{
		super.setStatus(msg);
		statusT = msg == hintLine ? 0 : 4;
	}

	override function exitEditor()
	{
		if (showHelp)
		{
			toggleHelp();
			return;
		}
		super.exitEditor();
	}

	function keyF(l:Int):String
	{
		return dirs[l] + 'Color';
	}

	function keyO(l:Int):String
	{
		return dirs[l] + 'Outline';
	}

	function rawField(o:Dynamic, k:String):String
	{
		var v:Dynamic = Reflect.field(o, k);
		return v == null ? '' : Std.string(v);
	}

	function laneFill(src:Dynamic, l:Int):FlxColor
	{
		return parseColor(rawField(src, keyF(l)));
	}

	function laneOut(src:Dynamic, l:Int):FlxColor
	{
		return parseColor(rawField(src, keyO(l)));
	}

	function laneX(l:Int):Float
	{
		return cxMid + (l - 1.5) * laneW;
	}

	function place(s:FlxSprite, cx:Float, cy:Float)
	{
		s.x = cx - s.width / 2;
		s.y = cy - s.height / 2;
	}

	function hexOf(c:FlxColor):String
	{
		return c.toHexString(false, false);
	}

	function wrapHue(h:Float):Float
	{
		return ((h % 360) + 360) % 360;
	}

	function clamp01(v:Float):Float
	{
		return Math.max(0, Math.min(1, v));
	}

	function fmt(v:Float):String
	{
		return Std.string(Math.round(v * 100) / 100);
	}

	function isValidColor(s:String):Bool
	{
		if (s == null) return false;
		var t:String = s.trim();
		if (t.startsWith('#')) t = t.substr(1);
		else if (t.startsWith('0x') || t.startsWith('0X')) t = t.substr(2);
		return ~/^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.match(t);
	}

	function chan(v:Int):Float
	{
		var s:Float = v / 255;
		return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
	}

	function lum(c:FlxColor):Float
	{
		return 0.2126 * chan(c.red) + 0.7152 * chan(c.green) + 0.0722 * chan(c.blue);
	}

	function contrast(a:FlxColor, b:FlxColor):Float
	{
		var la:Float = lum(a);
		var lb:Float = lum(b);
		return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
	}

	function fieldDefault(key:String):Dynamic
	{
		for (f in fields)
			if (f.key == key) return f.def;
		return null;
	}

	function mkText(x:Float, y:Float, w:Float, s:String, size:Int, color:FlxColor = FlxColor.WHITE, align:Int = 0):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, s, size);
		switch (align)
		{
			case 1:
				t.setFormat(Paths.font('vcr.ttf'), size, color, CENTER);
			case 2:
				t.setFormat(Paths.font('vcr.ttf'), size, color, RIGHT);
			default:
				t.setFormat(Paths.font('vcr.ttf'), size, color, LEFT);
		}
		t.scrollFactor.set();
		return t;
	}

	function arrowVerts(r:Float, cx:Float, cy:Float, ang:Float):Array<FlxPoint>
	{
		var shape:Array<Array<Float>> = [[0, -1], [1, 0.1], [0.46, 0.1], [0.46, 1], [-0.46, 1], [-0.46, 0.1], [-1, 0.1]];
		var rad:Float = ang * Math.PI / 180;
		var c:Float = Math.cos(rad);
		var s:Float = Math.sin(rad);
		var out:Array<FlxPoint> = [];
		for (v in shape)
		{
			var x:Float = v[0] * r;
			var y:Float = v[1] * r;
			out.push(FlxPoint.get(cx + x * c - y * s, cy + x * s + y * c));
		}
		return out;
	}

	function arrowSprite(size:Float, lane:Int, fill:FlxColor, outline:FlxColor):FlxSprite
	{
		var stroke:Int = Std.int(Math.max(2, size * 0.055));
		var box:Int = Std.int(Math.ceil(size + stroke * 2 + 2));
		var s:FlxSprite = new FlxSprite().makeGraphic(box, box, FlxColor.TRANSPARENT, true);
		var verts:Array<FlxPoint> = arrowVerts(size / 2, box / 2, box / 2, laneAngles[lane]);
		FlxSpriteUtil.drawPolygon(s, verts, fill, {thickness: stroke, color: outline});
		for (p in verts)
			p.put();
		s.antialiasing = true;
		return s;
	}

	function ringSprite(color:FlxColor):FlxSprite
	{
		var th:Float = Math.max(2, noteSize * 0.05);
		var rad:Float = noteSize * 0.5;
		var box:Int = Std.int(Math.ceil((rad + th) * 2 + 2));
		var s:FlxSprite = new FlxSprite().makeGraphic(box, box, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(s, -1, -1, rad, FlxColor.TRANSPARENT, {thickness: th, color: color});
		s.antialiasing = true;
		return s;
	}

	override function createPreview()
	{
		var cw:Int = Std.int(previewW);
		var ch:Int = Std.int(previewH);

		for (i in 0...3)
		{
			var b:FlxSprite = new FlxSprite(previewX, previewY).makeGraphic(cw, ch, bgColors[i]);
			bgSprites.push(b);
			add(b);
		}
		var chk:FlxSprite = new FlxSprite(previewX, previewY).makeGraphic(cw, ch, 0xFF24242E, true);
		var cell:Int = 20;
		var r:openfl.geom.Rectangle = new openfl.geom.Rectangle(0, 0, cell, cell);
		for (gy in 0...Math.ceil(ch / cell))
			for (gx in 0...Math.ceil(cw / cell))
				if ((gx + gy) % 2 == 1)
				{
					r.x = gx * cell;
					r.y = gy * cell;
					chk.pixels.fillRect(r, 0xFF2E2E3A);
				}
		chk.dirty = true;
		bgSprites.push(chk);
		add(chk);

		accentBar = new FlxSprite(previewX, previewY).makeGraphic(cw, 3, FlxColor.WHITE);
		add(accentBar);

		hdrTitle = mkText(previewX + 14, previewY + 10, 400, 'NOTE SKIN PREVIEW', 20);
		hdrInfo = mkText(previewX + 14, previewY + 36, previewW - 28, '', 12, 0xFFB8B8C8);
		hdrState = mkText(previewX + previewW - 314, previewY + 12, 300, '', 14, FlxColor.WHITE, 2);
		add(hdrTitle);
		add(hdrInfo);
		add(hdrState);

		stripeG = new FlxTypedGroup<FlxSprite>();
		add(stripeG);
		notes = new FlxTypedGroup<FlxSprite>();
		add(notes);
		fallG = new FlxTypedGroup<FlxSprite>();
		add(fallG);
		fxG = new FlxTypedGroup<FlxSprite>();
		add(fxG);

		cmpTxtA = mkText(previewX + 14, previewY + 80, 200, 'CURRENT', 14, 0xFFFFFFFF);
		cmpTxtB = mkText(previewX + 14, previewY + 200, 200, 'ORIGINAL', 14, 0xFF9A9AB0);
		cmpTxtA.visible = false;
		cmpTxtB.visible = false;
		add(cmpTxtA);
		add(cmpTxtB);

		var cwid:Float = (previewW - 20 - 24) / 4;
		var cy:Float = previewY + previewH - 96;
		for (l in 0...4)
		{
			var cx:Float = previewX + 10 + l * (cwid + 8);
			var bd:FlxSprite = new FlxSprite(cx, cy).makeGraphic(Std.int(cwid), 86, FlxColor.WHITE);
			bd.color = 0xFF2A2A3A;
			var bo:FlxSprite = new FlxSprite(cx + 2, cy + 2).makeGraphic(Std.int(cwid) - 4, 82, 0xFF181822);
			var sf:FlxSprite = new FlxSprite(cx + 10, cy + 30).makeGraphic(26, 20, FlxColor.WHITE);
			var so:FlxSprite = new FlxSprite(cx + 10, cy + 56).makeGraphic(26, 20, FlxColor.WHITE);
			var nm:FlxText = mkText(cx + 10, cy + 8, cwid - 20, laneNames[l], 14);
			var ft:FlxText = mkText(cx + 44, cy + 33, cwid - 52, '', 12, 0xFFD0D0E0);
			var ot:FlxText = mkText(cx + 44, cy + 59, cwid - 52, '', 12, 0xFFD0D0E0);
			var ct:FlxText = mkText(cx, cy + 8, cwid - 10, '', 12, 0xFFFFFFFF, 2);
			add(bd);
			add(bo);
			add(sf);
			add(so);
			add(nm);
			add(ft);
			add(ot);
			add(ct);
			cardBorder.push(bd);
			cardFillSw.push(sf);
			cardOutSw.push(so);
			cardName.push(nm);
			cardFillTxt.push(ft);
			cardOutTxt.push(ot);
			cardCrTxt.push(ct);
		}

		jsonPanel = new FlxSprite(previewX + previewW - 280, previewY + 70).makeGraphic(270, 280, FlxColor.BLACK);
		jsonPanel.alpha = 0.85;
		jsonText = mkText(previewX + previewW - 270, previewY + 78, 252, '', 12, 0xFFE8E8F8);
		add(jsonPanel);
		add(jsonText);

		helpDim = new FlxSprite(previewX, previewY).makeGraphic(cw, ch, FlxColor.BLACK);
		helpDim.alpha = 0.72;
		helpPanel = new FlxSprite(previewX + previewW / 2 - 250, previewY + previewH / 2 - 190).makeGraphic(500, 380, 0xFF1C1C28);
		helpText = mkText(previewX + previewW / 2 - 230, previewY + previewH / 2 - 176, 460, 'SHORTCUTS\n\n'
			+ '1-4 / LEFT / RIGHT   Select lane\n'
			+ 'ENTER / CLICK        Hit selected lane\n'
			+ 'SPACE                Play / pause scroll\n'
			+ 'TAB                  Next preview mode\n'
			+ 'C                    Compare with original\n'
			+ 'D                    Toggle downscroll\n'
			+ 'B                    Next background\n'
			+ 'Q / E                Previous / next preset\n'
			+ 'J                    JSON panel\n'
			+ 'MOUSE WHEEL          Zoom preview\n'
			+ 'CTRL+Z / CTRL+Y      Undo / redo\n'
			+ 'CTRL+S               Save\n'
			+ 'H                    Close this help\n'
			+ 'ESC                  Close help / exit', 14, 0xFFE8E8F8);
		add(helpDim);
		add(helpPanel);
		add(helpText);

		built = true;
	}

	function tabAdd(name:String, o:Dynamic)
	{
		uiBox.getTab(name).menu.add(o);
	}

	function bindField(tab:String, key:String, x:Float, y:Float, w:Int, ?label:String):Dynamic
	{
		var f:SonicField = null;
		for (ff in fields)
			if (ff.key == key) f = ff;
		if (f == null) return null;
		var lb:String = label != null ? label : f.label;
		var wd:Dynamic = null;
		switch (f.type)
		{
			case 'bool':
				var cb:PsychUICheckBox = new PsychUICheckBox(x, y + 14, lb, w);
				tabAdd(tab, cb);
				wd = cb;
			case 'int', 'float':
				var mn:Float = f.min == f.max ? -99999 : f.min;
				var mx:Float = f.min == f.max ? 99999 : f.max;
				var st:PsychUINumericStepper = new PsychUINumericStepper(x, y + 14, f.step, 0, mn, mx, f.type == 'int' ? 0 : 2);
				tabAdd(tab, mkText(x, y, 0, lb, 12, 0xFFD0D0E0));
				tabAdd(tab, st);
				wd = st;
			default:
				var it:PsychUIInputText = new PsychUIInputText(x, y + 14, w, '', 8);
				tabAdd(tab, mkText(x, y, 0, lb, 12, 0xFFD0D0E0));
				tabAdd(tab, it);
				wd = it;
		}
		bindings.push({w: wd, f: f});
		return wd;
	}

	function toolBtn(label:String, x:Float, y:Float, cb:Void->Void)
	{
		tabAdd('Tools', new PsychUIButton(x, y, label, cb));
	}

	override function buildFieldsBox()
	{
		uiBox = new PsychUIBox(FlxG.width - 430, 20, 410, 500, ['Skin', 'Colors', 'Tools', 'View']);
		uiBox.scrollFactor.set();

		tabAdd('Skin', mkText(10, 8, 380, 'FILES', 12, 0xFF8FA8FF));
		bindField('Skin', 'texture', 10, 26, 380);
		bindField('Skin', 'splash', 10, 70, 380);
		tabAdd('Skin', mkText(10, 122, 380, 'SIZE', 12, 0xFF8FA8FF));
		bindField('Skin', 'scale', 10, 140, 100);
		tabAdd('Skin', new PsychUIButton(130, 154, '0.5', function() setScaleQuick(0.5)));
		tabAdd('Skin', new PsychUIButton(215, 154, '0.7', function() setScaleQuick(0.7)));
		tabAdd('Skin', new PsychUIButton(300, 154, '1.0', function() setScaleQuick(1)));
		tabAdd('Skin', mkText(10, 200, 380, 'RENDERING', 12, 0xFF8FA8FF));
		bindField('Skin', 'antialiasing', 10, 218, 200);
		tabAdd('Skin', mkText(10, 280, 380, 'Texture and splash are stored as text in noteSkin.json.\nThe preview spaces the lanes using the scale value.\nUse the Colors tab for each lane or the Tools tab\nfor changes to the whole palette.', 11, 0xFF9090A8));

		for (l in 0...4)
		{
			var ll:Int = l;
			var y0:Float = 6 + l * 110;
			var lbl:FlxText = mkText(10, y0, 200, laneNames[l], 14);
			laneLabels.push(lbl);
			tabAdd('Colors', lbl);
			bindField('Colors', keyF(l), 10, y0 + 20, 140, 'Fill');
			var sf:FlxSprite = new FlxSprite(156, y0 + 34).makeGraphic(22, 20, FlxColor.WHITE);
			tabAdd('Colors', sf);
			swatchF.push(sf);
			bindField('Colors', keyO(l), 200, y0 + 20, 140, 'Outline');
			var so:FlxSprite = new FlxSprite(346, y0 + 34).makeGraphic(22, 20, FlxColor.WHITE);
			tabAdd('Colors', so);
			swatchO.push(so);
			tabAdd('Colors', new PsychUIButton(10, y0 + 64, 'Auto Out', function() autoOutline([ll])));
			tabAdd('Colors', new PsychUIButton(95, y0 + 64, 'To All', function() laneToAll(ll)));
			tabAdd('Colors', new PsychUIButton(180, y0 + 64, 'Random', function() randomLane(ll)));
			tabAdd('Colors', new PsychUIButton(265, y0 + 64, 'Default', function() resetLane(ll)));
		}

		tabAdd('Tools', mkText(10, 8, 380, 'PALETTE', 12, 0xFF8FA8FF));
		toolBtn('Swap F/O', 10, 26, swapFillOutline);
		toolBtn('Mirror L/R', 100, 26, mirrorLR);
		toolBtn('Mirror U/D', 190, 26, mirrorUD);
		toolBtn('Uniform', 280, 26, uniformFromSelected);
		toolBtn('Auto Out', 10, 54, function() autoOutline([0, 1, 2, 3]));
		toolBtn('Random', 100, 54, randomAll);
		toolBtn('Rand Lane', 190, 54, function() randomLane(selLane));
		toolBtn('Revert', 280, 54, revertSkin);
		tabAdd('Tools', mkText(10, 92, 380, 'ADJUST ALL COLORS', 12, 0xFF8FA8FF));
		toolBtn('Hue -', 10, 110, function() adjust(-15, 0, 0, 'Hue shifted'));
		toolBtn('Hue +', 100, 110, function() adjust(15, 0, 0, 'Hue shifted'));
		toolBtn('Sat -', 190, 110, function() adjust(0, -0.1, 0, 'Saturation changed'));
		toolBtn('Sat +', 280, 110, function() adjust(0, 0.1, 0, 'Saturation changed'));
		toolBtn('Bright -', 10, 138, function() adjust(0, 0, -0.1, 'Brightness changed'));
		toolBtn('Bright +', 100, 138, function() adjust(0, 0, 0.1, 'Brightness changed'));
		tabAdd('Tools', mkText(10, 180, 380, 'PRESETS', 12, 0xFF8FA8FF));
		toolBtn('<', 220, 196, function() stepPreset(-1));
		toolBtn('>', 305, 196, function() stepPreset(1));
		tabAdd('Tools', mkText(10, 246, 380, 'Uniform and Rand Lane use the lane highlighted in\nthe preview. Presets apply instantly and can be undone.\nQ / E cycle presets, CTRL+Z / CTRL+Y undo and redo.', 11, 0xFF9090A8));
		var presetNames:Array<String> = [];
		for (p in presets)
			presetNames.push(p.name);
		presetDrop = new PsychUIDropDownMenu(10, 198, presetNames, function(i:Int, l:String)
		{
			if (syncing) return;
			presetIdx = i;
			applyPreset(i);
		}, 200);
		tabAdd('Tools', presetDrop);

		tabAdd('View', mkText(10, 8, 380, 'PREVIEW MODE', 12, 0xFF8FA8FF));
		tabAdd('View', mkText(10, 64, 380, 'BACKGROUND', 12, 0xFF8FA8FF));
		playCb = new PsychUICheckBox(10, 120, 'Autoplay scroll', 200);
		downCb = new PsychUICheckBox(10, 148, 'Downscroll', 200);
		sustCb = new PsychUICheckBox(10, 176, 'Show sustains', 200);
		jsonCb = new PsychUICheckBox(10, 204, 'JSON panel', 200);
		tabAdd('View', playCb);
		tabAdd('View', downCb);
		tabAdd('View', sustCb);
		tabAdd('View', jsonCb);
		tabAdd('View', mkText(10, 246, 0, 'Zoom', 12, 0xFFD0D0E0));
		zoomStep = new PsychUINumericStepper(10, 262, 0.1, 1, 0.3, 2, 2);
		tabAdd('View', zoomStep);
		tabAdd('View', mkText(150, 246, 0, 'Scroll speed', 12, 0xFFD0D0E0));
		speedStep = new PsychUINumericStepper(150, 262, 0.1, 1, 0.2, 3, 1);
		tabAdd('View', speedStep);
		tabAdd('View', new PsychUIButton(10, 304, 'Help', toggleHelp));
		tabAdd('View', mkText(10, 340, 380, 'Compare shows the current skin above the stored\nORIGINAL. Use Snapshot in the file box to store the\ncurrent skin as the new ORIGINAL.', 11, 0xFF9090A8));
		bgDrop = new PsychUIDropDownMenu(10, 80, bgNames, function(i:Int, l:String)
		{
			if (syncing) return;
			bgMode = i;
			applyBg();
		}, 200);
		tabAdd('View', bgDrop);
		modeDrop = new PsychUIDropDownMenu(10, 24, modeNames, function(i:Int, l:String)
		{
			if (syncing) return;
			setMode(i);
		}, 200);
		tabAdd('View', modeDrop);

		add(uiBox);
	}

	function syncView()
	{
		if (playCb == null) return;
		var prev:Bool = loading;
		loading = true;
		syncing = true;
		playCb.checked = playing;
		downCb.checked = downscroll;
		sustCb.checked = showSustains;
		jsonCb.checked = showJson;
		zoomStep.value = viewZoom;
		speedStep.value = scrollSpeed;
		modeDrop.selectedIndex = viewMode;
		bgDrop.selectedIndex = bgMode;
		presetDrop.selectedIndex = presetIdx;
		syncing = false;
		loading = prev;
	}

	override public function UIEvent(id:String, sender:Dynamic)
	{
		if (!loading)
		{
			if (sender == playCb)
			{
				playing = playCb.checked;
				return;
			}
			if (sender == downCb)
			{
				downscroll = downCb.checked;
				refreshPreview();
				return;
			}
			if (sender == sustCb)
			{
				showSustains = sustCb.checked;
				refreshPreview();
				return;
			}
			if (sender == jsonCb)
			{
				showJson = jsonCb.checked;
				applyOverlays();
				refreshHud();
				return;
			}
			if (sender == zoomStep)
			{
				viewZoom = zoomStep.value;
				refreshPreview();
				return;
			}
			if (sender == speedStep)
			{
				scrollSpeed = speedStep.value;
				if (viewMode == 0) resetFalls();
				return;
			}
		}
		super.UIEvent(id, sender);
	}

	override function onFieldChanged(key:String)
	{
		commit(key);
		for (l in 0...4)
			if (key == keyF(l) || key == keyO(l)) popT[l] = Math.max(popT[l], 0.7);
		if (key == 'scale')
			for (l in 0...4)
				popT[l] = Math.max(popT[l], 0.4);
	}

	function snap():String
	{
		return Json.stringify(entries[0]);
	}

	function commit(tag:String)
	{
		var s:String = snap();
		if (history.length > 0 && history[histPos] == s) return;
		var now:Float = haxe.Timer.stamp();
		if (tag != null && tag == lastTag && now - lastTime < 0.8 && histPos == history.length - 1 && histPos > 0) history[histPos] = s;
		else
		{
			history.splice(histPos + 1, history.length);
			history.push(s);
			if (history.length > 100) history.shift();
			histPos = history.length - 1;
		}
		lastTag = tag;
		lastTime = now;
	}

	function restoreSnap(s:String)
	{
		var o:Dynamic = Json.parse(s);
		for (f in fields)
			if (!Reflect.hasField(o, f.key)) Reflect.setField(o, f.key, f.def);
		entries[0] = o;
		unsaved = true;
		for (l in 0...4)
			popT[l] = Math.max(popT[l], 0.8);
		loadEntryToUI();
	}

	function undo()
	{
		if (histPos <= 0)
		{
			setStatus('Nothing to undo');
			return;
		}
		histPos--;
		lastTag = null;
		restoreSnap(history[histPos]);
		setStatus('Undo');
	}

	function redo()
	{
		if (histPos >= history.length - 1)
		{
			setStatus('Nothing to redo');
			return;
		}
		histPos++;
		lastTag = null;
		restoreSnap(history[histPos]);
		setStatus('Redo');
	}

	function revertSkin()
	{
		if (baseline == null) return;
		restoreSnap(Json.stringify(baseline));
		commit(null);
		setStatus('Reverted to the original skin');
	}

	function takeSnapshot()
	{
		baseline = Json.parse(snap());
		setStatus('Snapshot stored as ORIGINAL');
		if (viewMode == 4) refreshPreview();
	}

	function copyJson()
	{
		Clipboard.text = serialize();
		setStatus('JSON copied to the clipboard');
	}

	function pasteJson()
	{
		var t:String = Clipboard.text;
		if (t == null || t.trim() == '')
		{
			setStatus('Clipboard is empty');
			return;
		}
		var h:Array<String> = history;
		var hp:Int = histPos;
		var bl:Dynamic = baseline;
		try
		{
			deserialize(t);
			history = h;
			histPos = hp;
			baseline = bl;
			unsaved = true;
			commit(null);
			setStatus('Skin pasted from the clipboard');
		}
		catch (e:Dynamic)
		{
			setStatus('Clipboard does not contain a valid skin');
		}
	}

	override function applyList(list:Array<Dynamic>)
	{
		super.applyList(list);
		history = [snap()];
		histPos = 0;
		lastTag = null;
		baseline = Json.parse(snap());
		if (viewMode == 4) refreshPreview();
	}

	override function resetAll()
	{
		super.resetAll();
		commit(null);
		for (l in 0...4)
			popT[l] = Math.max(popT[l], 0.8);
	}

	function finishEdit(msg:String)
	{
		unsaved = true;
		commit(null);
		for (l in 0...4)
			popT[l] = Math.max(popT[l], 0.8);
		loadEntryToUI();
		setStatus(msg);
	}

	function setScaleQuick(v:Float)
	{
		setVal('scale', v);
		unsaved = true;
		commit(null);
		loadEntryToUI();
		setStatus('Scale set to ' + fmt(v));
	}

	function swapFillOutline()
	{
		for (l in 0...4)
		{
			var a:String = str(keyF(l));
			setVal(keyF(l), str(keyO(l)));
			setVal(keyO(l), a);
		}
		finishEdit('Fill and outline swapped');
	}

	function swapLanes(a:Int, b:Int)
	{
		var f:String = str(keyF(a));
		var o:String = str(keyO(a));
		setVal(keyF(a), str(keyF(b)));
		setVal(keyO(a), str(keyO(b)));
		setVal(keyF(b), f);
		setVal(keyO(b), o);
	}

	function mirrorLR()
	{
		swapLanes(0, 3);
		finishEdit('Left and right colors mirrored');
	}

	function mirrorUD()
	{
		swapLanes(1, 2);
		finishEdit('Up and down colors mirrored');
	}

	function uniformFromSelected()
	{
		var f:String = str(keyF(selLane));
		var o:String = str(keyO(selLane));
		for (l in 0...4)
		{
			setVal(keyF(l), f);
			setVal(keyO(l), o);
		}
		finishEdit('Colors of ' + laneNames[selLane] + ' applied to all lanes');
	}

	function laneToAll(src:Int)
	{
		selLane = src;
		uniformFromSelected();
	}

	function autoOutline(lanes:Array<Int>)
	{
		for (l in lanes)
			setVal(keyO(l), hexOf(parseColor(str(keyF(l))).getDarkened(0.55)));
		finishEdit('Outline generated from the fill color');
	}

	function randomAll()
	{
		var h0:Float = FlxG.random.float(0, 360);
		var sat:Float = FlxG.random.float(0.65, 1);
		var br:Float = FlxG.random.float(0.85, 1);
		for (l in 0...4)
		{
			var c:FlxColor = FlxColor.fromHSB(wrapHue(h0 + l * 90 + FlxG.random.float(-12, 12)), sat, br, 1);
			setVal(keyF(l), hexOf(c));
			setVal(keyO(l), hexOf(c.getDarkened(0.55)));
		}
		finishEdit('Random palette generated');
	}

	function randomLane(l:Int)
	{
		var c:FlxColor = FlxColor.fromHSB(FlxG.random.float(0, 360), FlxG.random.float(0.65, 1), FlxG.random.float(0.85, 1), 1);
		setVal(keyF(l), hexOf(c));
		setVal(keyO(l), hexOf(c.getDarkened(0.55)));
		selLane = l;
		finishEdit('Random colors for ' + laneNames[l]);
	}

	function resetLane(l:Int)
	{
		setVal(keyF(l), fieldDefault(keyF(l)));
		setVal(keyO(l), fieldDefault(keyO(l)));
		selLane = l;
		finishEdit(laneNames[l] + ' restored to its default colors');
	}

	function adjust(dh:Float, ds:Float, db:Float, msg:String)
	{
		for (l in 0...4)
			for (k in [keyF(l), keyO(l)])
			{
				var c:FlxColor = parseColor(str(k));
				var n:FlxColor = FlxColor.fromHSB(wrapHue(c.hue + dh), clamp01(c.saturation + ds), clamp01(c.brightness + db), 1);
				setVal(k, hexOf(n));
			}
		finishEdit(msg);
	}

	function applyPreset(i:Int)
	{
		var p:NSPreset = presets[i];
		for (l in 0...4)
		{
			setVal(keyF(l), p.c[l * 2]);
			setVal(keyO(l), p.c[l * 2 + 1]);
		}
		finishEdit('Preset applied: ' + p.name);
	}

	function stepPreset(d:Int)
	{
		presetIdx = (presetIdx + d + presets.length) % presets.length;
		syncing = true;
		presetDrop.selectedIndex = presetIdx;
		syncing = false;
		applyPreset(presetIdx);
	}

	function setMode(i:Int)
	{
		viewMode = i;
		modeTimer = 0;
		if (modeDrop != null)
		{
			syncing = true;
			modeDrop.selectedIndex = i;
			syncing = false;
		}
		refreshPreview();
		setStatus('Preview mode: ' + modeNames[i]);
	}

	function toggleCompare()
	{
		if (viewMode == 4) setMode(prevMode);
		else
		{
			prevMode = viewMode;
			setMode(4);
		}
	}

	function togglePlay()
	{
		playing = !playing;
		syncView();
		setStatus(playing ? 'Scroll playing' : 'Scroll paused');
	}

	function toggleDown()
	{
		downscroll = !downscroll;
		syncView();
		refreshPreview();
		setStatus(downscroll ? 'Downscroll' : 'Upscroll');
	}

	function cycleBg()
	{
		bgMode = (bgMode + 1) % bgNames.length;
		syncView();
		applyBg();
		setStatus('Background: ' + bgNames[bgMode]);
	}

	function toggleJson()
	{
		showJson = !showJson;
		syncView();
		applyOverlays();
		refreshHud();
	}

	function toggleHelp()
	{
		showHelp = !showHelp;
		applyOverlays();
	}

	function setZoom(z:Float)
	{
		viewZoom = Math.round(Math.max(0.3, Math.min(2, z)) * 100) / 100;
		syncView();
		refreshPreview();
	}

	function selectLane(l:Int)
	{
		selLane = l;
		popT[l] = Math.max(popT[l], 0.45);
		setStatus('Lane selected: ' + laneNames[l]);
	}

	function applyBg()
	{
		for (i in 0...bgSprites.length)
			bgSprites[i].visible = i == bgMode;
	}

	function applyOverlays()
	{
		if (!built) return;
		helpDim.visible = showHelp;
		helpPanel.visible = showHelp;
		helpText.visible = showHelp;
		jsonPanel.visible = showJson;
		jsonText.visible = showJson;
	}

	override function handleKeys(elapsed:Float)
	{
		var k = FlxG.keys;
		if (k.pressed.CONTROL)
		{
			if (k.justPressed.Z)
			{
				if (k.pressed.SHIFT) redo();
				else undo();
			}
			if (k.justPressed.Y) redo();
			return;
		}
		if (k.justPressed.H) toggleHelp();
		if (showHelp) return;
		if (k.justPressed.LEFT) selectLane((selLane + 3) % 4);
		if (k.justPressed.RIGHT) selectLane((selLane + 1) % 4);
		if (k.justPressed.ONE) selectLane(0);
		if (k.justPressed.TWO) selectLane(1);
		if (k.justPressed.THREE) selectLane(2);
		if (k.justPressed.FOUR) selectLane(3);
		if (k.justPressed.ENTER) hitLane(selLane, 0.16);
		if (k.justPressed.SPACE) togglePlay();
		if (k.justPressed.TAB) setMode((viewMode + 1) % modeNames.length);
		if (k.justPressed.Q) stepPreset(-1);
		if (k.justPressed.E) stepPreset(1);
		if (k.justPressed.C) toggleCompare();
		if (k.justPressed.D) toggleDown();
		if (k.justPressed.B) cycleBg();
		if (k.justPressed.J) toggleJson();
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (notes == null || !built) return;
		rebuildPreview();
		refreshHud();
	}

	function rebuildPreview()
	{
		falls = [];
		fx = [];
		clearGroup(fallG);
		clearGroup(fxG);
		clearGroup(notes);
		clearGroup(stripeG);
		for (t in tplNote)
			if (t != null) t.destroy();
		for (t in ringTpl)
			if (t != null) t.destroy();
		tplNote = [];
		ringTpl = [];
		rec = [];
		rowNotes = [];
		applyBg();

		var scl:Float = Math.max(0.05, num('scale'));
		var raw:Float = 150 * scl * viewZoom;
		playTop = previewY + 70;
		playBot = previewY + previewH - 108;
		var maxByW:Float = (previewW - 60) / (4 * 160 / 150);
		var maxByH:Float = 200;
		if (viewMode == 4) maxByH = (playBot - playTop - 70) / 2.2;
		else if (viewMode == 1) maxByH = (playBot - playTop - 30) / 2.5;
		noteSize = Math.max(14, Math.min(raw, Math.min(maxByW, maxByH)));
		laneW = noteSize * 160 / 150;
		fitted = raw - noteSize > 0.5;
		cxMid = previewX + previewW / 2;
		dirSign = downscroll ? -1 : 1;
		recY = downscroll ? playBot - noteSize / 2 - 12 : playTop + noteSize / 2 + 12;
		travelLen = Math.max(60, (playBot - playTop) - noteSize - 24);

		for (l in 0...4)
		{
			var sw:Int = Std.int(Math.max(4, laneW - 6));
			var sh:Int = Std.int(playBot - playTop);
			var st:FlxSprite = new FlxSprite(laneX(l) - sw / 2, playTop).makeGraphic(sw, sh, FlxColor.WHITE);
			st.color = laneFill(entries[0], l);
			st.alpha = 0.05;
			stripeG.add(st);
		}

		cmpTxtA.visible = viewMode == 4;
		cmpTxtB.visible = viewMode == 4;

		if (viewMode == 4)
		{
			buildCompare();
			return;
		}

		for (l in 0...4)
		{
			var f:FlxColor = laneFill(entries[0], l);
			var o:FlxColor = laneOut(entries[0], l);
			var stc:FlxSprite = arrowSprite(noteSize, l, FlxColor.interpolate(f, 0xFF12121A, 0.78), FlxColor.interpolate(o, 0xFFB4B4C4, 0.45));
			var prs:FlxSprite = arrowSprite(noteSize, l, FlxColor.interpolate(f, 0xFF000000, 0.5), o);
			var cnf:FlxSprite = arrowSprite(noteSize, l, FlxColor.interpolate(f, 0xFFFFFFFF, 0.3), FlxColor.interpolate(o, 0xFFFFFFFF, 0.2));
			var all:Array<FlxSprite> = [stc, prs, cnf];
			for (s in all)
			{
				place(s, laneX(l), recY);
				notes.add(s);
			}
			rec.push(all);
			tplNote.push(arrowSprite(noteSize, l, f, o));
			ringTpl.push(ringSprite(f));
		}

		if (viewMode == 1)
			for (l in 0...4)
			{
				var n:FlxSprite = new FlxSprite().loadGraphicFromSprite(tplNote[l]);
				n.antialiasing = true;
				place(n, laneX(l), recY + dirSign * noteSize * 1.4);
				notes.add(n);
				rowNotes.push(n);
			}

		if (viewMode == 0) resetFalls();
	}

	function buildCompare()
	{
		var other:Dynamic = baseline != null ? baseline : entries[0];
		var y1:Float = playTop + noteSize / 2 + 24;
		var y2:Float = y1 + noteSize + 40;
		cmpTxtA.x = previewX + 14;
		cmpTxtA.y = y1 - 8;
		cmpTxtB.x = previewX + 14;
		cmpTxtB.y = y2 - 8;
		for (l in 0...4)
		{
			var a:FlxSprite = arrowSprite(noteSize, l, laneFill(entries[0], l), laneOut(entries[0], l));
			place(a, laneX(l), y1);
			notes.add(a);
			rowNotes.push(a);
			var b:FlxSprite = arrowSprite(noteSize, l, laneFill(other, l), laneOut(other, l));
			place(b, laneX(l), y2);
			notes.add(b);
			rowNotes.push(b);
		}
	}

	function resetFalls()
	{
		for (n in falls)
			destroyFall(n);
		falls = [];
		patIdx = 0;
		if (tplNote.length < 4) return;
		var v:Float = 260 * scrollSpeed;
		var gap:Float = beatT * v;
		var d:Float = gap * 0.9;
		var last:Float = 0;
		while (d < travelLen)
		{
			spawnNote(d, v);
			last = d;
			d += gap;
		}
		spawnT = Math.max(0, (last - travelLen + gap) / v);
	}

	function destroyFall(n:NSFall)
	{
		for (s in [n.head, n.barO, n.barF])
			if (s != null)
			{
				fallG.remove(s, true);
				s.destroy();
			}
	}

	function spawnNote(d:Float, v:Float)
	{
		if (tplNote.length < 4) return;
		var i:Int = patIdx % pattern.length;
		var l:Int = pattern[i];
		var hb:Float = showSustains ? holdPat[i] : 0;
		patIdx++;
		var hold:Float = hb * beatT * v;
		var barO:FlxSprite = null;
		var barF:FlxSprite = null;
		if (hold > 0)
		{
			barO = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			barO.color = laneOut(entries[0], l);
			barF = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			barF.color = laneFill(entries[0], l);
			fallG.add(barO);
			fallG.add(barF);
		}
		var head:FlxSprite = new FlxSprite().loadGraphicFromSprite(tplNote[l]);
		head.antialiasing = true;
		fallG.add(head);
		var n:NSFall = {
			lane: l,
			d: d,
			hold: hold,
			hit: false,
			head: head,
			barO: barO,
			barF: barF
		};
		falls.push(n);
		positionFall(n);
	}

	function positionFall(n:NSFall)
	{
		var x:Float = laneX(n.lane);
		if (n.head != null) place(n.head, x, recY + dirSign * n.d);
		if (n.barF == null) return;
		var start:Float = Math.max(n.d, 0);
		var len:Float = n.d >= 0 ? n.hold : n.hold + n.d;
		if (len <= 0.5)
		{
			n.barF.visible = false;
			n.barO.visible = false;
			return;
		}
		var bw:Float = Math.max(4, noteSize * 0.3);
		var st:Float = Math.max(2, noteSize * 0.055);
		n.barF.visible = true;
		n.barO.visible = true;
		n.barF.scale.set(bw, len);
		n.barF.updateHitbox();
		n.barO.scale.set(bw + st * 2, len + st);
		n.barO.updateHitbox();
		var top:Float = dirSign > 0 ? recY + start : recY - start - len;
		n.barF.x = x - n.barF.width / 2;
		n.barF.y = top;
		n.barO.x = x - n.barO.width / 2;
		n.barO.y = top - st / 2;
	}

	function hitLane(l:Int, dur:Float)
	{
		laneT[l] = Math.max(laneT[l], dur);
		popT[l] = Math.max(popT[l], 0.5);
		spawnRing(l);
	}

	function spawnRing(l:Int)
	{
		if (l >= ringTpl.length || ringTpl[l] == null) return;
		var r:FlxSprite = new FlxSprite().loadGraphicFromSprite(ringTpl[l]);
		r.antialiasing = true;
		place(r, laneX(l), recY);
		fxG.add(r);
		fx.push({
			spr: r,
			t: 0,
			dur: 0.38,
			s0: 0.75,
			s1: 1.45
		});
	}

	function stepFalls(dt:Float)
	{
		var v:Float = 260 * scrollSpeed;
		if (playing)
		{
			spawnT -= dt;
			while (spawnT <= 0)
			{
				spawnNote(travelLen + spawnT * v, v);
				spawnT += beatT;
			}
		}
		for (i in 0...4)
			laneHold[i] = false;
		var dead:Array<NSFall> = [];
		for (n in falls)
		{
			if (playing) n.d -= v * dt;
			if (!n.hit && n.d <= 0)
			{
				n.hit = true;
				if (n.head != null)
				{
					fallG.remove(n.head, true);
					n.head.destroy();
					n.head = null;
				}
				hitLane(n.lane, n.hold > 0 ? 0 : 0.16);
			}
			if (n.hit)
			{
				if (n.hold > 0 && n.d + n.hold > 0) laneHold[n.lane] = true;
				else
				{
					dead.push(n);
					continue;
				}
			}
			positionFall(n);
		}
		for (n in dead)
		{
			destroyFall(n);
			falls.remove(n);
		}
	}

	function stepFx(dt:Float)
	{
		var i:Int = fx.length;
		while (i > 0)
		{
			i--;
			var e:NSFx = fx[i];
			e.t += dt;
			var p:Float = e.t / e.dur;
			if (p >= 1)
			{
				fxG.remove(e.spr, true);
				e.spr.destroy();
				fx.splice(i, 1);
				continue;
			}
			var k:Float = 1 - Math.pow(1 - p, 3);
			var s:Float = e.s0 + (e.s1 - e.s0) * k;
			e.spr.scale.set(s, s);
			e.spr.alpha = 1 - p;
		}
	}

	function applyLaneStates(dt:Float)
	{
		for (l in 0...4)
		{
			if (laneT[l] > 0) laneT[l] -= dt;
			popT[l] = Math.max(0, popT[l] - dt * 3.5);
			var state:Int = 0;
			if (viewMode == 3 || laneT[l] > 0 || laneHold[l]) state = 2;
			else if (viewMode == 2 || heldLane == l) state = 1;
			var ps:Float = 1 + 0.18 * popT[l];
			if (state == 1) ps *= 0.92;
			if (l < rec.length)
				for (k in 0...3)
				{
					var s:FlxSprite = rec[l][k];
					s.visible = k == state;
					s.scale.set(ps, ps);
				}
		}
		for (i in 0...rowNotes.length)
		{
			var ps2:Float = 1 + 0.18 * popT[i % 4];
			rowNotes[i].scale.set(ps2, ps2);
		}
	}

	function handleMouse()
	{
		hoverLane = -1;
		if (showHelp || PsychUIInputText.focusOn != null)
		{
			heldLane = -1;
			return;
		}
		for (l in 0...stripeG.members.length)
		{
			var s:FlxSprite = stripeG.members[l];
			if (s != null && FlxG.mouse.overlaps(s)) hoverLane = l;
		}
		if (FlxG.mouse.justPressed)
		{
			for (l in 0...cardBorder.length)
				if (FlxG.mouse.overlaps(cardBorder[l])) selectLane(l);
			if (hoverLane >= 0)
			{
				selectLane(hoverLane);
				if (viewMode != 4)
				{
					heldLane = hoverLane;
					hitLane(hoverLane, 0.16);
				}
			}
		}
		if (!FlxG.mouse.pressed) heldLane = -1;
		if (FlxG.mouse.wheel != 0 && FlxG.mouse.x >= previewX && FlxG.mouse.x <= previewX + previewW && FlxG.mouse.y >= previewY && FlxG.mouse.y <= previewY + previewH)
			setZoom(viewZoom + FlxG.mouse.wheel * 0.1);
	}

	function stepSlide(dt:Float)
	{
		if (slideT >= 1 || uiBox == null || fileBox == null) return;
		slideT = Math.min(1, slideT + dt / 0.6);
		var e:Float = 1 - Math.pow(1 - slideT, 4);
		uiBox.x = FlxG.width - 430 + (1 - e) * 70;
		fileBox.y = FlxG.height - 180 + (1 - e) * 50;
	}

	function smoothVisuals(dt:Float)
	{
		var target:FlxColor = laneFill(entries[0], selLane);
		accent = FlxColor.interpolate(accent, target, Math.min(1, dt * 8));
		accentBar.color = accent;
		hdrTitle.color = FlxColor.interpolate(FlxColor.WHITE, accent, 0.35);
		for (l in 0...4)
		{
			var sel:Bool = l == selLane;
			var border:FlxColor = FlxColor.fromInt(l == hoverLane ? 0xFF54546A : 0xFF2A2A3A);
			cardBorder[l].color = sel ? accent : border;
			cardName[l].color = sel ? FlxColor.WHITE : FlxColor.fromInt(0xFF9A9AB0);
			if (l < stripeG.members.length && stripeG.members[l] != null)
			{
				var ta:Float = (sel ? 0.14 : 0.05) + (l == hoverLane ? 0.06 : 0);
				var s:FlxSprite = stripeG.members[l];
				s.alpha += (ta - s.alpha) * Math.min(1, dt * 12);
			}
		}
	}

	override function updatePreview(elapsed:Float)
	{
		if (!built) return;
		var dt:Float = Math.min(elapsed, 0.1);
		stepSlide(dt);
		handleMouse();
		if (viewMode == 0) stepFalls(dt);
		else
			for (i in 0...4)
				laneHold[i] = false;
		modeTimer += dt;
		if (viewMode == 3 && modeTimer >= 0.9)
		{
			modeTimer = 0;
			for (l in 0...4)
				spawnRing(l);
		}
		applyLaneStates(dt);
		stepFx(dt);
		smoothVisuals(dt);
		if (unsaved != lastUnsaved)
		{
			lastUnsaved = unsaved;
			refreshState();
		}
		if (statusT > 0)
		{
			statusT -= dt;
			if (statusT <= 0 && statusText != null) statusText.text = hintLine;
		}
	}

	function refreshState()
	{
		hdrState.text = modeNames[viewMode].toUpperCase() + '  |  ZOOM ' + Math.round(viewZoom * 100) + '%' + (fitted ? '  FIT' : '') + '\n' + (unsaved ? 'UNSAVED CHANGES' : 'SAVED');
		hdrState.color = unsaved ? 0xFFFFD166 : 0xFF7DFF9A;
	}

	function refreshHud()
	{
		if (!built || cardName.length < 4) return;
		var bad:Int = 0;
		for (l in 0...4)
		{
			var vf:Bool = isValidColor(str(keyF(l)));
			var vo:Bool = isValidColor(str(keyO(l)));
			if (!vf) bad++;
			if (!vo) bad++;
			var f:FlxColor = parseColor(str(keyF(l)));
			var o:FlxColor = parseColor(str(keyO(l)));
			var bf:FlxColor = vf ? f : FlxColor.fromInt(0xFFFF2255);
			var bo:FlxColor = vo ? o : FlxColor.fromInt(0xFFFF2255);
			cardFillSw[l].color = bf;
			cardOutSw[l].color = bo;
			cardFillTxt[l].text = 'FILL  ' + (vf ? str(keyF(l)).toUpperCase() : 'INVALID');
			cardOutTxt[l].text = 'OUT   ' + (vo ? str(keyO(l)).toUpperCase() : 'INVALID');
			var cr:Float = contrast(f, o);
			cardCrTxt[l].text = 'CR ' + Std.string(Math.round(cr * 10) / 10);
			cardCrTxt[l].color = cr >= 3 ? 0xFF7DFF9A : (cr >= 1.8 ? 0xFFFFD166 : 0xFFFF6B6B);
			if (l < swatchF.length)
			{
				swatchF[l].color = bf;
				swatchO[l].color = bo;
				laneLabels[l].color = bf;
			}
		}
		hdrInfo.text = 'Texture: ' + str('texture') + '    Splash: ' + str('splash') + '\nScale: ' + fmt(num('scale')) + '    Lane spacing: ' + Math.round(160 * num('scale')) + ' px    Antialiasing: ' + (val('antialiasing') == true ? 'on' : 'off') + (bad > 0 ? '    ' + bad + ' invalid color(s)' : '');
		hdrInfo.color = bad > 0 ? 0xFFFF6B6B : 0xFFB8B8C8;
		if (showJson) jsonText.text = Json.stringify(entries[0], null, '  ');
		lastUnsaved = unsaved;
		refreshState();
	}
}
