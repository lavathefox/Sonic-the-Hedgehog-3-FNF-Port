package states.editors.sonic;

import haxe.Json;
import flash.net.FileFilter;
import openfl.display.Shape;
import openfl.display.Graphics;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.group.FlxSpriteGroup;

import states.editors.content.FileDialogHandler;
import states.editors.content.Prompt;
import states.editors.SonicEditorMenu;

typedef PhysPiece =
{
	var kind:String;
	var x1:Int;
	var y1:Int;
	var x2:Int;
	var y2:Int;
	var back:Bool;
	var cx:Int;
	var cy:Int;
	var r:Int;
	var deg:Float;
	var flip:Bool;
}

typedef PhysPix =
{
	var x0:Int;
	var h:Array<Null<Int>>;
}

typedef PhysLoop =
{
	var x:Int;
	var gy:Int;
	var r:Int;
	var th:Int;
	var ga:Float;
	var gw:Float;
}

typedef PhysWall =
{
	var x:Int;
	var w:Int;
}

typedef PhysBlock =
{
	var x:Int;
	var y:Int;
	var w:Int;
	var h:Int;
}

typedef PhysRing =
{
	var x:Float;
	var y:Float;
}

typedef PhysData =
{
	var worldWidth:Int;
	var killFloorY:Int;
	var groundDepth:Int;
	var loopSnapToGround:Bool;
	var spawnX:Int;
	var spawnY:Int;
	var imageKey:String;
	var imageAnim:String;
	var imageX:Int;
	var imageY:Int;
	var imageScale:Float;
	var pieces:Array<PhysPiece>;
	var pix:Array<PhysPix>;
	var loops:Array<PhysLoop>;
	var walls:Array<PhysWall>;
	var blocks:Array<PhysBlock>;
	var rings:Array<PhysRing>;
}

typedef PhysSlot =
{
	var label:String;
	var get:Void->Float;
	var set:Float->Void;
	var min:Float;
}

typedef PhysSelection =
{
	var type:String;
	var idx:Int;
}

typedef PhysHandle =
{
	var id:String;
	var x:Float;
	var y:Float;
}

typedef PhysStepBinding =
{
	var w:PsychUINumericStepper;
	var apply:Float->Void;
	var undo:Bool;
}

typedef PhysBoxBinding =
{
	var w:PsychUICheckBox;
	var apply:Bool->Void;
	var undo:Bool;
}

typedef PhysWorldSync =
{
	var w:PsychUINumericStepper;
	var get:Void->Float;
}

