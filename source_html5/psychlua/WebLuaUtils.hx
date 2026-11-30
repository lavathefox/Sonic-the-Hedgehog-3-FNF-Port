package psychlua;

#if html5
import backend.MusicBeatState;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import openfl.display.BlendMode;
import states.PlayState;

using StringTools;

class WebLuaUtils
{
	public static final Function_Stop:String = "##PSYCHLUA_FUNCTIONSTOP";
	public static final Function_Continue:String = "##PSYCHLUA_FUNCTIONCONTINUE";
	public static final Function_StopLua:String = "##PSYCHLUA_FUNCTIONSTOPLUA";
	public static final Function_StopAll:String = "##PSYCHLUA_FUNCTIONSTOPALL";
	public static final instanceMarker:String = "##PSYCHLUA_STRINGTOOBJ";

	public static inline function variables():Map<String, Dynamic>
		return MusicBeatState.getVariables();

	public static function formatVariable(tag:String):String
		return tag.trim().replace(' ', '_').replace('.', '');

	public static inline function target():Dynamic
		return PlayState.instance != null ? cast PlayState.instance : cast MusicBeatState.getState();

	public static function isMap(v:Dynamic):Bool
		return v != null && v.exists != null && v.keyValueIterator != null;

	public static function getObject(name:String):Dynamic
	{
		switch (name)
		{
			case 'this' | 'instance' | 'game':
				return target();
			default:
				var o:Dynamic = variables().get(name);
				if (o == null) o = stepGet(target(), name);
				return o;
		}
	}

	static function readMember(obj:Dynamic, name:String):Dynamic
	{
		if (obj == null) return null;
		if (isMap(obj)) return obj.get(name);
		return Reflect.getProperty(obj, name);
	}

	static function indexGet(cur:Dynamic, key:String):Dynamic
	{
		if (cur == null) return null;
		if (Std.isOfType(cur, Array))
		{
			var arr:Array<Dynamic> = cur;
			return arr[Std.parseInt(key)];
		}
		return readMember(cur, key);
	}

	static function stepGet(obj:Dynamic, part:String):Dynamic
	{
		var br:Int = part.indexOf('[');
		if (br <= 0) return readMember(obj, part);
		var cur:Dynamic = readMember(obj, part.substr(0, br));
		var keys:Array<String> = part.substring(br).split('[');
		for (i in 1...keys.length)
			cur = indexGet(cur, keys[i].substr(0, keys[i].length - 1));
		return cur;
	}

	static function stepSet(obj:Dynamic, part:String, value:Dynamic):Bool
	{
		if (obj == null) return false;
		var br:Int = part.indexOf('[');
		if (br <= 0)
		{
			if (isMap(obj)) obj.set(part, value);
			else Reflect.setProperty(obj, part, value);
			return true;
		}
		var cur:Dynamic = readMember(obj, part.substr(0, br));
		var keys:Array<String> = part.substring(br).split('[');
		for (i in 1...keys.length)
		{
			var k:String = keys[i].substr(0, keys[i].length - 1);
			if (cur == null) return false;
			if (i == keys.length - 1)
			{
				if (Std.isOfType(cur, Array))
				{
					var arr:Array<Dynamic> = cur;
					arr[Std.parseInt(k)] = value;
				}
				else if (isMap(cur)) cur.set(k, value);
				else Reflect.setProperty(cur, k, value);
			}
			else cur = indexGet(cur, k);
		}
		return true;
	}

	public static function getProp(path:String, ?root:Dynamic):Dynamic
	{
		var parts:Array<String> = path.split('.');
		var cur:Dynamic;
		if (root != null) cur = root;
		else cur = getObject(parts.shift());
		for (p in parts)
		{
			if (cur == null) return null;
			cur = stepGet(cur, p);
		}
		return cur;
	}

	public static function setProp(path:String, value:Dynamic, ?root:Dynamic):Bool
	{
		var parts:Array<String> = path.split('.');
		var last:String = parts.pop();
		var cur:Dynamic = root;
		if (cur == null)
		{
			if (parts.length == 0)
			{
				if (variables().exists(last))
				{
					variables().set(last, value);
					return true;
				}
				return stepSet(target(), last, value);
			}
			cur = getObject(parts.shift());
		}
		for (p in parts)
		{
			if (cur == null) return false;
			cur = stepGet(cur, p);
		}
		return stepSet(cur, last, value);
	}

	public static function callMethod(obj:Dynamic, name:String, ?args:Array<Dynamic>):Dynamic
	{
		var fn:Dynamic = Reflect.getProperty(obj, name);
		if (fn == null || !Reflect.isFunction(fn)) return null;
		return Reflect.callMethod(obj, fn, args == null ? [] : parseInstance(args));
	}

