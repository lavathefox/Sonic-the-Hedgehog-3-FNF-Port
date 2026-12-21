package backend;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;

class SwitchPad
{
	public static var forceNintendo:Bool = false;

	static inline var MAX_PADS:Int = 8;
	static inline var LS_UP:Int = 1;
	static inline var LS_DOWN:Int = 2;
	static inline var LS_LEFT:Int = 4;
	static inline var LS_RIGHT:Int = 8;
	static inline var RS_UP:Int = 16;
	static inline var RS_DOWN:Int = 32;
	static inline var RS_LEFT:Int = 64;
	static inline var RS_RIGHT:Int = 128;
	static inline var SH_ZL:Int = 256;
	static inline var SH_L:Int = 512;
	static inline var SH_R:Int = 1024;
	static inline var SH_ZR:Int = 2048;

	static var current:Map<Int, Int> = new Map();
	static var previous:Map<Int, Int> = new Map();
	static var frame:Int = 0;
	static var polled:Int = -1;
	static var hooked:Bool = false;

	public static function hook():Void
	{
		if (hooked || FlxG.signals == null) return;
		hooked = true;
		FlxG.signals.preUpdate.add(onFrame);
	}

	static function onFrame():Void
	{
		frame++;
	}

	public static function anyPressed(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyPressed(map(key));
	public static function anyJustPressed(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyJustPressed(map(key));
	public static function anyJustReleased(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyJustReleased(map(key));

	public static function isNintendo(?pad:FlxGamepad):Bool
	{
		if (forceNintendo) return true;
		#if SWITCH_BUILD
		return true;
		#else
		if (pad == null) pad = FlxG.gamepads.lastActive;
		if (pad == null) return false;
		var text = (Std.string(pad.detectedModel) + " " + (pad.name == null ? "" : pad.name)).toLowerCase();
		for (word in ["nintendo", "switch", "joy-con", "joycon", "pro controller"])
			if (text.indexOf(word) != -1) return true;
		return false;
		#end
	}

	public static function shouldSwap():Bool
	{
		return SwitchConfig.nintendoMenuButtons && SwitchConfig.layout == "positional" && isNintendo();
	}

	public static function map(key:FlxGamepadInputID):FlxGamepadInputID
	{
		if (!shouldSwap()) return key;
		return switch (key)
		{
			case FlxGamepadInputID.A: FlxGamepadInputID.B;
			case FlxGamepadInputID.B: FlxGamepadInputID.A;
			case FlxGamepadInputID.X: FlxGamepadInputID.Y;
			case FlxGamepadInputID.Y: FlxGamepadInputID.X;
			default: key;
		};
	}

	public static function onConnected(pad:FlxGamepad):Void
	{
		if (pad == null) return;
		pad.deadZone = SwitchConfig.stickDeadZone;
		applyBinds(isNintendo(pad));
	}

	public static function applyBinds(nintendo:Bool):Void
	{
		var binds = ClientPrefs.gamepadBinds;
		if (binds == null) return;
		var labels = SwitchConfig.layout == "labels";
		for (action in ["note_up", "note_left", "note_down", "note_right", "accept", "back"])
		{
			var now = binds.get(action);
			var stockSet = stock(action);
			var untouched = same(now, stockSet) || same(now, variant(action, true)) || same(now, variant(action, false));
			if (!untouched) continue;
			var target = nintendo ? variant(action, labels) : stockSet;
			binds.set(action, target.copy());
			if (ClientPrefs.defaultButtons != null)
				ClientPrefs.defaultButtons.set(action, target.copy());
		}
	}

	static function stock(action:String):Array<FlxGamepadInputID>
	{
		return switch (action)
		{
			case "note_up": [FlxGamepadInputID.DPAD_UP, FlxGamepadInputID.Y];
			case "note_left": [FlxGamepadInputID.DPAD_LEFT, FlxGamepadInputID.X];
			case "note_down": [FlxGamepadInputID.DPAD_DOWN, FlxGamepadInputID.A];
			case "note_right": [FlxGamepadInputID.DPAD_RIGHT, FlxGamepadInputID.B];
			case "accept": [FlxGamepadInputID.A, FlxGamepadInputID.START];
			case "back": [FlxGamepadInputID.B];
			default: [];
		};
	}

	static function variant(action:String, labels:Bool):Array<FlxGamepadInputID>
	{
		var menus = SwitchConfig.nintendoMenuButtons;
		return switch (action)
		{
			case "note_up": [FlxGamepadInputID.DPAD_UP, labels ? FlxGamepadInputID.X : FlxGamepadInputID.Y];
			case "note_left": [FlxGamepadInputID.DPAD_LEFT, labels ? FlxGamepadInputID.Y : FlxGamepadInputID.X];
			case "note_down": [FlxGamepadInputID.DPAD_DOWN, labels ? FlxGamepadInputID.B : FlxGamepadInputID.A];
			case "note_right": [FlxGamepadInputID.DPAD_RIGHT, labels ? FlxGamepadInputID.A : FlxGamepadInputID.B];
			case "accept": menus && !labels ? [FlxGamepadInputID.B, FlxGamepadInputID.START] : [FlxGamepadInputID.A, FlxGamepadInputID.START];
			case "back": menus && !labels ? [FlxGamepadInputID.A] : [FlxGamepadInputID.B];
			default: [];
		};
	}

	static function same(a:Array<FlxGamepadInputID>, b:Array<FlxGamepadInputID>):Bool
	{
		if (a == null || b == null || a.length != b.length) return false;
		for (i in 0...a.length)
			if (a[i] != b[i]) return false;
		return true;
	}

	public static function extra(action:String, state:Int):Bool
	{
		#if SWITCH_BUILD
		if (FlxG.gamepads == null) return false;
		var mask = maskFor(action);
		if (mask == 0) return false;
		poll();
		for (i in 0...MAX_PADS)
		{
			var now = (bitsOf(current, i) & mask) != 0;
			var was = (bitsOf(previous, i) & mask) != 0;
			if (state == 0 && now) return true;
			if (state == 1 && now && !was) return true;
			if (state == 2 && !now && was) return true;
		}
		#end
		return false;
	}

	static function maskFor(action:String):Int
	{
		return switch (action)
		{
			case "note_up": (SwitchConfig.sticksPlayNotes ? (LS_UP | RS_UP) : 0) | (SwitchConfig.shouldersPlayNotes ? SH_R : 0);
			case "note_down": (SwitchConfig.sticksPlayNotes ? (LS_DOWN | RS_DOWN) : 0) | (SwitchConfig.shouldersPlayNotes ? SH_L : 0);
			case "note_left": (SwitchConfig.sticksPlayNotes ? (LS_LEFT | RS_LEFT) : 0) | (SwitchConfig.shouldersPlayNotes ? SH_ZL : 0);
			case "note_right": (SwitchConfig.sticksPlayNotes ? (LS_RIGHT | RS_RIGHT) : 0) | (SwitchConfig.shouldersPlayNotes ? SH_ZR : 0);
			case "ui_up": SwitchConfig.rightStickNavigates ? RS_UP : 0;
			case "ui_down": SwitchConfig.rightStickNavigates ? RS_DOWN : 0;
			case "ui_left": SwitchConfig.rightStickNavigates ? RS_LEFT : 0;
			case "ui_right": SwitchConfig.rightStickNavigates ? RS_RIGHT : 0;
			default: 0;
		};
	}

	static inline function bitsOf(source:Map<Int, Int>, id:Int):Int
	{
		return source.exists(id) ? source.get(id) : 0;
	}

	static function poll():Void
	{
		if (!hooked) hook();
		if (polled == frame) return;
		polled = frame;
		var spare = previous;
		previous = current;
		current = spare;
		current.clear();
		for (i in 0...MAX_PADS)
		{
			var pad = FlxG.gamepads.getByID(i);
			if (pad == null || !pad.connected) continue;
			current.set(i, read(pad, bitsOf(previous, i)));
		}
	}

	static function read(pad:FlxGamepad, before:Int):Int
	{
		var lx = pad.analog.value.LEFT_STICK_X;
		var ly = pad.analog.value.LEFT_STICK_Y;
		var rx = pad.analog.value.RIGHT_STICK_X;
		var ry = pad.analog.value.RIGHT_STICK_Y;
		return held(-ly, before, LS_UP) | held(ly, before, LS_DOWN) | held(-lx, before, LS_LEFT) | held(lx, before, LS_RIGHT)
			| held(-ry, before, RS_UP) | held(ry, before, RS_DOWN) | held(-rx, before, RS_LEFT) | held(rx, before, RS_RIGHT)
			| button(pad, FlxGamepadInputID.LEFT_TRIGGER, SH_ZL) | button(pad, FlxGamepadInputID.LEFT_SHOULDER, SH_L)
			| button(pad, FlxGamepadInputID.RIGHT_SHOULDER, SH_R) | button(pad, FlxGamepadInputID.RIGHT_TRIGGER, SH_ZR);
	}

	static inline function button(pad:FlxGamepad, key:FlxGamepadInputID, flag:Int):Int
	{
		return pad.anyPressed([key]) ? flag : 0;
	}

	static inline function held(value:Float, before:Int, flag:Int):Int
	{
		var limit = (before & flag) != 0 ? SwitchConfig.stickRelease : SwitchConfig.stickPress;
		return value > limit ? flag : 0;
	}
}
