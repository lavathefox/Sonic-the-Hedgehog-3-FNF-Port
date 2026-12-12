package diagnostics;

import flixel.FlxG;
import haxe.Timer;

class Breadcrumbs
{
	static inline var CAPACITY:Int = 40;

	public static var lastState(default, null):String = 'none';
	public static var lastStamp(default, null):Float = 0;
	public static var lastStateStamp(default, null):Float = 0;
	public static var lastTag(default, null):String = '';
	public static var lastMessage(default, null):String = '';

	static var entries:Array<String> = [];
	static var origin:Float = Timer.stamp();
	static var hooked:Bool = false;

	public static function init():Void
	{
		if (hooked) return;
		hooked = true;
		origin = Timer.stamp();

		FlxG.signals.postStateSwitch.add(onStateSwitch);
		FlxG.signals.focusLost.add(onFocusLost);
		FlxG.signals.focusGained.add(onFocusGained);
		FlxG.signals.gameResized.add(onResized);
	}

	public static function add(tag:String, message:String):Void
	{
		var now:Float = Timer.stamp();

		entries.push(Math.round((now - origin) * 1000) + ' ms [' + tag + '] ' + message);

		if (entries.length > CAPACITY)
			entries.shift();

		lastStamp = now;
		lastTag = tag;
		lastMessage = message;

		if (tag == 'state')
			lastStateStamp = now;
	}

	public static function dump():String
	{
		var lines:Array<String> = ['Last ' + entries.length + ' events (current state: ' + lastState + ')'];

		for (entry in entries.copy())
			lines.push(entry);

		return lines.join('\n');
	}

	public static function clear():Void
	{
		entries.resize(0);
	}

	static function onStateSwitch():Void
	{
		lastState = Type.getClassName(Type.getClass(FlxG.state));
		add('state', lastState);
	}

	static function onFocusLost():Void
	{
		add('focus', 'lost');
	}

	static function onFocusGained():Void
	{
		add('focus', 'gained');
	}

	static function onResized(width:Int, height:Int):Void
	{
		add('resize', width + 'x' + height);
	}
}