	public static function parseInstance(arg:Dynamic):Dynamic
	{
		if (Std.isOfType(arg, Array))
		{
			var list:Array<Dynamic> = arg;
			return [for (v in list) parseInstance(v)];
		}
		if (!Std.isOfType(arg, String)) return arg;
		var s:String = arg;
		if (!s.startsWith(instanceMarker + "::")) return arg;
		s = s.substr(instanceMarker.length + 2);
		var last:Int = s.lastIndexOf("::");
		if (last > -1)
		{
			var cls:Dynamic = Type.resolveClass(s.substr(last + 2));
			return cls == null ? null : getProp(s.substr(0, last), cls);
		}
		return getProp(s);
	}

	public static function toArray(v:Dynamic):Array<Dynamic>
		return Std.isOfType(v, Array) ? cast v : [];

	public static function color(v:Dynamic):FlxColor
	{
		if (v == null) return FlxColor.WHITE;
		if (Std.isOfType(v, String))
		{
			var raw:String = Std.string(v).trim();
			var s:String = raw;
			if (s.startsWith('#')) s = s.substr(1);
			else if (s.startsWith('0x') || s.startsWith('0X')) s = s.substr(2);
			var c:Null<FlxColor> = null;
			if (s.length == 6) c = FlxColor.fromString('#' + s);
			else if (s.length == 8) c = FlxColor.fromString('0x' + s);
			else c = FlxColor.fromString(raw);
			return c == null ? FlxColor.WHITE : c;
		}
		return FlxColor.fromInt(Std.int(v));
	}

	public static function cameraFromString(cam:String):FlxCamera
	{
		var ps:PlayState = PlayState.instance;
		switch (cam.toLowerCase())
		{
			case 'camgame' | 'game': return ps.camGame;
			case 'camhud' | 'hud': return ps.camHUD;
			case 'camother' | 'other': return ps.camOther;
		}
		var camera:Dynamic = variables().get(cam);
		if (camera == null || !Std.isOfType(camera, FlxCamera)) return ps.camGame;
		return camera;
	}

	public static function blendModeFromString(blend:String):BlendMode
	{
		switch (blend.toLowerCase().trim())
		{
			case 'add': return ADD;
			case 'alpha': return ALPHA;
			case 'darken': return DARKEN;
			case 'difference': return DIFFERENCE;
			case 'erase': return ERASE;
			case 'hardlight': return HARDLIGHT;
			case 'invert': return INVERT;
			case 'layer': return LAYER;
			case 'lighten': return LIGHTEN;
			case 'multiply': return MULTIPLY;
			case 'overlay': return OVERLAY;
			case 'screen': return SCREEN;
			case 'subtract': return SUBTRACT;
		}
		return NORMAL;
	}

	public static function easeFromString(ease:String):EaseFunction
	{
		if (ease == null) return FlxEase.linear;
		switch (ease.toLowerCase().trim())
		{
			case 'backin': return FlxEase.backIn;
			case 'backinout': return FlxEase.backInOut;
			case 'backout': return FlxEase.backOut;
			case 'bouncein': return FlxEase.bounceIn;
			case 'bounceinout': return FlxEase.bounceInOut;
			case 'bounceout': return FlxEase.bounceOut;
			case 'circin': return FlxEase.circIn;
			case 'circinout': return FlxEase.circInOut;
			case 'circout': return FlxEase.circOut;
			case 'cubein': return FlxEase.cubeIn;
			case 'cubeinout': return FlxEase.cubeInOut;
			case 'cubeout': return FlxEase.cubeOut;
			case 'elasticin': return FlxEase.elasticIn;
			case 'elasticinout': return FlxEase.elasticInOut;
			case 'elasticout': return FlxEase.elasticOut;
			case 'expoin': return FlxEase.expoIn;
			case 'expoinout': return FlxEase.expoInOut;
			case 'expoout': return FlxEase.expoOut;
			case 'quadin': return FlxEase.quadIn;
			case 'quadinout': return FlxEase.quadInOut;
			case 'quadout': return FlxEase.quadOut;
			case 'quartin': return FlxEase.quartIn;
			case 'quartinout': return FlxEase.quartInOut;
			case 'quartout': return FlxEase.quartOut;
			case 'quintin': return FlxEase.quintIn;
			case 'quintinout': return FlxEase.quintInOut;
			case 'quintout': return FlxEase.quintOut;
			case 'sinein': return FlxEase.sineIn;
			case 'sineinout': return FlxEase.sineInOut;
			case 'sineout': return FlxEase.sineOut;
			case 'smoothstepin': return FlxEase.smoothStepIn;
			case 'smoothstepinout': return FlxEase.smoothStepInOut;
			case 'smoothstepout': return FlxEase.smoothStepOut;
			case 'smootherstepin': return FlxEase.smootherStepIn;
			case 'smootherstepinout': return FlxEase.smootherStepInOut;
			case 'smootherstepout': return FlxEase.smootherStepOut;
		}
		return FlxEase.linear;
	}
}
#end