class StagePhysicsEditorState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	static inline var PANEL_W:Int = 400;
	static inline var BOTTOM_H:Int = 64;
	static inline var SLOT_COUNT:Int = 6;

	var phys:PhysData;
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];
	var propCooldown:Float = 0;
	var unsaved:Bool = false;
	var loading:Bool = false;
	var redraw:Bool = true;

	var heights:Map<Int, Int> = new Map();
	var colors:Map<Int, Int> = new Map();

	var camX:Float = 0;
	var camY:Float = 0;
	var zoom:Float = 1;
	var cw:Int = 0;
	var ch:Int = 0;
	var lastMX:Float = 0;
	var lastMY:Float = 0;
	var hoverX:Int = 0;
	var hoverY:Int = 0;

	var tool:String = 'select';
	var selType:String = '';
	var selIdx:Int = -1;
	var mode:String = '';
	var handleId:String = '';
	var startX:Int = 0;
	var startY:Int = 0;
	var curX:Int = 0;
	var curY:Int = 0;
	var moved:Bool = false;
	var origNums:Array<Float> = [];
	var origPix:Array<Null<Int>> = null;
	var pixStroke:Map<Int, Int> = null;
	var pixLastX:Int = 0;
	var pixLastY:Int = 0;

	var gridSnap:Int = 1;
	var ringSpacing:Int = 24;
	var newBack:Bool = false;
	var newFlip:Bool = false;
	var newArcR:Int = 106;
	var newArcDeg:Int = 72;
	var newLoopR:Int = 93;
	var newLoopTh:Int = 16;
	var showGrid:Bool = true;
	var showImage:Bool = true;
	var showTerrain:Bool = true;
	var showRings:Bool = true;

	var camCanvas:FlxCamera;
	var overlay:FlxSprite;
	var stageSprite:FlxSprite;
	var shape:Shape;
	var fileDialog:FileDialogHandler;
	var uiBox:PsychUIBox;
	var statusText:FlxText;
	var infoText:FlxText;
	var helpText:FlxText;
	var lastInfo:String = '';

	var slotLabels:Array<FlxText> = [];
	var slotSteps:Array<PsychUINumericStepper> = [];
	var backBox:PsychUICheckBox;
	var flipBox:PsychUICheckBox;
	var propInfo:FlxText;
	var bakeButton:PsychUIButton;
	var stepBindings:Array<PhysStepBinding> = [];
	var boxBindings:Array<PhysBoxBinding> = [];
	var imageKeyInput:PsychUIInputText;
	var imageAnimInput:PsychUIInputText;
	var gridBox:PsychUICheckBox;
	var snapBox:PsychUICheckBox;
	var worldSync:Array<PhysWorldSync> = [];

	override function create()
	{
		phys = defaultData();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Stage Physics Editor', null);
		#end

		cw = FlxG.width - PANEL_W - 20;
		ch = FlxG.height - BOTTOM_H;

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF202030);
		bg.scrollFactor.set();
		add(bg);

		camCanvas = new FlxCamera(0, 0, cw, ch);
		camCanvas.bgColor = 0xFF0E0E16;
		FlxG.cameras.add(camCanvas, false);

		overlay = new FlxSprite(0, 0);
		overlay.makeGraphic(cw, ch, FlxColor.TRANSPARENT, true);
		overlay.scrollFactor.set();
		overlay.cameras = [camCanvas];
		add(overlay);

		shape = new Shape();

		fileDialog = new FileDialogHandler();
		add(fileDialog);

		buildUI();

		statusText = new FlxText(10, ch + 4, cw - 20, 'Stage Physics Editor', 14);
		statusText.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		statusText.scrollFactor.set();
		add(statusText);

		infoText = new FlxText(10, ch + 24, cw - 20, '', 14);
		infoText.setFormat(Paths.font('vcr.ttf'), 14, 0xFFB0D0FF, LEFT);
		infoText.scrollFactor.set();
		add(infoText);

		helpText = new FlxText(10, ch + 44, cw - 20, 'V Select  1 Flat  2 Slope  3 Arc  4 Loop  5 Wall  6 Block  7 Ring  8 Pixel  9 Spawn  |  Wheel Zoom  MMB/Space Pan  WASD Pan  Del Delete  Ctrl+Z/Y/D/S', 11);
		helpText.setFormat(Paths.font('vcr.ttf'), 11, 0xFF9090A0, LEFT);
		helpText.scrollFactor.set();
		add(helpText);

		FlxG.mouse.visible = true;

		rebuildTerrain();
		loadStageImage();
		resetView();
		syncWorldUI();
		refreshInspector();
		super.create();
	}

	function defaultData():PhysData
	{
		return {
			worldWidth: 17240,
			killFloorY: 3000,
			groundDepth: 192,
			loopSnapToGround: true,
			spawnX: 226,
			spawnY: 329,
			imageKey: 'angelstage/AngelIslandAct',
			imageAnim: 'aizIdle',
			imageX: 0,
			imageY: 0,
			imageScale: 1,
			pieces: [],
			pix: [],
			loops: [],
			walls: [{x: 5, w: 10}, {x: 17230, w: 10}],
			blocks: [],
			rings: []
		};
	}

	function newPiece(kind:String):PhysPiece
	{
		return {
			kind: kind,
			x1: 0,
			y1: 0,
			x2: 0,
			y2: 0,
			back: false,
			cx: 0,
			cy: 0,
			r: newArcR,
			deg: newArcDeg,
			flip: newFlip
		};
	}

	function numOf(v:Dynamic, def:Float):Float
	{
		if (v == null) return def;
		var f:Float = Std.parseFloat(Std.string(v));
		return Math.isNaN(f) ? def : f;
	}

	function fieldOf(o:Dynamic, key:String, def:Float):Float
	{
		if (o == null || !Reflect.hasField(o, key)) return def;
		return numOf(Reflect.field(o, key), def);
	}

	function boolOf(o:Dynamic, key:String, def:Bool):Bool
	{
		if (o == null || !Reflect.hasField(o, key)) return def;
		return Reflect.field(o, key) == true;
	}

	function toPiece(o:Dynamic):PhysPiece
	{
		var kind:String = Reflect.hasField(o, 'kind') ? Std.string(Reflect.field(o, 'kind')) : 'flat';
		return {
			kind: kind,
			x1: Math.round(fieldOf(o, 'x1', 0)),
			y1: Math.round(fieldOf(o, 'y1', 0)),
			x2: Math.round(fieldOf(o, 'x2', 0)),
			y2: Math.round(fieldOf(o, 'y2', 0)),
			back: boolOf(o, 'back', false),
			cx: Math.round(fieldOf(o, 'cx', 0)),
			cy: Math.round(fieldOf(o, 'cy', 0)),
			r: Math.round(fieldOf(o, 'r', 106)),
			deg: fieldOf(o, 'deg', 72),
			flip: boolOf(o, 'flip', false)
		};
	}

	function toPix(o:Dynamic):PhysPix
	{
		var h:Array<Null<Int>> = [];
		if (Reflect.hasField(o, 'runs'))
		{
			var runs:Array<Dynamic> = cast Reflect.field(o, 'runs');
			for (run in runs)
			{
				if (run == null) continue;
				var r:Array<Dynamic> = cast run;
				var v:Dynamic = r[0];
				var n:Int = Math.round(numOf(r[1], 0));
				var hv:Null<Int> = Std.isOfType(v, Bool) || v == null ? null : Math.round(numOf(v, 0));
				for (_ in 0...n)
					h.push(hv);
			}
		}
		else if (Reflect.hasField(o, 'h'))
		{
			var src:Array<Dynamic> = cast Reflect.field(o, 'h');
			for (v in src)
				h.push(v == null ? null : Math.round(numOf(v, 0)));
		}
		return {x0: Math.round(fieldOf(o, 'x0', 0)), h: h};
	}

	function toLoop(o:Dynamic):PhysLoop
	{
		return {
			x: Math.round(fieldOf(o, 'x', 0)),
			gy: Math.round(fieldOf(o, 'gy', 0)),
			r: Math.round(fieldOf(o, 'r', 93)),
			th: Math.round(fieldOf(o, 'th', 16)),
			ga: fieldOf(o, 'ga', 0),
			gw: fieldOf(o, 'gw', 0)
		};
	}

	function toWall(o:Dynamic):PhysWall
	{
		return {x: Math.round(fieldOf(o, 'x', 0)), w: Math.round(fieldOf(o, 'w', 10))};
	}

	function toBlock(o:Dynamic):PhysBlock
	{
		return {
			x: Math.round(fieldOf(o, 'x', 0)),
			y: Math.round(fieldOf(o, 'y', 0)),
			w: Math.round(fieldOf(o, 'w', 16)),
			h: Math.round(fieldOf(o, 'h', 16))
		};
	}

	function toRing(o:Dynamic):PhysRing
	{
		return {x: fieldOf(o, 'x', 0), y: fieldOf(o, 'y', 0)};
	}

	function asList(v:Dynamic):Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		if (v == null || !Std.isOfType(v, Array)) return out;
		var src:Array<Dynamic> = cast v;
		for (o in src)
			if (o != null) out.push(o);
		return out;
	}

	function listOf(o:Dynamic, key:String):Array<Dynamic>
	{
		if (o == null || !Reflect.hasField(o, key)) return [];
		return asList(Reflect.field(o, key));
	}

	function normalize(d:Dynamic):PhysData
	{
		var out:PhysData = defaultData();
		out.walls = [];
		out.worldWidth = Math.round(fieldOf(d, 'worldWidth', out.worldWidth));
		out.killFloorY = Math.round(fieldOf(d, 'killFloorY', out.killFloorY));
		out.groundDepth = Math.round(fieldOf(d, 'groundDepth', out.groundDepth));
		out.loopSnapToGround = boolOf(d, 'loopSnapToGround', out.loopSnapToGround);
		out.spawnX = Math.round(fieldOf(d, 'spawnX', out.spawnX));
		out.spawnY = Math.round(fieldOf(d, 'spawnY', out.spawnY));
		out.imageX = Math.round(fieldOf(d, 'imageX', out.imageX));
		out.imageY = Math.round(fieldOf(d, 'imageY', out.imageY));
		out.imageScale = fieldOf(d, 'imageScale', out.imageScale);
		if (Reflect.hasField(d, 'imageKey')) out.imageKey = Std.string(Reflect.field(d, 'imageKey'));
		if (Reflect.hasField(d, 'imageAnim')) out.imageAnim = Std.string(Reflect.field(d, 'imageAnim'));
		for (o in listOf(d, 'pieces')) out.pieces.push(toPiece(o));
		for (o in listOf(d, 'pix')) out.pix.push(toPix(o));
		for (o in listOf(d, 'loops')) out.loops.push(toLoop(o));
		for (o in listOf(d, 'walls')) out.walls.push(toWall(o));
		for (o in listOf(d, 'blocks')) out.blocks.push(toBlock(o));
		for (o in listOf(d, 'rings')) out.rings.push(toRing(o));
		return out;
	}

	function buildUI()
	{
		uiBox = new PsychUIBox(FlxG.width - PANEL_W - 10, 10, PANEL_W, FlxG.height - 20, ['Tools', 'Props', 'World', 'File']);
		uiBox.scrollFactor.set();

		buildToolsTab(uiBox.getTab('Tools').menu);
		buildPropsTab(uiBox.getTab('Props').menu);
		buildWorldTab(uiBox.getTab('World').menu);
		buildFileTab(uiBox.getTab('File').menu);

		add(uiBox);
	}

	function addStep(tab:FlxSpriteGroup, x:Float, y:Float, label:String, def:Float, step:Float, decimals:Int, apply:Float->Void, undo:Bool = false):PsychUINumericStepper
	{
		tab.add(new FlxText(x, y, 0, label));
		var st:PsychUINumericStepper = new PsychUINumericStepper(x, y + 14, step, def, -99999, 99999, decimals);
		tab.add(st);
		stepBindings.push({w: st, apply: apply, undo: undo});
		return st;
	}

	function addBox(tab:FlxSpriteGroup, x:Float, y:Float, label:String, def:Bool, apply:Bool->Void, undo:Bool = false):PsychUICheckBox
	{
		var cb:PsychUICheckBox = new PsychUICheckBox(x, y, label, 180);
		cb.checked = def;
		tab.add(cb);
		boxBindings.push({w: cb, apply: apply, undo: undo});
		return cb;
	}

	function buildToolsTab(tab:FlxSpriteGroup)
	{
		var tools:Array<Array<String>> = [
			['select', 'Select V'],
			['flat', 'Flat 1'],
			['slope', 'Slope 2'],
			['arc', 'Arc 3'],
			['loop', 'Loop 4'],
			['wall', 'Wall 5'],
			['block', 'Block 6'],
			['ring', 'Ring 7'],
			['pixel', 'Pixel 8'],
			['spawn', 'Spawn 9']
		];
		for (i in 0...tools.length)
		{
			var id:String = tools[i][0];
			tab.add(new PsychUIButton(10 + (i % 4) * 95, 15 + Std.int(i / 4) * 28, tools[i][1], function() setTool(id)));
		}

		addBox(tab, 10, 100, 'New slopes: back layer', false, function(v:Bool) newBack = v);
		addBox(tab, 200, 100, 'New arcs: flip', false, function(v:Bool) newFlip = v);

		addStep(tab, 10, 130, 'Grid snap', 1, 1, 0, function(v:Float) gridSnap = Std.int(Math.max(1, Math.round(v))));
		addStep(tab, 200, 130, 'Ring spacing', 24, 1, 0, function(v:Float) ringSpacing = Std.int(Math.max(2, Math.round(v))));
		addStep(tab, 10, 175, 'New arc radius', 106, 1, 0, function(v:Float) newArcR = Std.int(Math.max(1, Math.round(v))));
		addStep(tab, 200, 175, 'New arc degrees', 72, 1, 0, function(v:Float) newArcDeg = Std.int(Math.max(1, Math.round(v))));
		addStep(tab, 10, 220, 'New loop radius', 93, 1, 0, function(v:Float) newLoopR = Std.int(Math.max(1, Math.round(v))));
		addStep(tab, 200, 220, 'New loop thickness', 16, 1, 0, function(v:Float) newLoopTh = Std.int(Math.max(1, Math.round(v))));

		gridBox = addBox(tab, 10, 275, 'Show grid', true, function(v:Bool)
		{
			showGrid = v;
			redraw = true;
		});
		addBox(tab, 200, 275, 'Show image', true, function(v:Bool)
		{
			showImage = v;
			redraw = true;
		});
		addBox(tab, 10, 300, 'Show collision', true, function(v:Bool)
		{
			showTerrain = v;
			redraw = true;
		});
		addBox(tab, 200, 300, 'Show rings', true, function(v:Bool)
		{
			showRings = v;
			redraw = true;
		});

		tab.add(new PsychUIButton(10, 340, 'Undo', undo));
		tab.add(new PsychUIButton(105, 340, 'Redo', redo));
		tab.add(new PsychUIButton(200, 340, 'Delete', deleteSel));
		tab.add(new PsychUIButton(295, 340, 'Duplicate', duplicateSel));
		tab.add(new PsychUIButton(10, 370, 'Reset View', resetView));
		tab.add(new PsychUIButton(105, 370, 'Clear All', clearAll));
	}

	function buildPropsTab(tab:FlxSpriteGroup)
	{
		propInfo = new FlxText(10, 10, PANEL_W - 30, 'Nothing selected', 12);
		tab.add(propInfo);

		for (i in 0...SLOT_COUNT)
		{
			var cx:Float = 10 + (i % 2) * 190;
			var cy:Float = 40 + Std.int(i / 2) * 45;
			var lbl:FlxText = new FlxText(cx, cy, 0, '');
			var st:PsychUINumericStepper = new PsychUINumericStepper(cx, cy + 14, 1, 0, -99999, 99999, i >= 4 ? 1 : 0);
			tab.add(lbl);
			tab.add(st);
			slotLabels.push(lbl);
			slotSteps.push(st);
		}

		backBox = new PsychUICheckBox(10, 185, 'Back layer (behind character)', 300);
		flipBox = new PsychUICheckBox(10, 185, 'Flip arc', 300);
		tab.add(backBox);
		tab.add(flipBox);

		tab.add(new PsychUIButton(10, 225, 'Delete', deleteSel));
		tab.add(new PsychUIButton(105, 225, 'Duplicate', duplicateSel));
		bakeButton = new PsychUIButton(200, 225, 'To Pixels', bakeSel);
		tab.add(bakeButton);
	}

	function worldStep(tab:FlxSpriteGroup, x:Float, y:Float, label:String, step:Float, decimals:Int, get:Void->Float, apply:Float->Void)
	{
		var st:PsychUINumericStepper = addStep(tab, x, y, label, get(), step, decimals, apply, true);
		worldSync.push({w: st, get: get});
	}

	function buildWorldTab(tab:FlxSpriteGroup)
	{
		worldStep(tab, 10, 15, 'World width', 10, 0, function():Float return phys.worldWidth, function(v:Float) phys.worldWidth = Math.round(v));
		worldStep(tab, 200, 15, 'Kill floor Y', 10, 0, function():Float return phys.killFloorY, function(v:Float) phys.killFloorY = Math.round(v));
		worldStep(tab, 10, 60, 'Ground depth', 1, 0, function():Float return phys.groundDepth, function(v:Float) phys.groundDepth = Std.int(Math.max(1, Math.round(v))));
		snapBox = addBox(tab, 200, 76, 'Loops snap to ground', phys.loopSnapToGround, function(v:Bool) phys.loopSnapToGround = v, true);
		worldStep(tab, 10, 105, 'Spawn X', 1, 0, function():Float return phys.spawnX, function(v:Float) phys.spawnX = Math.round(v));
		worldStep(tab, 200, 105, 'Spawn Y', 1, 0, function():Float return phys.spawnY, function(v:Float) phys.spawnY = Math.round(v));

		tab.add(new FlxText(10, 160, 0, 'Stage image (images/ path, no extension)'));
		imageKeyInput = new PsychUIInputText(10, 178, 370, phys.imageKey, 8);
		tab.add(imageKeyInput);
		tab.add(new FlxText(10, 208, 0, 'Animation prefix (empty = static)'));
		imageAnimInput = new PsychUIInputText(10, 226, 370, phys.imageAnim, 8);
		tab.add(imageAnimInput);

		worldStep(tab, 10, 260, 'Image X', 1, 0, function():Float return phys.imageX, function(v:Float) phys.imageX = Math.round(v));
		worldStep(tab, 200, 260, 'Image Y', 1, 0, function():Float return phys.imageY, function(v:Float) phys.imageY = Math.round(v));
		worldStep(tab, 10, 305, 'Image scale', 0.1, 2, function():Float return phys.imageScale, function(v:Float) phys.imageScale = v <= 0 ? 1 : v);
		tab.add(new PsychUIButton(200, 319, 'Load Image', function()
		{
			phys.imageKey = imageKeyInput.text;
			phys.imageAnim = imageAnimInput.text;
			loadStageImage();
		}));
	}

	function buildFileTab(tab:FlxSpriteGroup)
	{
		tab.add(new PsychUIButton(10, 15, 'Save JSON', saveProject));
		tab.add(new PsychUIButton(105, 15, 'Load JSON', loadProject));
		tab.add(new PsychUIButton(200, 15, 'Export Lua', exportLua));
		tab.add(new PsychUIButton(295, 15, 'Export Rings', exportRings));
		tab.add(new PsychUIButton(10, 50, 'Import Lua', importLua));
		tab.add(new PsychUIButton(105, 50, 'Import Rings', importRings));

		tab.add(new FlxText(10, 95, PANEL_W - 30, 'JSON keeps the whole project.\nExport Lua writes pieces, loops, wallList, blocks and pixPieces in the same format as the stage script.\nExport Rings writes x,y per line.\nImport Lua reads those same tables from an existing script.', 12));
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		if (loading) return;

		for (i in 0...slotSteps.length)
		{
			if (sender == slotSteps[i])
			{
				applySlot(i);
				return;
			}
		}

		if (sender == backBox)
		{
			if (selType == 'piece' && selIdx >= 0 && selIdx < phys.pieces.length)
			{
				pushUndoThrottled();
				phys.pieces[selIdx].back = backBox.checked;
				changed();
			}
			return;
		}
		if (sender == flipBox)
		{
			if (selType == 'piece' && selIdx >= 0 && selIdx < phys.pieces.length)
			{
				pushUndoThrottled();
				phys.pieces[selIdx].flip = flipBox.checked;
				changed();
			}
			return;
		}

		for (b in stepBindings)
		{
			if (b.w == sender)
			{
				if (b.undo) pushUndoThrottled();
				b.apply(b.w.value);
				if (b.undo) changed();
				else redraw = true;
				return;
			}
		}
		for (b in boxBindings)
		{
			if (b.w == sender)
			{
				if (b.undo) pushUndoThrottled();
				b.apply(b.w.checked);
				if (b.undo) changed();
				else redraw = true;
				return;
			}
		}
	}

	function syncWorldUI()
	{
		loading = true;
		for (b in worldSync)
			b.w.value = b.get();
		if (snapBox != null) snapBox.checked = phys.loopSnapToGround;
		if (imageKeyInput != null) imageKeyInput.text = phys.imageKey;
		if (imageAnimInput != null) imageAnimInput.text = phys.imageAnim;
		loading = false;
	}

	function setStatus(msg:String)
	{
		if (statusText != null) statusText.text = msg;
	}

	function setTool(t:String)
	{
		tool = t;
		redraw = true;
	}

	function snapI(v:Float):Int
	{
		return Math.round(v / gridSnap) * gridSnap;
	}

	function sx(wx:Float):Float
	{
		return (wx - camX) * zoom;
	}

	function sy(wy:Float):Float
	{
		return (wy - camY) * zoom;
	}

	function resetView()
	{
		zoom = 1;
		camX = phys.spawnX - cw / 2;
		camY = phys.spawnY - ch / 2;
		redraw = true;
	}

	function zoomAt(mx:Float, my:Float, factor:Float)
	{
		var wx:Float = mx / zoom + camX;
		var wy:Float = my / zoom + camY;
		zoom = Math.max(0.05, Math.min(12, zoom * factor));
		camX = wx - mx / zoom;
		camY = wy - my / zoom;
		redraw = true;
	}

	function pieceColumns(p:PhysPiece, cb:Int->Int->Void)
	{
		if (p.kind == 'arc')
		{
			var last:Int = Math.floor(p.r * Math.sin(p.deg * Math.PI / 180));
			for (i in 0...last)
			{
				var x:Int = p.flip ? (p.cx - 1 - i) : (p.cx + i);
				var dx:Float = x + 0.5 - p.cx;
				var inner:Float = p.r * p.r - dx * dx;
				if (inner < 0) inner = 0;
				cb(x, Math.floor(p.cy + Math.sqrt(inner) + 0.5));
			}
		}
		else
		{
			var span:Int = p.x2 - p.x1;
			if (span <= 0) return;
			for (x in p.x1...p.x2)
			{
				var t:Float = (x + 0.5 - p.x1) / span;
				cb(x, Math.floor(p.y1 + (p.y2 - p.y1) * t + 0.5));
			}
		}
	}

	function rebuildTerrain()
	{
		heights = new Map();
		colors = new Map();
		for (p in phys.pieces)
		{
			var c:Int = p.kind == 'arc' ? 0x00FFFF : (p.kind == 'flat' ? 0xFF00FF : 0x00FFFF);
			if (p.kind != 'arc' && p.back) c = 0xFFA000;
			pieceColumns(p, function(x:Int, h:Int)
			{
				heights.set(x, h);
				colors.set(x, c);
			});
		}
		for (q in phys.pix)
		{
			for (i in 0...q.h.length)
			{
				var h:Null<Int> = q.h[i];
				if (h != null)
				{
					heights.set(q.x0 + i, h);
					colors.set(q.x0 + i, 0x00FF00);
				}
			}
		}
	}

	function angleAt(x:Int):Float
	{
		var a:Null<Int> = heights.get(x - 3);
		var b:Null<Int> = heights.get(x + 3);
		if (a != null && b != null && Math.abs(b - a) <= 18)
			return Math.atan2(a - b, 6) * 180 / Math.PI;
		return 0;
	}

	function loopGY(l:PhysLoop):Int
	{
		if (phys.loopSnapToGround)
		{
			var h:Null<Int> = heights.get(l.x);
			if (h != null) return h;
		}
		return l.gy;
	}

	function inLoopGap(l:PhysLoop, dx:Float, dy:Float):Bool
	{
		if (l.gw <= 0) return false;
		var a:Float = Math.atan2(dx, dy) * 180 / Math.PI - l.ga;
		a = ((a + 180) % 360 + 360) % 360 - 180;
		return Math.abs(a) <= l.gw / 2;
	}

	function changed()
	{
		unsaved = true;
		rebuildTerrain();
		redraw = true;
	}

	function snapshot():String
	{
		return Json.stringify(phys);
	}

	function pushUndo()
	{
		undoStack.push(snapshot());
		if (undoStack.length > 120) undoStack.shift();
		redoStack = [];
	}

	function pushUndoThrottled()
	{
		if (propCooldown <= 0) pushUndo();
		propCooldown = 0.6;
	}

	function restore(s:String)
	{
		phys = normalize(Json.parse(s));
		selType = '';
		selIdx = -1;
		unsaved = true;
		rebuildTerrain();
		syncWorldUI();
		refreshInspector();
		redraw = true;
	}

	function undo()
	{
		if (undoStack.length == 0) return;
		redoStack.push(snapshot());
		restore(undoStack.pop());
		setStatus('Undo');
	}

	function redo()
	{
		if (redoStack.length == 0) return;
		undoStack.push(snapshot());
		restore(redoStack.pop());
		setStatus('Redo');
	}

	function selValid():Bool
	{
		switch (selType)
		{
			case 'piece': return selIdx >= 0 && selIdx < phys.pieces.length;
			case 'pix': return selIdx >= 0 && selIdx < phys.pix.length;
			case 'loop': return selIdx >= 0 && selIdx < phys.loops.length;
			case 'wall': return selIdx >= 0 && selIdx < phys.walls.length;
			case 'block': return selIdx >= 0 && selIdx < phys.blocks.length;
			case 'ring': return selIdx >= 0 && selIdx < phys.rings.length;
			case 'spawn': return true;
			default: return false;
		}
	}

	function selectLast(type:String, count:Int)
	{
		selType = type;
		selIdx = count - 1;
		refreshInspector();
	}

	function deleteSel()
	{
		if (!selValid() || selType == 'spawn') return;
		pushUndo();
		switch (selType)
		{
			case 'piece': phys.pieces.splice(selIdx, 1);
			case 'pix': phys.pix.splice(selIdx, 1);
			case 'loop': phys.loops.splice(selIdx, 1);
			case 'wall': phys.walls.splice(selIdx, 1);
			case 'block': phys.blocks.splice(selIdx, 1);
			case 'ring': phys.rings.splice(selIdx, 1);
		}
		selType = '';
		selIdx = -1;
		changed();
		refreshInspector();
	}

	function clone(o:Dynamic):Dynamic
	{
		return Json.parse(Json.stringify(o));
	}

	function duplicateSel()
	{
		if (!selValid() || selType == 'spawn') return;
		pushUndo();
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = clone(phys.pieces[selIdx]);
				p.x1 += 16;
				p.x2 += 16;
				p.cx += 16;
				phys.pieces.push(p);
				selectLast('piece', phys.pieces.length);
			case 'pix':
				var q:PhysPix = clone(phys.pix[selIdx]);
				q.x0 += 16;
				phys.pix.push(q);
				selectLast('pix', phys.pix.length);
			case 'loop':
				var l:PhysLoop = clone(phys.loops[selIdx]);
				l.x += 32;
				phys.loops.push(l);
				selectLast('loop', phys.loops.length);
			case 'wall':
				var w:PhysWall = clone(phys.walls[selIdx]);
				w.x += 16;
				phys.walls.push(w);
				selectLast('wall', phys.walls.length);
			case 'block':
				var b:PhysBlock = clone(phys.blocks[selIdx]);
				b.x += 16;
				phys.blocks.push(b);
				selectLast('block', phys.blocks.length);
			case 'ring':
				var r:PhysRing = clone(phys.rings[selIdx]);
				r.x += 24;
				phys.rings.push(r);
				selectLast('ring', phys.rings.length);
		}
		changed();
	}

	function bakeSel()
	{
		if (selType != 'piece' || !selValid()) return;
		var p:PhysPiece = phys.pieces[selIdx];
		var map:Map<Int, Int> = new Map();
		var minX:Int = 999999999;
		var maxX:Int = -999999999;
		pieceColumns(p, function(x:Int, h:Int)
		{
			map.set(x, h);
			if (x < minX) minX = x;
			if (x > maxX) maxX = x;
		});
		if (maxX < minX) return;
		pushUndo();
		var h:Array<Null<Int>> = [];
		for (x in minX...maxX + 1)
			h.push(map.exists(x) ? map.get(x) : null);
		phys.pieces.splice(selIdx, 1);
		phys.pix.push({x0: minX, h: h});
		selectLast('pix', phys.pix.length);
		changed();
		setStatus(p.back ? 'Converted to pixels (back layer flag is not kept)' : 'Converted to pixels');
	}

	function clearAll()
	{
		pushUndo();
		phys.pieces = [];
		phys.pix = [];
		phys.loops = [];
		phys.walls = [];
		phys.blocks = [];
		phys.rings = [];
		selType = '';
		selIdx = -1;
		changed();
		refreshInspector();
		setStatus('Cleared everything');
	}

	function slot(label:String, g:Void->Float, s:Float->Void, min:Float = -99999):PhysSlot
	{
		return {label: label, get: g, set: s, min: min};
	}

	function slotR(label:String, obj:Dynamic, field:String, whole:Bool = true, min:Float = -99999):PhysSlot
	{
		return slot(label, function():Float
		{
			return numOf(Reflect.field(obj, field), 0);
		}, function(v:Float)
		{
			Reflect.setField(obj, field, whole ? Math.round(v) : v);
		}, min);
	}

	function curSlots():Array<PhysSlot>
	{
		var out:Array<PhysSlot> = [null, null, null, null, null, null];
		if (!selValid()) return out;
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				if (p.kind == 'arc')
				{
					out[0] = slotR('Center X', p, 'cx');
					out[1] = slotR('Center Y', p, 'cy');
					out[2] = slotR('Radius', p, 'r', true, 1);
					out[4] = slotR('Degrees', p, 'deg', false, 1);
				}
				else if (p.kind == 'flat')
				{
					out[0] = slotR('X1', p, 'x1');
					out[1] = slot('Y', function():Float
					{
						return p.y1;
					}, function(v:Float)
					{
						p.y1 = Math.round(v);
						p.y2 = Math.round(v);
					});
					out[2] = slotR('X2', p, 'x2');
				}
				else
				{
					out[0] = slotR('X1', p, 'x1');
					out[1] = slotR('Y1', p, 'y1');
					out[2] = slotR('X2', p, 'x2');
					out[3] = slotR('Y2', p, 'y2');
				}
			case 'pix':
				out[0] = slotR('Start X', phys.pix[selIdx], 'x0');
			case 'loop':
				var l:PhysLoop = phys.loops[selIdx];
				out[0] = slotR('X', l, 'x');
				out[1] = slotR('Ground Y', l, 'gy');
				out[2] = slotR('Radius', l, 'r', true, 1);
				out[3] = slotR('Thickness', l, 'th', true, 1);
				out[4] = slotR('Gap angle', l, 'ga', false);
				out[5] = slotR('Gap width', l, 'gw', false, 0);
			case 'wall':
				out[0] = slotR('X', phys.walls[selIdx], 'x');
				out[1] = slotR('Width', phys.walls[selIdx], 'w', true, 1);
			case 'block':
				var b:PhysBlock = phys.blocks[selIdx];
				out[0] = slotR('X', b, 'x');
				out[1] = slotR('Y', b, 'y');
				out[2] = slotR('Width', b, 'w', true, 1);
				out[3] = slotR('Height', b, 'h', true, 1);
			case 'ring':
				out[0] = slotR('X', phys.rings[selIdx], 'x', false);
				out[1] = slotR('Y', phys.rings[selIdx], 'y', false);
			case 'spawn':
				out[0] = slot('Spawn X', function():Float
				{
					return phys.spawnX;
				}, function(v:Float)
				{
					phys.spawnX = Math.round(v);
				});
				out[1] = slot('Spawn Y', function():Float
				{
					return phys.spawnY;
				}, function(v:Float)
				{
					phys.spawnY = Math.round(v);
				});
		}
		return out;
	}

	function applySlot(i:Int)
	{
		var s:Array<PhysSlot> = curSlots();
		var d:PhysSlot = s[i];
		if (d == null) return;
		pushUndoThrottled();
		d.set(Math.max(d.min, slotSteps[i].value));
		changed();
		if (selType == 'spawn') syncWorldUI();
	}

	function describeSel():String
	{
		if (!selValid()) return 'Nothing selected';
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				return p.kind.toUpperCase() + ' #' + selIdx + (p.kind != 'arc' && p.back ? '  (back layer)' : '');
			case 'pix':
				return 'PIXELS #' + selIdx + '  (' + phys.pix[selIdx].h.length + ' columns)';
			case 'loop':
				return 'LOOP #' + selIdx;
			case 'wall':
				return 'WALL #' + selIdx;
			case 'block':
				return 'BLOCK #' + selIdx;
			case 'ring':
				return 'RING #' + selIdx;
			case 'spawn':
				return 'SPAWN POINT';
		}
		return '';
	}

	function refreshInspector()
	{
		if (slotSteps.length == 0) return;
		loading = true;
		var s:Array<PhysSlot> = curSlots();
		for (i in 0...SLOT_COUNT)
		{
			var d:PhysSlot = s[i];
			slotLabels[i].exists = d != null;
			slotSteps[i].exists = d != null;
			if (d != null)
			{
				slotLabels[i].text = d.label;
				slotSteps[i].value = d.get();
			}
		}
		var isSlope:Bool = selType == 'piece' && selValid() && phys.pieces[selIdx].kind == 'slope';
		var isArc:Bool = selType == 'piece' && selValid() && phys.pieces[selIdx].kind == 'arc';
		backBox.exists = isSlope;
		flipBox.exists = isArc;
		if (isSlope) backBox.checked = phys.pieces[selIdx].back;
		if (isArc) flipBox.checked = phys.pieces[selIdx].flip;
		bakeButton.exists = selType == 'piece';
		propInfo.text = describeSel();
		loading = false;
	}

	function loadStageImage()
	{
		if (stageSprite != null)
		{
			remove(stageSprite, true);
			stageSprite.destroy();
			stageSprite = null;
		}
		var key:String = phys.imageKey == null ? '' : StringTools.trim(phys.imageKey);
		if (key == '')
		{
			redraw = true;
			return;
		}

		var spr:FlxSprite = new FlxSprite();
		var ok:Bool = false;
		try
		{
			var atlas = Paths.getSparrowAtlas(key);
			if (atlas != null && atlas.frames != null && atlas.frames.length > 0)
			{
				spr.frames = atlas;
				var prefix:String = phys.imageAnim == null ? '' : StringTools.trim(phys.imageAnim);
				if (prefix != '')
				{
					spr.animation.addByPrefix('phys', prefix, 12, true);
					if (spr.animation.exists('phys')) spr.animation.play('phys');
				}
				ok = true;
			}
		}
		catch (e:Dynamic) {}

		if (!ok)
		{
			try
			{
				var g = Paths.image(key);
				if (g != null)
				{
					spr.loadGraphic(g);
					ok = true;
				}
			}
			catch (e:Dynamic) {}
		}

		if (!ok)
		{
			spr.destroy();
			setStatus('Image not found: ' + key);
			redraw = true;
			return;
		}

		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.cameras = [camCanvas];
		stageSprite = spr;
		insert(members.indexOf(overlay), stageSprite);
		setStatus('Loaded image ' + key);
		redraw = true;
	}

	function updateStageSprite()
	{
		if (stageSprite == null) return;
		stageSprite.visible = showImage;
		stageSprite.origin.set(0, 0);
		stageSprite.offset.set(0, 0);
		var s:Float = zoom * phys.imageScale;
		stageSprite.scale.set(s, s);
		stageSprite.setPosition(sx(phys.imageX), sy(phys.imageY));
	}

	function distSeg(px:Float, py:Float, ax:Float, ay:Float, bx:Float, by:Float):Float
	{
		var dx:Float = bx - ax;
		var dy:Float = by - ay;
		var len:Float = dx * dx + dy * dy;
		var t:Float = len <= 0 ? 0 : ((px - ax) * dx + (py - ay) * dy) / len;
		t = Math.max(0, Math.min(1, t));
		var qx:Float = ax + dx * t - px;
		var qy:Float = ay + dy * t - py;
		return Math.sqrt(qx * qx + qy * qy);
	}

	function pieceHit(p:PhysPiece, wx:Float, wy:Float, tol:Float):Bool
	{
		if (p.kind != 'arc')
			return distSeg(wx, wy, p.x1, p.y1, p.x2, p.y2) <= tol;

		var hit:Bool = false;
		var lastX:Int = 0;
		var lastH:Int = 0;
		var has:Bool = false;
		pieceColumns(p, function(x:Int, h:Int)
		{
			if (has && distSeg(wx, wy, lastX + 0.5, lastH, x + 0.5, h) <= tol) hit = true;
			lastX = x;
			lastH = h;
			has = true;
		});
		return hit;
	}

	function pixHit(q:PhysPix, wx:Float, wy:Float, tol:Float):Bool
	{
		var from:Int = Std.int(Math.max(0, Math.floor(wx - tol - q.x0) - 1));
		var to:Int = Std.int(Math.min(q.h.length - 2, Math.ceil(wx + tol - q.x0) + 1));
		for (i in from...to + 1)
		{
			var a:Null<Int> = q.h[i];
			var b:Null<Int> = q.h[i + 1];
			if (a != null && b != null && distSeg(wx, wy, q.x0 + i + 0.5, a, q.x0 + i + 1.5, b) <= tol)
				return true;
		}
		return false;
	}

	function pick(wx:Float, wy:Float):PhysSelection
	{
		var tol:Float = Math.max(5 / zoom, 2);

		var i:Int = phys.rings.length - 1;
		while (i >= 0)
		{
			var r:PhysRing = phys.rings[i];
			var dx:Float = wx - r.x;
			var dy:Float = wy - r.y;
			if (Math.sqrt(dx * dx + dy * dy) <= Math.max(8, tol)) return {type: 'ring', idx: i};
			i--;
		}

		var sdx:Float = wx - phys.spawnX;
		var sdy:Float = wy - phys.spawnY;
		if (Math.sqrt(sdx * sdx + sdy * sdy) <= Math.max(12, tol)) return {type: 'spawn', idx: 0};

		i = phys.loops.length - 1;
		while (i >= 0)
		{
			var l:PhysLoop = phys.loops[i];
			var ldx:Float = wx - l.x;
			var ldy:Float = wy - (loopGY(l) - l.r);
			var d:Float = Math.sqrt(ldx * ldx + ldy * ldy);
			if (Math.abs(d - (l.r + l.th / 2)) <= l.th / 2 + tol) return {type: 'loop', idx: i};
			i--;
		}

		i = phys.blocks.length - 1;
		while (i >= 0)
		{
			var b:PhysBlock = phys.blocks[i];
			if (wx >= b.x && wx < b.x + b.w && wy >= b.y && wy < b.y + b.h) return {type: 'block', idx: i};
			i--;
		}

		i = phys.pieces.length - 1;
		while (i >= 0)
		{
			if (pieceHit(phys.pieces[i], wx, wy, tol)) return {type: 'piece', idx: i};
			i--;
		}

		i = phys.pix.length - 1;
		while (i >= 0)
		{
			if (pixHit(phys.pix[i], wx, wy, tol)) return {type: 'pix', idx: i};
			i--;
		}

		i = phys.walls.length - 1;
		while (i >= 0)
		{
			var w:PhysWall = phys.walls[i];
			if (wx >= w.x && wx < w.x + w.w && wy >= 0 && wy < phys.killFloorY) return {type: 'wall', idx: i};
			i--;
		}

		return {type: '', idx: -1};
	}

	function handleList():Array<PhysHandle>
	{
		var out:Array<PhysHandle> = [];
		if (!selValid()) return out;
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				if (p.kind != 'arc')
				{
					out.push({id: 'p1', x: p.x1, y: p.y1});
					out.push({id: 'p2', x: p.x2, y: p.y2});
				}
			case 'block':
				var b:PhysBlock = phys.blocks[selIdx];
				out.push({id: 'br', x: b.x + b.w, y: b.y + b.h});
			case 'wall':
				var w:PhysWall = phys.walls[selIdx];
				out.push({id: 'wr', x: w.x + w.w, y: camY + ch / zoom / 2});
			case 'loop':
				var l:PhysLoop = phys.loops[selIdx];
				out.push({id: 'rad', x: l.x, y: loopGY(l) - 2 * l.r - l.th});
		}
		return out;
	}

	function findHandle(mx:Float, my:Float):String
	{
		for (h in handleList())
		{
			if (Math.abs(sx(h.x) - mx) <= 7 && Math.abs(sy(h.y) - my) <= 7) return h.id;
		}
		return '';
	}

	function storeOrig()
	{
		origNums = [];
		origPix = null;
		if (!selValid()) return;
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				if (p.kind == 'arc')
				{
					origNums.push(p.cx);
					origNums.push(p.cy);
				}
				else
				{
					origNums.push(p.x1);
					origNums.push(p.y1);
					origNums.push(p.x2);
					origNums.push(p.y2);
				}
			case 'pix':
				origNums.push(phys.pix[selIdx].x0);
				origPix = phys.pix[selIdx].h.copy();
			case 'loop':
				origNums.push(phys.loops[selIdx].x);
				origNums.push(phys.loops[selIdx].gy);
			case 'wall':
				origNums.push(phys.walls[selIdx].x);
			case 'block':
				origNums.push(phys.blocks[selIdx].x);
				origNums.push(phys.blocks[selIdx].y);
			case 'ring':
				origNums.push(phys.rings[selIdx].x);
				origNums.push(phys.rings[selIdx].y);
			case 'spawn':
				origNums.push(phys.spawnX);
				origNums.push(phys.spawnY);
		}
	}

	function applyMove(dx:Int, dy:Int)
	{
		if (!selValid() || origNums.length == 0) return;
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				if (p.kind == 'arc')
				{
					p.cx = Math.round(origNums[0]) + dx;
					p.cy = Math.round(origNums[1]) + dy;
				}
				else
				{
					p.x1 = Math.round(origNums[0]) + dx;
					p.y1 = Math.round(origNums[1]) + dy;
					p.x2 = Math.round(origNums[2]) + dx;
					p.y2 = Math.round(origNums[3]) + dy;
				}
			case 'pix':
				var q:PhysPix = phys.pix[selIdx];
				q.x0 = Math.round(origNums[0]) + dx;
				for (i in 0...q.h.length)
				{
					var o:Null<Int> = origPix[i];
					q.h[i] = o == null ? null : o + dy;
				}
			case 'loop':
				phys.loops[selIdx].x = Math.round(origNums[0]) + dx;
				phys.loops[selIdx].gy = Math.round(origNums[1]) + dy;
			case 'wall':
				phys.walls[selIdx].x = Math.round(origNums[0]) + dx;
			case 'block':
				phys.blocks[selIdx].x = Math.round(origNums[0]) + dx;
				phys.blocks[selIdx].y = Math.round(origNums[1]) + dy;
			case 'ring':
				phys.rings[selIdx].x = origNums[0] + dx;
				phys.rings[selIdx].y = origNums[1] + dy;
			case 'spawn':
				phys.spawnX = Math.round(origNums[0]) + dx;
				phys.spawnY = Math.round(origNums[1]) + dy;
		}
	}

	function applyHandle(ix:Int, iy:Int)
	{
		if (!selValid()) return;
		switch (handleId)
		{
			case 'p1':
				var p:PhysPiece = phys.pieces[selIdx];
				p.x1 = Std.int(Math.min(ix, p.x2 - 1));
				if (p.kind == 'slope') p.y1 = iy;
			case 'p2':
				var p2:PhysPiece = phys.pieces[selIdx];
				p2.x2 = Std.int(Math.max(ix, p2.x1 + 1));
				if (p2.kind == 'slope') p2.y2 = iy;
			case 'br':
				var b:PhysBlock = phys.blocks[selIdx];
				b.w = Std.int(Math.max(1, ix - b.x));
				b.h = Std.int(Math.max(1, iy - b.y));
			case 'wr':
				var w:PhysWall = phys.walls[selIdx];
				w.w = Std.int(Math.max(1, ix - w.x));
			case 'rad':
				var l:PhysLoop = phys.loops[selIdx];
				l.r = Std.int(Math.max(8, Math.round((loopGY(l) - iy - l.th) / 2)));
		}
	}

	function overPanel(mx:Float, my:Float):Bool
	{
		return mx >= uiBox.x && mx <= uiBox.x + PANEL_W && my >= uiBox.y && my <= uiBox.y + FlxG.height - 20;
	}

	function onPress(wx:Float, wy:Float, mx:Float, my:Float)
	{
		var ix:Int = snapI(wx);
		var iy:Int = snapI(wy);

		if (tool == 'select')
		{
			var h:String = findHandle(mx, my);
			if (h != '')
			{
				mode = 'handle';
				handleId = h;
				moved = false;
				return;
			}
			var s:PhysSelection = pick(wx, wy);
			selType = s.type;
			selIdx = s.idx;
			if (s.type != '')
			{
				storeOrig();
				mode = 'move';
				startX = ix;
				startY = iy;
				moved = false;
			}
			refreshInspector();
			redraw = true;
			return;
		}

		mode = 'create';
		startX = ix;
		startY = iy;
		curX = ix;
		curY = iy;
		if (tool == 'pixel')
		{
			pixStroke = new Map();
			pixLastX = Math.floor(wx);
			pixLastY = Math.round(wy);
			pixStroke.set(pixLastX, pixLastY);
		}
		redraw = true;
	}

	function onDrag(wx:Float, wy:Float)
	{
		var ix:Int = snapI(wx);
		var iy:Int = snapI(wy);

		switch (mode)
		{
			case 'create':
				curX = ix;
				curY = iy;
				if (tool == 'pixel' && pixStroke != null)
				{
					var cx:Int = Math.floor(wx);
					var cy:Int = Math.round(wy);
					if (cx != pixLastX)
					{
						var dir:Int = cx > pixLastX ? 1 : -1;
						var n:Int = Std.int(Math.abs(cx - pixLastX));
						for (k in 1...n + 1)
						{
							var t:Float = k / n;
							pixStroke.set(pixLastX + dir * k, Math.round(pixLastY + (cy - pixLastY) * t));
						}
					}
					else pixStroke.set(cx, cy);
					pixLastX = cx;
					pixLastY = cy;
				}
				redraw = true;
			case 'move':
				var dx:Int = ix - startX;
				var dy:Int = iy - startY;
				if (dx != 0 || dy != 0)
				{
					if (!moved)
					{
						pushUndo();
						moved = true;
					}
					applyMove(dx, dy);
					changed();
					refreshInspector();
				}
			case 'handle':
				if (!moved)
				{
					pushUndo();
					moved = true;
				}
				applyHandle(ix, iy);
				changed();
				refreshInspector();
		}
	}

	function onRelease()
	{
		if (mode == 'create') finishCreate();
		mode = '';
		pixStroke = null;
		redraw = true;
	}

	function finishCreate()
	{
		switch (tool)
		{
			case 'flat':
				if (Math.abs(curX - startX) < 2) return;
				pushUndo();
				var f:PhysPiece = newPiece('flat');
				f.x1 = Std.int(Math.min(startX, curX));
				f.x2 = Std.int(Math.max(startX, curX));
				f.y1 = startY;
				f.y2 = startY;
				phys.pieces.push(f);
				selectLast('piece', phys.pieces.length);
				changed();
			case 'slope':
				if (Math.abs(curX - startX) < 2) return;
				pushUndo();
				var s:PhysPiece = newPiece('slope');
				if (curX < startX)
				{
					s.x1 = curX;
					s.y1 = curY;
					s.x2 = startX;
					s.y2 = startY;
				}
				else
				{
					s.x1 = startX;
					s.y1 = startY;
					s.x2 = curX;
					s.y2 = curY;
				}
				s.back = newBack;
				phys.pieces.push(s);
				selectLast('piece', phys.pieces.length);
				changed();
			case 'arc':
				pushUndo();
				var a:PhysPiece = newPiece('arc');
				a.cx = startX;
				a.cy = startY - a.r;
				phys.pieces.push(a);
				selectLast('piece', phys.pieces.length);
				changed();
			case 'loop':
				pushUndo();
				var gy:Int = startY;
				var gh:Null<Int> = heights.get(startX);
				if (gh != null) gy = gh;
				phys.loops.push({x: startX, gy: gy, r: newLoopR, th: newLoopTh, ga: 0, gw: 0});
				selectLast('loop', phys.loops.length);
				changed();
			case 'wall':
				pushUndo();
				var ww:Int = Std.int(Math.abs(curX - startX));
				if (ww < 2) ww = 10;
				phys.walls.push({x: Std.int(Math.min(startX, curX)), w: ww});
				selectLast('wall', phys.walls.length);
				changed();
			case 'block':
				var bw:Int = Std.int(Math.abs(curX - startX));
				var bh:Int = Std.int(Math.abs(curY - startY));
				if (bw < 2 || bh < 2) return;
				pushUndo();
				phys.blocks.push({x: Std.int(Math.min(startX, curX)), y: Std.int(Math.min(startY, curY)), w: bw, h: bh});
				selectLast('block', phys.blocks.length);
				changed();
			case 'ring':
				pushUndo();
				var rdx:Float = curX - startX;
				var rdy:Float = curY - startY;
				var dist:Float = Math.sqrt(rdx * rdx + rdy * rdy);
				if (dist < 4) phys.rings.push({x: startX, y: startY});
				else
				{
					var n:Int = Std.int(dist / ringSpacing) + 1;
					for (i in 0...n)
					{
						var t:Float = i * ringSpacing / dist;
						phys.rings.push({x: Math.round(startX + rdx * t), y: Math.round(startY + rdy * t)});
					}
				}
				selectLast('ring', phys.rings.length);
				changed();
			case 'pixel':
				commitPix();
			case 'spawn':
				pushUndo();
				phys.spawnX = startX;
				phys.spawnY = startY;
				selType = 'spawn';
				selIdx = 0;
				syncWorldUI();
				refreshInspector();
				changed();
		}
	}

	function commitPix()
	{
		if (pixStroke == null) return;
		var minX:Int = 999999999;
		var maxX:Int = -999999999;
		for (k in pixStroke.keys())
		{
			if (k < minX) minX = k;
			if (k > maxX) maxX = k;
		}
		if (maxX < minX) return;
		var h:Array<Null<Int>> = [];
		for (x in minX...maxX + 1)
			h.push(pixStroke.exists(x) ? pixStroke.get(x) : null);
		pushUndo();
		phys.pix.push({x0: minX, h: h});
		selectLast('pix', phys.pix.length);
		changed();
	}

	function drawGrid(g:Graphics, vx0:Float, vx1:Float, vy0:Float, vy1:Float)
	{
		var step:Float = 16;
		while (step * zoom < 12) step *= 2;

		var x:Float = Math.floor(vx0 / step) * step;
		while (x <= vx1)
		{
			var major:Bool = Math.abs(x % (step * 4)) < 0.001;
			g.lineStyle(1, 0xFFFFFF, major ? 0.16 : 0.07);
			g.moveTo(sx(x), 0);
			g.lineTo(sx(x), ch);
			x += step;
		}
		var y:Float = Math.floor(vy0 / step) * step;
		while (y <= vy1)
		{
			var majorY:Bool = Math.abs(y % (step * 4)) < 0.001;
			g.lineStyle(1, 0xFFFFFF, majorY ? 0.16 : 0.07);
			g.moveTo(0, sy(y));
			g.lineTo(cw, sy(y));
			y += step;
		}
		g.lineStyle();
	}

	function drawTerrain(g:Graphics, vx0:Float, vx1:Float)
	{
		var x0:Int = Math.floor(vx0);
		var x1:Int = Math.ceil(vx1);
		var step:Int = zoom >= 1 ? 1 : Math.ceil(1 / zoom);
		var colW:Float = Math.max(1, zoom * step);
		var thick:Float = Math.max(2, zoom);
		var depth:Float = phys.groundDepth * zoom;
		var x:Int = x0;
		while (x <= x1)
		{
			var h:Null<Int> = heights.get(x);
			if (h != null)
			{
				var hv:Int = h;
				var c:Int = colors.get(x);
				g.beginFill(c, 0.16);
				g.drawRect(sx(x), sy(hv), colW, depth);
				g.endFill();
				g.beginFill(c, 1);
				g.drawRect(sx(x), sy(hv), colW, thick);
				g.endFill();
			}
			x += step;
		}
	}

	function drawLoop(g:Graphics, l:PhysLoop, color:Int, alpha:Float)
	{
		var cyW:Float = loopGY(l) - l.r;
		var mid:Float = l.r + l.th / 2;
		var n:Int = 120;
		for (i in 0...n)
		{
			var a0:Float = Math.PI * 2 * i / n;
			var a1:Float = Math.PI * 2 * (i + 1) / n;
			var am:Float = (a0 + a1) / 2;
			var gap:Bool = inLoopGap(l, Math.sin(am), Math.cos(am));
			if (gap) g.lineStyle(1, 0xFF3030, 0.35);
			else g.lineStyle(Math.max(1, l.th * zoom), color, alpha);
			g.moveTo(sx(l.x + Math.sin(a0) * mid), sy(cyW + Math.cos(a0) * mid));
			g.lineTo(sx(l.x + Math.sin(a1) * mid), sy(cyW + Math.cos(a1) * mid));
		}
		g.lineStyle();
	}

	function drawRingDot(g:Graphics, r:PhysRing, color:Int)
	{
		var px:Float = sx(r.x);
		var py:Float = sy(r.y);
		if (px < -20 || py < -20 || px > cw + 20 || py > ch + 20) return;
		var rad:Float = Math.max(2, 7 * zoom);
		g.lineStyle(1, 0x805000, 1);
		g.beginFill(color, 0.95);
		g.drawCircle(px, py, rad);
		g.endFill();
		g.lineStyle();
	}

	function drawSelection(g:Graphics)
	{
		if (!selValid()) return;
		var yl:Int = 0xFFFF00;
		switch (selType)
		{
			case 'piece':
				var p:PhysPiece = phys.pieces[selIdx];
				g.lineStyle(3, yl, 1);
				if (p.kind != 'arc')
				{
					g.moveTo(sx(p.x1), sy(p.y1));
					g.lineTo(sx(p.x2), sy(p.y2));
				}
				else
				{
					var first:Bool = true;
					pieceColumns(p, function(x:Int, h:Int)
					{
						if (first)
						{
							g.moveTo(sx(x + 0.5), sy(h));
							first = false;
						}
						else g.lineTo(sx(x + 0.5), sy(h));
					});
				}
				g.lineStyle();
			case 'pix':
				var q:PhysPix = phys.pix[selIdx];
				g.lineStyle(3, yl, 1);
				var pen:Bool = false;
				for (i in 0...q.h.length)
				{
					var h:Null<Int> = q.h[i];
					if (h == null)
					{
						pen = false;
						continue;
					}
					var hv:Int = h;
					if (pen) g.lineTo(sx(q.x0 + i + 0.5), sy(hv));
					else
					{
						g.moveTo(sx(q.x0 + i + 0.5), sy(hv));
						pen = true;
					}
				}
				g.lineStyle();
			case 'loop':
				drawLoop(g, phys.loops[selIdx], yl, 0.85);
			case 'block':
				var b:PhysBlock = phys.blocks[selIdx];
				g.lineStyle(2, yl, 1);
				g.drawRect(sx(b.x), sy(b.y), b.w * zoom, b.h * zoom);
				g.lineStyle();
			case 'wall':
				var w:PhysWall = phys.walls[selIdx];
				g.lineStyle(2, yl, 1);
				g.drawRect(sx(w.x), sy(0), w.w * zoom, phys.killFloorY * zoom);
				g.lineStyle();
			case 'ring':
				var r:PhysRing = phys.rings[selIdx];
				g.lineStyle(2, yl, 1);
				g.drawCircle(sx(r.x), sy(r.y), Math.max(4, 10 * zoom));
				g.lineStyle();
			case 'spawn':
				g.lineStyle(2, yl, 1);
				g.drawCircle(sx(phys.spawnX), sy(phys.spawnY), 14);
				g.lineStyle();
		}

		for (h in handleList())
		{
			g.lineStyle(1, 0x000000, 1);
			g.beginFill(0xFFFFFF, 1);
			g.drawRect(sx(h.x) - 4, sy(h.y) - 4, 8, 8);
			g.endFill();
		}
		g.lineStyle();
	}

	function drawPreview(g:Graphics)
	{
		if (mode != 'create') return;
		switch (tool)
		{
			case 'flat':
				g.lineStyle(3, 0xFF00FF, 0.9);
				g.moveTo(sx(startX), sy(startY));
				g.lineTo(sx(curX), sy(startY));
				g.lineStyle();
			case 'slope':
				g.lineStyle(3, newBack ? 0xFFA000 : 0x00FFFF, 0.9);
				g.moveTo(sx(startX), sy(startY));
				g.lineTo(sx(curX), sy(curY));
				g.lineStyle();
			case 'wall':
				g.beginFill(0xFF3030, 0.3);
				g.drawRect(sx(Math.min(startX, curX)), sy(0), Math.max(10, Math.abs(curX - startX)) * zoom, phys.killFloorY * zoom);
				g.endFill();
			case 'block':
				g.lineStyle(2, 0xFF00FF, 0.9);
				g.drawRect(sx(Math.min(startX, curX)), sy(Math.min(startY, curY)), Math.abs(curX - startX) * zoom, Math.abs(curY - startY) * zoom);
				g.lineStyle();
			case 'ring':
				g.lineStyle(1, 0xFFD000, 0.8);
				g.moveTo(sx(startX), sy(startY));
				g.lineTo(sx(curX), sy(curY));
				g.lineStyle();
			case 'pixel':
				if (pixStroke != null)
				{
					g.beginFill(0x00FF00, 1);
					for (k in pixStroke.keys())
						g.drawRect(sx(k), sy(pixStroke.get(k)), Math.max(1, zoom), Math.max(2, zoom));
					g.endFill();
				}
		}
	}

	function drawAll()
	{
		var g:Graphics = shape.graphics;
		g.clear();

		var vx0:Float = camX;
		var vx1:Float = camX + cw / zoom;
		var vy0:Float = camY;
		var vy1:Float = camY + ch / zoom;

		if (showGrid) drawGrid(g, vx0, vx1, vy0, vy1);

		g.lineStyle(1, 0xFFFF00, 0.6);
		g.moveTo(sx(0), 0);
		g.lineTo(sx(0), ch);
		g.moveTo(sx(phys.worldWidth), 0);
		g.lineTo(sx(phys.worldWidth), ch);
		g.lineStyle(2, 0xFF3030, 0.9);
		g.moveTo(0, sy(phys.killFloorY));
		g.lineTo(cw, sy(phys.killFloorY));
		g.lineStyle();

		if (showTerrain)
		{
			for (w in phys.walls)
			{
				g.beginFill(0xFF3030, 0.22);
				g.drawRect(sx(w.x), sy(0), w.w * zoom, phys.killFloorY * zoom);
				g.endFill();
			}

			drawTerrain(g, vx0, vx1);

			for (b in phys.blocks)
			{
				g.lineStyle(1, 0xFF00FF, 0.9);
				g.beginFill(0xFF00FF, 0.35);
				g.drawRect(sx(b.x), sy(b.y), b.w * zoom, b.h * zoom);
				g.endFill();
				g.lineStyle();
			}

			for (l in phys.loops)
				drawLoop(g, l, 0xFF00FF, 0.8);
		}

		if (showRings)
		{
			for (r in phys.rings)
				drawRingDot(g, r, 0xFFD000);
		}

		var spx:Float = sx(phys.spawnX);
		var spy:Float = sy(phys.spawnY);
		g.lineStyle(2, 0x30FF60, 1);
		g.moveTo(spx - 10, spy);
		g.lineTo(spx + 10, spy);
		g.moveTo(spx, spy - 10);
		g.lineTo(spx, spy + 10);
		g.drawCircle(spx, spy, 7);
		g.lineStyle();

		drawSelection(g);
		drawPreview(g);

		var bd = overlay.pixels;
		bd.fillRect(bd.rect, 0);
		bd.draw(shape);
		overlay.dirty = true;
	}

	function nudge(dx:Int, dy:Int)
	{
		if (!selValid()) return;
		pushUndoThrottled();
		storeOrig();
		applyMove(dx, dy);
		changed();
		refreshInspector();
	}

	function handleKeys(elapsed:Float)
	{
		var ctrl:Bool = FlxG.keys.pressed.CONTROL;
		if (FlxG.keys.justPressed.ESCAPE)
		{
			exitEditor();
			return;
		}
		if (ctrl)
		{
			if (FlxG.keys.justPressed.S) saveProject();
			if (FlxG.keys.justPressed.Z)
			{
				if (FlxG.keys.pressed.SHIFT) redo();
				else undo();
			}
			if (FlxG.keys.justPressed.Y) redo();
			if (FlxG.keys.justPressed.D) duplicateSel();
			return;
		}

		if (FlxG.keys.justPressed.V || FlxG.keys.justPressed.Q) setTool('select');
		if (FlxG.keys.justPressed.ONE) setTool('flat');
		if (FlxG.keys.justPressed.TWO) setTool('slope');
		if (FlxG.keys.justPressed.THREE) setTool('arc');
		if (FlxG.keys.justPressed.FOUR) setTool('loop');
		if (FlxG.keys.justPressed.FIVE) setTool('wall');
		if (FlxG.keys.justPressed.SIX) setTool('block');
		if (FlxG.keys.justPressed.SEVEN) setTool('ring');
		if (FlxG.keys.justPressed.EIGHT) setTool('pixel');
		if (FlxG.keys.justPressed.NINE) setTool('spawn');

		if (FlxG.keys.justPressed.DELETE || FlxG.keys.justPressed.BACKSPACE) deleteSel();
		if (FlxG.keys.justPressed.HOME) resetView();
		if (FlxG.keys.justPressed.G)
		{
			showGrid = !showGrid;
			gridBox.checked = showGrid;
			redraw = true;
		}

		var amount:Int = FlxG.keys.pressed.SHIFT ? 10 : 1;
		if (FlxG.keys.justPressed.LEFT) nudge(-amount, 0);
		if (FlxG.keys.justPressed.RIGHT) nudge(amount, 0);
		if (FlxG.keys.justPressed.UP) nudge(0, -amount);
		if (FlxG.keys.justPressed.DOWN) nudge(0, amount);

		var spd:Float = 700 / zoom * elapsed * (FlxG.keys.pressed.SHIFT ? 2.5 : 1);
		if (FlxG.keys.pressed.A)
		{
			camX -= spd;
			redraw = true;
		}
		if (FlxG.keys.pressed.D)
		{
			camX += spd;
			redraw = true;
		}
		if (FlxG.keys.pressed.W)
		{
			camY -= spd;
			redraw = true;
		}
		if (FlxG.keys.pressed.S)
		{
			camY += spd;
			redraw = true;
		}
	}

	function handleMouse(elapsed:Float)
	{
		var mx:Float = FlxG.mouse.screenX;
		var my:Float = FlxG.mouse.screenY;
		var inCanvas:Bool = mx >= 0 && my >= 0 && mx < cw && my < ch && !overPanel(mx, my);
		var wx:Float = mx / zoom + camX;
		var wy:Float = my / zoom + camY;
		hoverX = Math.round(wx);
		hoverY = Math.round(wy);

		if (inCanvas && FlxG.mouse.wheel != 0)
			zoomAt(mx, my, Math.pow(1.15, FlxG.mouse.wheel));

		if (inCanvas && mode == '' && (FlxG.mouse.justPressedMiddle || (FlxG.keys.pressed.SPACE && FlxG.mouse.justPressed)))
			mode = 'pan';

		if (mode == 'pan')
		{
			if (FlxG.mouse.pressed || FlxG.mouse.pressedMiddle)
			{
				camX -= (mx - lastMX) / zoom;
				camY -= (my - lastMY) / zoom;
				redraw = true;
			}
			else mode = '';
		}
		else if (mode == '')
		{
			if (inCanvas && FlxG.mouse.justPressed) onPress(wx, wy, mx, my);
		}
		else
		{
			if (FlxG.mouse.pressed) onDrag(wx, wy);
			else onRelease();
		}

		lastMX = mx;
		lastMY = my;
	}

	function round1(v:Float):Float
	{
		return Math.round(v * 10) / 10;
	}

	function updateInfo()
	{
		var h:Null<Int> = heights.get(hoverX);
		var s:String = 'Tool: ' + tool.toUpperCase() + '   X:' + hoverX + ' Y:' + hoverY
			+ '   Ground:' + (h != null ? Std.string(h) : '-') + '  Angle:' + round1(angleAt(hoverX))
			+ '   Zoom:' + Math.round(zoom * 100) / 100 + '   Snap:' + gridSnap + (unsaved ? '   *' : '');
		if (s != lastInfo)
		{
			lastInfo = s;
			infoText.text = s;
		}
	}

	function saveProject()
	{
		if (!fileDialog.completed) return;
		fileDialog.save('stage_physics.json', Json.stringify(phys, null, '\t'), function()
		{
			unsaved = false;
			setStatus('Saved stage_physics.json');
		});
	}

	function loadProject()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Load Stage Physics', [new FileFilter('JSON', '*.json')], function()
		{
			if (fileDialog.data == null) return;
			try
			{
				var parsed:Dynamic = Json.parse(fileDialog.data);
				pushUndo();
				phys = normalize(parsed);
				afterReplace();
				setStatus('Loaded ' + fileDialog.path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read file');
			}
		});
	}

	function afterReplace()
	{
		selType = '';
		selIdx = -1;
		unsaved = false;
		rebuildTerrain();
		syncWorldUI();
		refreshInspector();
		loadStageImage();
		resetView();
	}

	function runsOf(h:Array<Null<Int>>):String
	{
		var parts:Array<String> = [];
		var i:Int = 0;
		while (i < h.length)
		{
			var v:Null<Int> = h[i];
			var n:Int = 1;
			while (i + n < h.length && h[i + n] == v) n++;
			parts.push('{' + (v == null ? 'false' : Std.string(v)) + ',' + n + '}');
			i += n;
		}
		return parts.join(',');
	}

	function buildLua():String
	{
		var l:Array<String> = [];
		l.push('local worldWidth, killFloorY, groundDepth = ' + phys.worldWidth + ', ' + phys.killFloorY + ', ' + phys.groundDepth);
		l.push('local loopSnapToGround = ' + (phys.loopSnapToGround ? 'true' : 'false'));
		l.push('');

		l.push('local pieces = {');
		for (p in phys.pieces)
		{
			if (p.kind == 'arc')
				l.push("    {kind='arc',cx=" + p.cx + ',cy=' + p.cy + ',r=' + p.r + ',deg=' + p.deg + ',flip=' + (p.flip ? 'true' : 'false') + '},');
			else
				l.push("    {kind='" + p.kind + "',x1=" + p.x1 + ',x2=' + p.x2 + ',y1=' + p.y1 + ',y2=' + p.y2 + (p.back ? ',back=true' : '') + '},');
		}
		l.push('}');
		l.push('');

		l.push('local loops = {');
		for (o in phys.loops)
			l.push('    {x=' + o.x + ', gy=' + o.gy + ', r=' + o.r + ', th=' + o.th + ', ga=' + o.ga + ', gw=' + o.gw + '},');
		l.push('}');
		l.push('');

		l.push('local wallList = {');
		for (w in phys.walls)
			l.push('    {x=' + w.x + ', w=' + w.w + '},');
		l.push('}');
		l.push('');

		l.push('local blocks = {');
		for (b in phys.blocks)
			l.push('    {x=' + b.x + ', y=' + b.y + ', w=' + b.w + ', h=' + b.h + '},');
		l.push('}');
		l.push('');

		l.push('local pixPieces = {');
		for (q in phys.pix)
			l.push('    {x0=' + q.x0 + ', runs={' + runsOf(q.h) + '}},');
		l.push('}');
		l.push('');

		l.push("setOnScripts('stageSpawnX', " + phys.spawnX + ')');
		l.push("setOnScripts('stageSpawnY', " + phys.spawnY + ')');
		return l.join('\n') + '\n';
	}

	function buildRings():String
	{
		var l:Array<String> = [];
		for (r in phys.rings)
			l.push(Std.string(r.x) + ',' + Std.string(r.y));
		return l.join('\n') + '\n';
	}

	function saveText(name:String, text:String)
	{
		if (!fileDialog.completed) return;
		fileDialog.save(name, text, function() setStatus('Saved ' + name));
	}

	function exportLua()
	{
		saveText('stage_physics.lua', buildLua());
	}

	function exportRings()
	{
		saveText('rings_stage.txt', buildRings());
	}

	function luaTable(text:String, name:String):Dynamic
	{
		var re:EReg = new EReg('local\\s+' + name + '\\s*=\\s*\\{', '');
		if (!re.match(text)) return null;
		var mp = re.matchedPos();
		return new PhysLuaReader(text, mp.pos + mp.len - 1).value();
	}

	function luaInts(text:String, pattern:String, count:Int):Array<Int>
	{
		var re:EReg = new EReg(pattern, '');
		if (!re.match(text)) return null;
		var out:Array<Int> = [];
		for (i in 1...count + 1)
			out.push(Std.parseInt(re.matched(i)));
		return out;
	}

	function importLua()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Import Lua Stage Script', [new FileFilter('Lua', '*.lua')], function()
		{
			if (fileDialog.data == null) return;
			try
			{
				var text:String = Std.string(fileDialog.data);
				var d:PhysData = defaultData();
				d.walls = [];

				var world:Array<Int> = luaInts(text, 'worldWidth\\s*,\\s*killFloorY\\s*,\\s*groundDepth\\s*=\\s*(-?\\d+)\\s*,\\s*(-?\\d+)\\s*,\\s*(-?\\d+)', 3);
				if (world != null)
				{
					d.worldWidth = world[0];
					d.killFloorY = world[1];
					d.groundDepth = world[2];
				}
				else
				{
					var a:Array<Int> = luaInts(text, 'worldWidth\\s*=\\s*(-?\\d+)', 1);
					if (a != null) d.worldWidth = a[0];
					var b:Array<Int> = luaInts(text, 'killFloorY\\s*=\\s*(-?\\d+)', 1);
					if (b != null) d.killFloorY = b[0];
					var c:Array<Int> = luaInts(text, 'groundDepth\\s*=\\s*(-?\\d+)', 1);
					if (c != null) d.groundDepth = c[0];
				}

				var snapRe:EReg = new EReg('loopSnapToGround\\s*=\\s*(true|false)', '');
				if (snapRe.match(text)) d.loopSnapToGround = snapRe.matched(1) == 'true';

				var sxv:Array<Int> = luaInts(text, "stageSpawnX'\\s*,\\s*(-?\\d+)", 1);
				if (sxv != null) d.spawnX = sxv[0];
				var syv:Array<Int> = luaInts(text, "stageSpawnY'\\s*,\\s*(-?\\d+)", 1);
				if (syv != null) d.spawnY = syv[0];

				var isl:Array<Int> = luaInts(text, "islandTag\\s*,\\s*islandX\\s*,\\s*islandY\\s*=\\s*'[^']*'\\s*,\\s*(-?\\d+)\\s*,\\s*(-?\\d+)", 2);
				if (isl != null)
				{
					d.imageX = isl[0];
					d.imageY = isl[1];
				}

				var imgRe:EReg = new EReg("image\\s*=\\s*'([^']+)'\\s*,\\s*anim\\s*=\\s*'([^']+)'", '');
				if (imgRe.match(text))
				{
					d.imageKey = imgRe.matched(1);
					d.imageAnim = imgRe.matched(2);
				}

				for (o in asList(luaTable(text, 'pieces'))) d.pieces.push(toPiece(o));
				for (o in asList(luaTable(text, 'pixPieces'))) d.pix.push(toPix(o));
				for (o in asList(luaTable(text, 'loops'))) d.loops.push(toLoop(o));
				for (o in asList(luaTable(text, 'wallList'))) d.walls.push(toWall(o));
				for (o in asList(luaTable(text, 'blocks'))) d.blocks.push(toBlock(o));
				d.rings = phys.rings;

				pushUndo();
				phys = d;
				afterReplace();
				unsaved = true;
				setStatus('Imported ' + fileDialog.path);
			}
			catch (e:Dynamic)
			{
				setStatus('Could not read Lua file');
			}
		});
	}

	function importRings()
	{
		if (!fileDialog.completed) return;
		fileDialog.open(null, 'Import Rings', [new FileFilter('Text', '*.txt')], function()
		{
			if (fileDialog.data == null) return;
			var text:String = Std.string(fileDialog.data);
			var re:EReg = ~/(-?[\d.]+),(-?[\d.]+)/;
			var list:Array<PhysRing> = [];
			var pos:Int = 0;
			while (re.matchSub(text, pos))
			{
				var x:Float = Std.parseFloat(re.matched(1));
				var y:Float = Std.parseFloat(re.matched(2));
				if (!Math.isNaN(x) && !Math.isNaN(y)) list.push({x: x, y: y});
				var mp = re.matchedPos();
				pos = mp.pos + mp.len;
			}
			pushUndo();
			phys.rings = list;
			unsaved = true;
			redraw = true;
			setStatus('Imported ' + list.length + ' rings');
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
		if (propCooldown > 0) propCooldown -= elapsed;

		if (PsychUIInputText.focusOn == null)
		{
			ClientPrefs.toggleVolumeKeys(true);
			handleKeys(elapsed);
		}
		else ClientPrefs.toggleVolumeKeys(false);

		handleMouse(elapsed);
		updateStageSprite();

		if (redraw)
		{
			redraw = false;
			drawAll();
		}
		updateInfo();

		super.update(elapsed);
	}
}

class PhysLuaReader
{
	var s:String;
	var i:Int;

	public function new(source:String, start:Int)
	{
		s = source;
		i = start;
	}

	function ws()
	{
		while (i < s.length)
		{
			var c:Int = s.charCodeAt(i);
			if (c == 32 || c == 9 || c == 10 || c == 13) i++;
			else if (c == 45 && i + 1 < s.length && s.charCodeAt(i + 1) == 45)
			{
				if (s.charAt(i + 2) == '[' && s.charAt(i + 3) == '[')
				{
					var e:Int = s.indexOf(']]', i + 4);
					i = e < 0 ? s.length : e + 2;
				}
				else
				{
					while (i < s.length && s.charCodeAt(i) != 10) i++;
				}
			}
			else break;
		}
	}

	function isIdStart(c:Int):Bool
	{
		return (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95;
	}

	function isIdChar(c:Int):Bool
	{
		return isIdStart(c) || (c >= 48 && c <= 57);
	}

	function ident():String
	{
		var start:Int = i;
		while (i < s.length && isIdChar(s.charCodeAt(i))) i++;
		if (i == start) i++;
		return s.substring(start, i);
	}

	function number():Dynamic
	{
		var start:Int = i;
		while (i < s.length)
		{
			var c:Int = s.charCodeAt(i);
			if ((c >= 48 && c <= 57) || c == 45 || c == 43 || c == 46 || c == 101 || c == 69) i++;
			else break;
		}
		var f:Float = Std.parseFloat(s.substring(start, i));
		return Math.isNaN(f) ? 0 : f;
	}

	function str():String
	{
		var q:Int = s.charCodeAt(i);
		i++;
		var start:Int = i;
		while (i < s.length && s.charCodeAt(i) != q)
		{
			if (s.charCodeAt(i) == 92) i++;
			i++;
		}
		var out:String = s.substring(start, i);
		i++;
		return out;
	}

	function table():Dynamic
	{
		i++;
		var arr:Array<Dynamic> = [];
		var obj:Dynamic = {};
		var keyed:Bool = false;
		while (true)
		{
			ws();
			if (i >= s.length) break;
			var c:Int = s.charCodeAt(i);
			if (c == 125)
			{
				i++;
				break;
			}
			if (c == 44 || c == 59)
			{
				i++;
				continue;
			}
			var keyName:String = null;
			if (isIdStart(c))
			{
				var save:Int = i;
				var id:String = ident();
				ws();
				if (i + 1 < s.length && s.charCodeAt(i) == 61 && s.charCodeAt(i + 1) != 61)
				{
					i++;
					keyName = id;
				}
				else i = save;
			}
			var v:Dynamic = value();
			if (keyName != null)
			{
				keyed = true;
				Reflect.setField(obj, keyName, v);
			}
			else arr.push(v);
		}
		return keyed ? obj : arr;
	}

	public function value():Dynamic
	{
		ws();
		if (i >= s.length) return null;
		var c:Int = s.charCodeAt(i);
		if (c == 123) return table();
		if (c == 39 || c == 34) return str();
		if (c == 45 || c == 46 || (c >= 48 && c <= 57)) return number();
		var id:String = ident();
		if (id == 'true') return true;
		if (id == 'false') return false;
		return null;
	}
}
