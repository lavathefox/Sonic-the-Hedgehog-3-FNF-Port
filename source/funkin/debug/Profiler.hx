package debug;

import flixel.FlxG;
import haxe.Timer;

class ProfilerSection
{
	public final name:String;

	public var avgMs:Float = 0;

	public var peakMs:Float = 0;

	public var calls:Int = 0;

	var startedAt:Float = 0;
	var open:Bool = false;
	var frameMs:Float = 0;
	var frameCalls:Int = 0;

	public function new(name:String)
	{
		this.name = name;
	}

	public inline function begin(now:Float):Void
	{
		startedAt = now;
		open = true;
	}

	public inline function end(now:Float):Void
	{
		if (!open)
			return;

		open = false;
		frameMs += (now - startedAt) * 1000;
		frameCalls++;
	}

	public function commit():Void
	{
		if (frameCalls == 0 && avgMs < 0.005)
		{
			avgMs = 0;
			peakMs = 0;
			calls = 0;
			return;
		}

		avgMs += (frameMs - avgMs) * 0.1;
		peakMs = frameMs > peakMs ? frameMs : peakMs * 0.99;
		calls = frameCalls;

		frameMs = 0;
		frameCalls = 0;
		open = false;
	}
}

class Profiler
{
	public static var enabled(default, set):Bool = false;

	static final sections:Map<String, ProfilerSection> = new Map();
	static final ordered:Array<ProfilerSection> = [];
	static var attached:Bool = false;

	public static inline function begin(name:String):Void
	{
		if (enabled)
			get(name).begin(Timer.stamp());
	}

	public static inline function end(name:String):Void
	{
		if (enabled)
			get(name).end(Timer.stamp());
	}

	public static inline function measure<T>(name:String, work:Void->T):T
	{
		if (!enabled)
			return work();

		final section:ProfilerSection = get(name);

		section.begin(Timer.stamp());
		final result:T = work();
		section.end(Timer.stamp());

		return result;
	}

	public static function endFrame():Void
	{
		if (!enabled)
			return;

		for (section in ordered)
			section.commit();
	}

	public static function find(name:String):Null<ProfilerSection>
	{
		return sections.get(name);
	}

	public static function top(count:Int):Array<ProfilerSection>
	{
		final copy:Array<ProfilerSection> = ordered.copy();

		copy.sort(function(a:ProfilerSection, b:ProfilerSection):Int
		{
			return a.avgMs < b.avgMs ? 1 : (a.avgMs > b.avgMs ? -1 : 0);
		});

		return copy.length > count ? copy.slice(0, count) : copy;
	}

	public static function reset():Void
	{
		sections.clear();
		ordered.resize(0);
	}

	public static function attachFlixel():Void
	{
		if (attached || FlxG.signals == null)
			return;

		attached = true;

		FlxG.signals.preUpdate.add(onPreUpdate);
		FlxG.signals.postUpdate.add(onPostUpdate);
		FlxG.signals.preDraw.add(onPreDraw);
		FlxG.signals.postDraw.add(onPostDraw);
	}

	public static function detachFlixel():Void
	{
		if (!attached || FlxG.signals == null)
			return;

		attached = false;

		FlxG.signals.preUpdate.remove(onPreUpdate);
		FlxG.signals.postUpdate.remove(onPostUpdate);
		FlxG.signals.preDraw.remove(onPreDraw);
		FlxG.signals.postDraw.remove(onPostDraw);
	}

	static function get(name:String):ProfilerSection
	{
		var section:Null<ProfilerSection> = sections.get(name);

		if (section == null)
		{
			section = new ProfilerSection(name);
			sections.set(name, section);
			ordered.push(section);
		}

		return section;
	}

	static function onPreUpdate():Void
		begin('update');

	static function onPostUpdate():Void
		end('update');

	static function onPreDraw():Void
		begin('draw');

	static function onPostDraw():Void
		end('draw');

	static function set_enabled(value:Bool):Bool
	{
		if (enabled == value)
			return value;

		enabled = value;

		if (!value)
		{
			for (section in ordered)
				section.commit();
		}

		return value;
	}
}
