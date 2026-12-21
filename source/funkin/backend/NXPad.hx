package backend;

#if SWITCH_BUILD
import cpp.Pointer;
import flixel.FlxG;
import flixel.input.gamepad.FlxGamepadInputID;
import switchLib.runtime.Pad;
import switchLib.services.Hid;

class NXPad
{
	public static var ready(get, never):Bool;

	static var instance:NXPad;

	@:unreflective
	var pad:PadState;
	var held:Int = 0;
	var previous:Int = 0;

	static inline function get_ready():Bool return instance != null;

	public static function init():Void
	{
		if (instance != null || FlxG.signals == null) return;
		instance = new NXPad();
		FlxG.signals.preUpdate.add(instance.update);
	}

	function new()
	{
		Pad.padConfigureInput(8, HidNpadStyleTag.HidNpadStyleSet_NpadStandard);
		pad = new PadState();
		Pad.padInitializeDefault(Pointer.addressOf(pad));
	}

	function update():Void
	{
		Pad.padUpdate(Pointer.addressOf(pad));
		var raw:Int = untyped __cpp__("(int)({0})", Pad.padGetButtons(Pointer.addressOf(pad)));
		var left = Pad.padGetStickPos(Pointer.addressOf(pad), 0);
		var right = Pad.padGetStickPos(Pointer.addressOf(pad), 1);
		var leftX:Int = left.x;
		var leftY:Int = left.y;
		var rightX:Int = right.x;
		var rightY:Int = right.y;
		var leftMask = HidNpadButton.HidNpadButton_StickLLeft | HidNpadButton.HidNpadButton_StickLUp | HidNpadButton.HidNpadButton_StickLRight | HidNpadButton.HidNpadButton_StickLDown;
		var rightMask = HidNpadButton.HidNpadButton_StickRLeft | HidNpadButton.HidNpadButton_StickRUp | HidNpadButton.HidNpadButton_StickRRight | HidNpadButton.HidNpadButton_StickRDown;
		previous = held;
		held = (raw & ~(leftMask | rightMask))
			| axis(-leftX, HidNpadButton.HidNpadButton_StickLLeft)
			| axis(leftX, HidNpadButton.HidNpadButton_StickLRight)
			| axis(leftY, HidNpadButton.HidNpadButton_StickLUp)
			| axis(-leftY, HidNpadButton.HidNpadButton_StickLDown)
			| axis(-rightX, HidNpadButton.HidNpadButton_StickRLeft)
			| axis(rightX, HidNpadButton.HidNpadButton_StickRRight)
			| axis(rightY, HidNpadButton.HidNpadButton_StickRUp)
			| axis(-rightY, HidNpadButton.HidNpadButton_StickRDown);
	}

	function axis(value:Int, flag:Int):Int
	{
		var limit = (held & flag) != 0 ? SwitchConfig.stickRelease : SwitchConfig.stickPress;
		return value / Hid.JOYSTICK_MAX > limit ? flag : 0;
	}

	public static function check(keys:Array<FlxGamepadInputID>, action:String, state:Int):Bool
	{
		if (instance == null) return false;
		var mask = extraMask(action);
		for (key in keys) mask |= keyMask(key);
		var bits = switch (state)
		{
			case 0: instance.held;
			case 1: instance.held & ~instance.previous;
			default: instance.previous & ~instance.held;
		};
		return (bits & mask) != 0;
	}

	public static function pressed(key:FlxGamepadInputID):Bool
	{
		return instance != null && (instance.held & keyMask(key)) != 0;
	}

	public static function justPressed(key:FlxGamepadInputID):Bool
	{
		return instance != null && (instance.held & ~instance.previous & keyMask(key)) != 0;
	}

	public static function firstJustPressed():FlxGamepadInputID
	{
		for (key in [FlxGamepadInputID.A, FlxGamepadInputID.B, FlxGamepadInputID.X, FlxGamepadInputID.Y, FlxGamepadInputID.LEFT_SHOULDER, FlxGamepadInputID.RIGHT_SHOULDER, FlxGamepadInputID.LEFT_TRIGGER, FlxGamepadInputID.RIGHT_TRIGGER, FlxGamepadInputID.START, FlxGamepadInputID.BACK, FlxGamepadInputID.LEFT_STICK_CLICK, FlxGamepadInputID.RIGHT_STICK_CLICK, FlxGamepadInputID.DPAD_UP, FlxGamepadInputID.DPAD_DOWN, FlxGamepadInputID.DPAD_LEFT, FlxGamepadInputID.DPAD_RIGHT])
			if (justPressed(key)) return key;
		return FlxGamepadInputID.NONE;
	}

