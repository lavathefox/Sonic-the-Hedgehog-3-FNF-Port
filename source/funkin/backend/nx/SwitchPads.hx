package backend.nx;

#if SWITCH_BUILD
import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
#end

class SwitchPads
{
	#if SWITCH_BUILD
	public static var single(default, null):Bool = false;
	public static var pro(default, null):Bool = false;
	public static var padName(default, null):String = '';

	public static function refresh():Void
	{
		single = false;
		pro = false;
		padName = '';

		var mode:String = SwitchConfig.data.joyConMode;

		if (SwitchInput.hidActive() && SwitchHid.connected)
		{
			padName = SwitchHid.styleName();
			pro = (SwitchHid.styleSet & 1) != 0;
			if (mode == 'on')
				single = true;
			else if (mode == 'auto')
				single = SwitchHid.singleJoyCon;
			return;
		}

		if (FlxG.gamepads == null || FlxG.gamepads.numActiveGamepads < 1)
			return;

		var pad:FlxGamepad = FlxG.gamepads.firstActive;
		padName = nameOf(pad);
		pro = padName.indexOf('pro controller') >= 0;

		if (mode == 'on')
			single = true;
		else if (mode == 'auto')
			single = FlxG.gamepads.numActiveGamepads == 1 && isSingleJoyCon(padName);
	}

	public static function nameOf(pad:FlxGamepad):String
	{
		if (pad == null)
			return '';
		try
		{
			var value:Dynamic = Reflect.getProperty(pad, 'name');
			if (value != null)
				return Std.string(value).toLowerCase();
		}
		catch (e:Dynamic) {}
		return '';
	}

	public static function isSingleJoyCon(name:String):Bool
	{
		if (name == null || name.length == 0)
			return false;
		var joy:Bool = name.indexOf('joy-con') >= 0 || name.indexOf('joycon') >= 0;
		if (!joy)
			return false;
		return name.indexOf('(l/r)') < 0 && name.indexOf('pair') < 0 && name.indexOf('dual') < 0;
	}
	#end
}
