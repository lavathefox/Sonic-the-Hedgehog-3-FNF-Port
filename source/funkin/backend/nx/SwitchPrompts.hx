package backend.nx;

import backend.Controls;
import backend.InputFormatter;
import backend.PlatformUtil;

import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;

class SwitchPrompts
{
	public static function padName(key:FlxGamepadInputID):Null<String>
	{
		switch (key)
		{
			case A:
				return 'A';
			case B:
				return 'B';
			case X:
				return 'X';
			case Y:
				return 'Y';
			case LEFT_SHOULDER:
				return 'L';
			case RIGHT_SHOULDER:
				return 'R';
			case LEFT_TRIGGER, LEFT_TRIGGER_BUTTON:
				return 'ZL';
			case RIGHT_TRIGGER, RIGHT_TRIGGER_BUTTON:
				return 'ZR';
			case START:
				return '+';
			case BACK:
				return '-';
			case LEFT_STICK_CLICK:
				return 'L Stick';
			case RIGHT_STICK_CLICK:
				return 'R Stick';
			case DPAD_UP:
				return 'D-Pad Up';
			case DPAD_DOWN:
				return 'D-Pad Down';
			case DPAD_LEFT:
				return 'D-Pad Left';
			case DPAD_RIGHT:
				return 'D-Pad Right';
			case LEFT_STICK_DIGITAL_UP:
				return 'L Stick Up';
			case LEFT_STICK_DIGITAL_DOWN:
				return 'L Stick Down';
			case LEFT_STICK_DIGITAL_LEFT:
				return 'L Stick Left';
			case LEFT_STICK_DIGITAL_RIGHT:
				return 'L Stick Right';
			case RIGHT_STICK_DIGITAL_UP:
				return 'R Stick Up';
			case RIGHT_STICK_DIGITAL_DOWN:
				return 'R Stick Down';
			case RIGHT_STICK_DIGITAL_LEFT:
				return 'R Stick Left';
			case RIGHT_STICK_DIGITAL_RIGHT:
				return 'R Stick Right';
			case NONE:
				return '---';
			default:
				return null;
		}
	}

	public static function label(action:String):String
	{
		var controls:Controls = Controls.instance;
		if (controls == null)
			return action.toUpperCase();

		if (PlatformUtil.gamepadOnly || controls.controllerMode)
		{
			var pads:Array<FlxGamepadInputID> = controls.gamepadBinds.get(action);
			if (pads != null)
				for (pad in pads)
					if (pad != FlxGamepadInputID.NONE)
						return InputFormatter.getGamepadName(pad).toUpperCase();
		}

		var keys:Array<FlxKey> = controls.keyboardBinds.get(action);
		if (keys != null)
			for (key in keys)
				if (key != FlxKey.NONE)
					return InputFormatter.getKeyName(key).toUpperCase();

		return action.toUpperCase();
	}

	public static function press(action:String, suffix:String = ''):String
		return 'PRESS ' + label(action) + (suffix == '' ? '' : ' ' + suffix);

	public static function confirm():String
		return label('accept');

	public static function cancel():String
		return label('back');

	public static function pause():String
		return label('pause');
}
