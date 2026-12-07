package debug.tools;

import flixel.FlxG;

class OverlayLayout
{
	public static final SCALES:Array<Float> = [0.75, 1, 1.25, 1.5, 2];
	public static final OPACITIES:Array<Float> = [0.2, 0.35, 0.5, 0.7, 0.85, 1];
	public static final ANCHORS:Array<String> = ['Top left', 'Top right', 'Bottom left', 'Bottom right'];

	static inline var SAVE_ANCHOR:String = 'debugOverlayAnchor';
	static inline var SAVE_SCALE:String = 'debugOverlayScale';
	static inline var SAVE_OPACITY:String = 'debugOverlayOpacity';
	static inline var SAVE_COMPACT:String = 'debugOverlayCompact';

	public static var anchor(default, null):Int = 0;
	public static var scaleIndex(default, null):Int = 1;
	public static var opacityIndex(default, null):Int = 0;
	public static var compact(default, null):Bool = false;

	public static var scale(get, never):Float;

	public static function load():Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
			{
				final data:Dynamic = FlxG.save.data;

				final savedAnchor:Dynamic = Reflect.field(data, SAVE_ANCHOR);
				final savedScale:Dynamic = Reflect.field(data, SAVE_SCALE);
				final savedOpacity:Dynamic = Reflect.field(data, SAVE_OPACITY);
				final savedCompact:Dynamic = Reflect.field(data, SAVE_COMPACT);

				if (savedAnchor != null)
					anchor = clamp(Std.int(savedAnchor), ANCHORS.length);

				if (savedScale != null)
					scaleIndex = clamp(Std.int(savedScale), SCALES.length);

				if (savedOpacity != null)
					opacityIndex = clamp(Std.int(savedOpacity), OPACITIES.length + 1);

				if (savedCompact != null)
					compact = savedCompact == true;
			}
		}
		catch (e:Dynamic) {}
	}

	public static function cycleAnchor(step:Int = 1):String
	{
		anchor = wrap(anchor + step, ANCHORS.length);
		save(SAVE_ANCHOR, anchor);
		return ANCHORS[anchor];
	}

	public static function cycleScale(step:Int = 1):Float
	{
		scaleIndex = wrap(scaleIndex + step, SCALES.length);
		save(SAVE_SCALE, scaleIndex);
		return scale;
	}

	public static function cycleOpacity(step:Int = 1):String
	{
		opacityIndex = wrap(opacityIndex + step, OPACITIES.length + 1);
		save(SAVE_OPACITY, opacityIndex);
		return opacityLabel();
	}

	public static function toggleCompact():Bool
	{
		compact = !compact;
		save(SAVE_COMPACT, compact);
		return compact;
	}

	public static function reset():Void
	{
		anchor = 0;
		scaleIndex = 1;
		opacityIndex = 0;
		compact = false;

		save(SAVE_ANCHOR, anchor);
		save(SAVE_SCALE, scaleIndex);
		save(SAVE_OPACITY, opacityIndex);
		save(SAVE_COMPACT, compact);
	}

	public static function panelAlpha(base:Float):Float
	{
		return opacityIndex <= 0 ? base : OPACITIES[opacityIndex - 1];
	}

	public static function opacityLabel():String
	{
		return opacityIndex <= 0 ? 'Auto' : Math.round(OPACITIES[opacityIndex - 1] * 100) + '%';
	}

	public static inline function isRight():Bool
	{
		return anchor == 1 || anchor == 3;
	}

	public static inline function isBottom():Bool
	{
		return anchor == 2 || anchor == 3;
	}

	public static function describe():String
	{
		return ANCHORS[anchor] + ' • x' + scale + ' • opacity ' + opacityLabel() + (compact ? ' • compact' : '');
	}

	static function save(key:String, value:Dynamic):Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
				Reflect.setField(FlxG.save.data, key, value);
		}
		catch (e:Dynamic) {}
	}

	static inline function clamp(value:Int, length:Int):Int
		return value < 0 ? 0 : (value >= length ? length - 1 : value);

	static inline function wrap(index:Int, length:Int):Int
		return ((index % length) + length) % length;

	static function get_scale():Float
		return SCALES[clamp(scaleIndex, SCALES.length)];
}
