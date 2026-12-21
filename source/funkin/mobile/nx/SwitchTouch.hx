package mobile.nx;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.input.gamepad.FlxGamepadInputID;

class SwitchTouch
{
	public static function update(camera:FlxCamera):Void
	{
		#if SWITCH_BUILD
		if (camera == null) return;
		if (touching()) camera.alpha = 1;
		else if (usingPad()) camera.alpha = 0;
		#end
	}

	static function touching():Bool
	{
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
			if (touch != null && touch.pressed) return true;
		#end
		return false;
	}

	static function usingPad():Bool
	{
		#if FLX_GAMEPAD
		var pad = FlxG.gamepads.lastActive;
		return pad != null && pad.connected && pad.firstJustPressedID() != FlxGamepadInputID.NONE;
		#else
		return false;
		#end
	}
}