	static function keyMask(key:FlxGamepadInputID):Int
	{
		var labels = SwitchConfig.layout == "labels";
		return switch (key)
		{
			case FlxGamepadInputID.A: labels ? HidNpadButton.HidNpadButton_A : HidNpadButton.HidNpadButton_B;
			case FlxGamepadInputID.B: labels ? HidNpadButton.HidNpadButton_B : HidNpadButton.HidNpadButton_A;
			case FlxGamepadInputID.X: labels ? HidNpadButton.HidNpadButton_X : HidNpadButton.HidNpadButton_Y;
			case FlxGamepadInputID.Y: labels ? HidNpadButton.HidNpadButton_Y : HidNpadButton.HidNpadButton_X;
			case FlxGamepadInputID.LEFT_SHOULDER: HidNpadButton.HidNpadButton_L | HidNpadButton.HidNpadButton_LeftSL | HidNpadButton.HidNpadButton_RightSL;
			case FlxGamepadInputID.RIGHT_SHOULDER: HidNpadButton.HidNpadButton_R | HidNpadButton.HidNpadButton_LeftSR | HidNpadButton.HidNpadButton_RightSR;
			case FlxGamepadInputID.LEFT_TRIGGER: HidNpadButton.HidNpadButton_ZL;
			case FlxGamepadInputID.RIGHT_TRIGGER: HidNpadButton.HidNpadButton_ZR;
			case FlxGamepadInputID.START: HidNpadButton.HidNpadButton_Plus;
			case FlxGamepadInputID.BACK: HidNpadButton.HidNpadButton_Minus;
			case FlxGamepadInputID.LEFT_STICK_CLICK: HidNpadButton.HidNpadButton_StickL;
			case FlxGamepadInputID.RIGHT_STICK_CLICK: HidNpadButton.HidNpadButton_StickR;
			case FlxGamepadInputID.DPAD_LEFT: HidNpadButton.HidNpadButton_Left;
			case FlxGamepadInputID.DPAD_UP: HidNpadButton.HidNpadButton_Up;
			case FlxGamepadInputID.DPAD_RIGHT: HidNpadButton.HidNpadButton_Right;
			case FlxGamepadInputID.DPAD_DOWN: HidNpadButton.HidNpadButton_Down;
			case FlxGamepadInputID.LEFT_STICK_DIGITAL_LEFT: HidNpadButton.HidNpadButton_StickLLeft;
			case FlxGamepadInputID.LEFT_STICK_DIGITAL_UP: HidNpadButton.HidNpadButton_StickLUp;
			case FlxGamepadInputID.LEFT_STICK_DIGITAL_RIGHT: HidNpadButton.HidNpadButton_StickLRight;
			case FlxGamepadInputID.LEFT_STICK_DIGITAL_DOWN: HidNpadButton.HidNpadButton_StickLDown;
			case FlxGamepadInputID.RIGHT_STICK_DIGITAL_LEFT: HidNpadButton.HidNpadButton_StickRLeft;
			case FlxGamepadInputID.RIGHT_STICK_DIGITAL_UP: HidNpadButton.HidNpadButton_StickRUp;
			case FlxGamepadInputID.RIGHT_STICK_DIGITAL_RIGHT: HidNpadButton.HidNpadButton_StickRRight;
			case FlxGamepadInputID.RIGHT_STICK_DIGITAL_DOWN: HidNpadButton.HidNpadButton_StickRDown;
			case FlxGamepadInputID.ANY: -1;
			default: 0;
		};
	}

	static function extraMask(action:String):Int
	{
		var sticks = SwitchConfig.sticksPlayNotes;
		var shoulders = SwitchConfig.shouldersPlayNotes;
		var navigate = SwitchConfig.rightStickNavigates;
		return switch (action)
		{
			case "note_up": (sticks ? HidNpadButton.HidNpadButton_StickLUp | HidNpadButton.HidNpadButton_StickRUp : 0) | (shoulders ? HidNpadButton.HidNpadButton_R : 0);
			case "note_down": (sticks ? HidNpadButton.HidNpadButton_StickLDown | HidNpadButton.HidNpadButton_StickRDown : 0) | (shoulders ? HidNpadButton.HidNpadButton_L : 0);
			case "note_left": (sticks ? HidNpadButton.HidNpadButton_StickLLeft | HidNpadButton.HidNpadButton_StickRLeft : 0) | (shoulders ? HidNpadButton.HidNpadButton_ZL : 0);
			case "note_right": (sticks ? HidNpadButton.HidNpadButton_StickLRight | HidNpadButton.HidNpadButton_StickRRight : 0) | (shoulders ? HidNpadButton.HidNpadButton_ZR : 0);
			case "ui_up": navigate ? HidNpadButton.HidNpadButton_StickRUp : 0;
			case "ui_down": navigate ? HidNpadButton.HidNpadButton_StickRDown : 0;
			case "ui_left": navigate ? HidNpadButton.HidNpadButton_StickRLeft : 0;
			case "ui_right": navigate ? HidNpadButton.HidNpadButton_StickRRight : 0;
			default: 0;
		};
	}
}
#end
