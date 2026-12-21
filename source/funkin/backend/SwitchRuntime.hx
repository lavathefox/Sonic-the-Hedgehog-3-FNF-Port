package backend;

import flixel.FlxG;

class SwitchRuntime
{
	public static var active(default, null):Bool = false;

	static var clock:Float = 0;

	public static function init():Void
	{
		if (active) return;
		active = true;
		SwitchConfig.load();
		SwitchPad.hook();
		if (FlxG.gamepads != null)
		{
			FlxG.gamepads.deviceConnected.add(SwitchPad.onConnected);
			for (i in 0...8)
			{
				var pad = FlxG.gamepads.getByID(i);
				if (pad != null) SwitchPad.onConnected(pad);
			}
		}
		#if SWITCH_BUILD
		SwitchPad.applyBinds(true);
		NXPad.init();
		#end
		limitFramerate();
		hideCursor();
		FlxG.signals.postStateSwitch.add(onStateSwitched);
		FlxG.signals.postUpdate.add(onPostUpdate);
	}

	static function onStateSwitched():Void
	{
		limitFramerate();
		hideCursor();
		#if SWITCH_BUILD
		SwitchPad.applyBinds(true);
		#end
		collect(true);
	}

	static function onPostUpdate():Void
	{
		clock += FlxG.elapsed;
		if (clock < SwitchConfig.memoryCheckSeconds) return;
		clock = 0;
		collect(false);
	}

	static function limitFramerate():Void
	{
		#if SWITCH_BUILD
		var cap = SwitchConfig.framerate;
		if (FlxG.drawFramerate <= cap && FlxG.updateFramerate <= cap) return;
		FlxG.drawFramerate = cap;
		FlxG.updateFramerate = cap;
		#end
	}

	static function hideCursor():Void
	{
		#if SWITCH_BUILD
		if (SwitchConfig.hideCursor && FlxG.mouse != null)
			FlxG.mouse.visible = false;
		#end
	}

	static function collect(force:Bool):Void
	{
		#if (cpp && SWITCH_BUILD)
		var usedMB = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;
		var musicRunning = FlxG.sound.music != null && FlxG.sound.music.playing;
		var limit = SwitchConfig.memoryLimitMB * (musicRunning ? 1.5 : 1.0);
		if (force || usedMB > limit)
			cpp.vm.Gc.run(true);
		#end
	}
}
