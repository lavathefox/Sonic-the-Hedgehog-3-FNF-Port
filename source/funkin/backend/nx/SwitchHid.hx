package backend.nx;

#if SWITCH_BUILD
import flixel.input.gamepad.FlxGamepadInputID;

@:keep
@:cppInclude('switch.h')
@:cppFileCode('
static PadState nxPad;
')
#end
class SwitchHid
{
	#if SWITCH_BUILD
	public static var ready(default, null):Bool = false;
	public static var connected(default, null):Bool = false;
	public static var singleJoyCon(default, null):Bool = false;
	public static var handheld(default, null):Bool = false;
	public static var anyInput(default, null):Bool = false;
	public static var everInput(default, null):Bool = false;
	public static var buttons(default, null):Int = 0;
	public static var previous(default, null):Int = 0;
	public static var styleSet(default, null):Int = 0;
	public static var leftX(default, null):Float = 0;
	public static var leftY(default, null):Float = 0;
	public static var rightX(default, null):Float = 0;
	public static var rightY(default, null):Float = 0;
	public static var navX(default, null):Float = 0;
	public static var navY(default, null):Float = 0;

	static final MASKS:Map<Int, Int> = buildMasks();

	static function buildMasks():Map<Int, Int>
	{
		var m:Map<Int, Int> = new Map();
		m.set(cast FlxGamepadInputID.A, 1 << 0);
		m.set(cast FlxGamepadInputID.B, 1 << 1);
		m.set(cast FlxGamepadInputID.X, 1 << 2);
		m.set(cast FlxGamepadInputID.Y, 1 << 3);
		m.set(cast FlxGamepadInputID.LEFT_STICK_CLICK, 1 << 4);
		m.set(cast FlxGamepadInputID.RIGHT_STICK_CLICK, 1 << 5);
		m.set(cast FlxGamepadInputID.LEFT_SHOULDER, (1 << 6) | (1 << 24) | (1 << 26));
		m.set(cast FlxGamepadInputID.RIGHT_SHOULDER, (1 << 7) | (1 << 25) | (1 << 27));
		m.set(cast FlxGamepadInputID.LEFT_TRIGGER, 1 << 8);
		m.set(cast FlxGamepadInputID.LEFT_TRIGGER_BUTTON, 1 << 8);
		m.set(cast FlxGamepadInputID.RIGHT_TRIGGER, 1 << 9);
		m.set(cast FlxGamepadInputID.RIGHT_TRIGGER_BUTTON, 1 << 9);
		m.set(cast FlxGamepadInputID.START, 1 << 10);
		m.set(cast FlxGamepadInputID.BACK, 1 << 11);
		m.set(cast FlxGamepadInputID.DPAD_LEFT, 1 << 12);
		m.set(cast FlxGamepadInputID.DPAD_UP, 1 << 13);
		m.set(cast FlxGamepadInputID.DPAD_RIGHT, 1 << 14);
		m.set(cast FlxGamepadInputID.DPAD_DOWN, 1 << 15);
		m.set(cast FlxGamepadInputID.RIGHT_STICK_DIGITAL_LEFT, 1 << 20);
		m.set(cast FlxGamepadInputID.RIGHT_STICK_DIGITAL_UP, 1 << 21);
		m.set(cast FlxGamepadInputID.RIGHT_STICK_DIGITAL_RIGHT, 1 << 22);
		m.set(cast FlxGamepadInputID.RIGHT_STICK_DIGITAL_DOWN, 1 << 23);
		return m;
	}

	public static function init():Bool
	{
		if (ready)
			return true;

		try
		{
			untyped __cpp__('padConfigureInput(8, HidNpadStyleSet_NpadStandard); padInitializeWithMask(&nxPad, 0xFFULL | (1ULL << HidNpadIdType_Handheld)); padUpdate(&nxPad)');
			ready = true;
			update();
		}
		catch (e:Dynamic)
		{
			ready = false;
		}

		return ready;
	}

	public static function update():Void
	{
		if (!ready)
			return;

		untyped __cpp__('padUpdate(&nxPad)');
		previous = buttons;
		buttons = untyped __cpp__('(int)(unsigned int)(padGetButtons(&nxPad) & 0xFFFFFFFFULL)');
		styleSet = untyped __cpp__('(int)padGetStyleSet(&nxPad)');
		handheld = untyped __cpp__('padIsHandheld(&nxPad)');

		leftX = axis(untyped __cpp__('(int)padGetStickPos(&nxPad, 0).x'));
		leftY = axis(untyped __cpp__('(int)padGetStickPos(&nxPad, 0).y'));
		rightX = axis(untyped __cpp__('(int)padGetStickPos(&nxPad, 1).x'));
		rightY = axis(untyped __cpp__('(int)padGetStickPos(&nxPad, 1).y'));

		connected = styleSet != 0;
		singleJoyCon = (styleSet & 0x18) != 0 && (styleSet & 0x07) == 0;

		navX = leftX;
		navY = leftY;
		if (singleJoyCon && Math.abs(rightX) + Math.abs(rightY) > Math.abs(leftX) + Math.abs(leftY))
		{
			navX = rightX;
			navY = rightY;
		}

		var limit:Float = SwitchConfig.data.stickDeadzone;
		anyInput = buttons != 0 || Math.abs(navX) > limit || Math.abs(navY) > limit;
		if (anyInput)
			everInput = true;
	}

	public static function check(id:FlxGamepadInputID, state:Int):Bool
	{
		if (!ready)
			return false;

		var found:Null<Int> = MASKS.get(cast id);
		if (found == null)
			return false;

		var mask:Int = found;
		var now:Bool = (buttons & mask) != 0;
		var before:Bool = (previous & mask) != 0;

		return switch (state)
		{
			case 0: now;
			case 1: now && !before;
			default: !now && before;
		};
	}

	public static function styleName():String
	{
		if ((styleSet & 1) != 0)
			return 'pro controller';
		if ((styleSet & 2) != 0)
			return 'handheld';
		if ((styleSet & 4) != 0)
			return 'joy-con pair';
		if ((styleSet & 8) != 0)
			return 'joy-con (l)';
		if ((styleSet & 16) != 0)
			return 'joy-con (r)';
		if ((styleSet & 32) != 0)
			return 'gamecube';
		return styleSet == 0 ? 'none' : 'style ' + styleSet;
	}

	public static function hex():String
		return StringTools.hex(buttons, 8);

	static inline function axis(value:Int):Float
		return Math.max(-1, Math.min(1, value / 32767));
	#end
}
