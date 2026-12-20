package backend;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;

class SwitchPad
{
  public static var forceNintendo:Bool = false;
  public static function anyPressed(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyPressed(map(key));
  public static function anyJustPressed(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyJustPressed(map(key));
  public static function anyJustReleased(key:FlxGamepadInputID):Bool return FlxG.gamepads.anyJustReleased(map(key));

  	public static function isNintendo(?pad:FlxGamepad):Bool
	{
		if (forceNintendo) return true;
		if (pad == null) pad = FlxG.gamepads.lastActive;
		if (pad == null) return false;
		var text = (Std.string(pad.detectedModel) + " " + (pad.name == null ? "" : pad.name)).toLowerCase();
		for (word in ["nintendo", "switch", "joy-con", "joycon", "pro controller"])
			if (text.indexOf(word) != -1) return true;
		return false;
	}

	public static function shouldSwap():Bool
	{
		return ClientPrefs.data.gamepadSwapAB;
	}

	public static function map(key:FlxGamepadInputID):FlxGamepadInputID
	{
		if (!shouldSwap()) return key;
		return switch (key)
		{
			case A: B;
			case B: A;
			case X: Y;
			case Y: X;
			default: key;
		};
	}
}
