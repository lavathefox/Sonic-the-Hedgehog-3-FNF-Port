package debug.tools;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import haxe.Timer;
import openfl.display.Stage;
import openfl.events.KeyboardEvent;

class InputMonitor
{
	public static var historySize:Int = 12;

	public static var totalPresses(default, null):Int = 0;

	static final held:Array<Int> = [];
	static final history:Array<String> = [];
	static final stamps:Array<Float> = [];

	static var target:Null<Stage> = null;

	public static function attach(stage:Null<Stage>):Void
	{
		if (stage == null || target == stage)
			return;

		detach();

		target = stage;
		stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		stage.addEventListener(KeyboardEvent.KEY_UP, onKeyUp);
	}

	public static function detach():Void
	{
		if (target == null)
			return;

		target.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		target.removeEventListener(KeyboardEvent.KEY_UP, onKeyUp);
		target = null;
		held.resize(0);
	}

	public static function clear():Void
	{
		held.resize(0);
		history.resize(0);
		stamps.resize(0);
		totalPresses = 0;
	}

	public static function heldLine():String
	{
		if (held.length == 0)
			return 'none';

		return [for (code in held) keyName(code)].join(' + ');
	}

	public static function lastLine(count:Int = 6):String
	{
		if (history.length == 0)
			return 'none';

		final start:Int = history.length > count ? history.length - count : 0;

		return history.slice(start).join(' ');
	}

	public static function pressRate():Int
	{
		final now:Float = Timer.stamp();

		while (stamps.length > 0 && now - stamps[0] > 1)
			stamps.shift();

		return stamps.length;
	}

	public static function pointerLine():String
	{
		final owner:Null<Stage> = target;

		if (owner == null)
			return 'n/a';

		return 'x ' + Std.int(owner.mouseX) + ' • y ' + Std.int(owner.mouseY);
	}

	public static function padLine():String
	{
		var count:Int = 0;

		try
		{
			if (FlxG.gamepads != null)
				count = FlxG.gamepads.numActiveGamepads;
		}
		catch (e:Dynamic) {}

		return 'Gamepads: ' + count;
	}

	static function onKeyDown(event:KeyboardEvent):Void
	{
		final code:Int = event.keyCode;

		if (held.indexOf(code) >= 0)
			return;

		held.push(code);
		totalPresses++;
		stamps.push(Timer.stamp());

		history.push(keyName(code));

		while (history.length > historySize)
			history.shift();
	}

	static function onKeyUp(event:KeyboardEvent):Void
	{
		held.remove(event.keyCode);
	}

	static function keyName(code:Int):String
	{
		final key:FlxKey = code;
		final name:Null<String> = FlxKey.toStringMap.get(key);

		return name != null ? name : '#' + code;
	}
}
