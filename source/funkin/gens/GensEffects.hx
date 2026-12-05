package gens;

import backend.ClientPrefs;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxAxes;
import openfl.display.Shader;
import openfl.display.ShaderParameter;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.IErrorHandler;
import states.PlayState;

typedef LiveShader =
{
	var shader:Shader;
	var params:Dynamic;
}

typedef LiveCamera =
{
	var camera:FlxCamera;
	var state:Dynamic;
	var flashDone:Void->Void;
	var fadeDone:Void->Void;
	var shakeDone:Void->Void;
	var filters:Array<BitmapFilter>;
	var shaders:Array<LiveShader>;
}

typedef LiveSprite =
{
	var sprite:FlxSprite;
	var shader:LiveShader;
}

typedef LiveEffects =
{
	var cameras:Array<LiveCamera>;
	var sprites:Array<LiveSprite>;
}

@:access(flixel.FlxCamera)
class GensEffects
{
	static var ATTRIBUTES:Array<String> = ["alpha", "colorMultiplier", "colorOffset", "hasColorTransform", "hasTransform"];

	public static function captureLive(skip:Array<Dynamic>):LiveEffects
	{
		var cameras:Array<LiveCamera> = [];
		for (c in FlxG.cameras.list)
		{
			var shaders:Array<LiveShader> = [];
			if (c.filters != null)
				for (f in c.filters)
					if (Std.isOfType(f, ShaderFilter)) shaders.push(liveShader((cast f : ShaderFilter).shader));

			cameras.push({
				camera: c,
				state: cameraState(c),
				flashDone: c._fxFlashComplete,
				fadeDone: c._fxFadeComplete,
				shakeDone: c._fxShakeComplete,
				filters: c.filters == null ? null : c.filters.copy(),
				shaders: shaders
			});
		}

		var sprites:Array<LiveSprite> = [for (s in shaded(skip)) {sprite: s, shader: liveShader(s.shader)}];
		return {cameras: cameras, sprites: sprites};
	}

	public static function restoreLive(snap:LiveEffects, skip:Array<Dynamic>):Void
	{
		for (item in snap.cameras)
		{
			var c = item.camera;
			if (FlxG.cameras.list.indexOf(c) < 0) continue;
			applyCameraState(c, item.state);
			c._fxFlashComplete = item.flashDone;
			c._fxFadeComplete = item.fadeDone;
			c._fxShakeComplete = item.shakeDone;
			c.filters = item.filters == null ? null : item.filters.copy();
			for (s in item.shaders) applyParams(s.shader, s.params);
		}

		var keep:Array<FlxSprite> = [];
		for (item in snap.sprites)
		{
			if (item.sprite.scale == null) continue;
			item.sprite.shader = cast item.shader.shader;
			applyParams(item.shader.shader, item.shader.params);
			keep.push(item.sprite);
		}
		clearAdded(keep, skip);
	}

	public static function capture(refs:GensRefs, skip:Array<Dynamic>):Dynamic
	{
		var cameras:Array<Dynamic> = [];
		for (c in FlxG.cameras.list)
		{
			var state:Dynamic = cameraState(c);
			var list:Array<Dynamic> = [];
			var complete = true;
			if (c.filters != null)
				for (f in c.filters)
				{
					var record:Dynamic = Std.isOfType(f, ShaderFilter) ? shaderRecord((cast f : ShaderFilter).shader) : null;
					if (record == null || record.name == null) complete = false;
					else list.push(record);
				}
			state.filters = complete ? list : null;
			cameras.push(state);
		}

		var sprites:Array<Dynamic> = [];
		for (s in shaded(skip))
		{
			var path = refs.find(s);
			if (path == null) continue;
			sprites.push({path: path, cls: GensRefs.className(s), shader: shaderRecord(s.shader)});
		}

		return {cameras: cameras, sprites: sprites};
	}

	public static function restore(data:Dynamic, skip:Array<Dynamic>):Void
	{
		if (data == null) return;

		var cameras:Array<Dynamic> = data.cameras;
		if (cameras != null && cameras.length == FlxG.cameras.list.length)
			for (i in 0...cameras.length)
			{
				var c = FlxG.cameras.list[i];
				var state:Dynamic = cameras[i];
				c._fxFlashComplete = null;
				c._fxFadeComplete = null;
				c._fxShakeComplete = null;
				applyCameraState(c, state);
				if (state.filters != null) restoreFilters(c, state.filters);
			}

		var sprites:Array<Dynamic> = data.sprites;
		if (sprites == null) return;

		var keep:Array<FlxSprite> = [];
		for (r in sprites)
		{
			var o:Dynamic = GensRefs.resolve(r.path);
			if (o == null || GensRefs.className(o) != r.cls) continue;
			var sprite:FlxSprite = cast o;
			keep.push(sprite);

			if (sprite.shader == null || !matches(sprite.shader, r.shader))
			{
				var made = create(r.shader.name);
				if (made != null) sprite.shader = cast made;
			}
			if (sprite.shader != null && matches(sprite.shader, r.shader)) applyParams(sprite.shader, r.shader.params);
		}
		clearAdded(keep, skip);
	}

	static function restoreFilters(c:FlxCamera, records:Array<Dynamic>):Void
	{
		var current:Array<BitmapFilter> = c.filters == null ? [] : c.filters.copy();
		if (records.length == 0)
		{
			c.filters = current.filter(function(f) return !Std.isOfType(f, ShaderFilter));
			return;
		}

		var result:Array<BitmapFilter> = [];
		for (r in records)
		{
			var found:ShaderFilter = null;
			for (f in current)
				if (Std.isOfType(f, ShaderFilter) && matches((cast f : ShaderFilter).shader, r))
				{
					found = cast f;
					break;
				}

			if (found != null)
				current.remove(found);
			else
			{
				var made = create(r.name);
				if (made == null) continue;
				found = new ShaderFilter(made);
			}

			applyParams(found.shader, r.params);
			result.push(found);
		}
		c.filters = result;
		c.filtersEnabled = true;
	}

	static function create(name:String):Shader
	{
		#if (!flash && sys)
		var pi = PlayState.instance;
		if (name == null || pi == null || FlxG.state != pi || !ClientPrefs.data.shaders) return null;
		if (!pi.runtimeShaders.exists(name) && !pi.initLuaShader(name)) return null;
		return cast pi.createRuntimeShader(name);
		#else
		return null;
		#end
	}

	static function cameraState(c:FlxCamera):Dynamic
		return {
			flashColor: (c._fxFlashColor : Int),
			flashDuration: c._fxFlashDuration,
			flashAlpha: c._fxFlashAlpha,
			fadeColor: (c._fxFadeColor : Int),
			fadeDuration: c._fxFadeDuration,
			fadeIn: c._fxFadeIn,
			fadeAlpha: c._fxFadeAlpha,
			shakeIntensity: c._fxShakeIntensity,
			shakeDuration: c._fxShakeDuration,
			shakeX: c._fxShakeAxes != null && c._fxShakeAxes.x,
			shakeY: c._fxShakeAxes != null && c._fxShakeAxes.y,
			filtersEnabled: c.filtersEnabled,
			filters: null
		};

	static function applyCameraState(c:FlxCamera, s:Dynamic):Void
	{
		c._fxFlashColor = (s.flashColor : Int);
		c._fxFlashDuration = s.flashDuration;
		c._fxFlashAlpha = s.flashAlpha;
		c._fxFadeColor = (s.fadeColor : Int);
		c._fxFadeDuration = s.fadeDuration;
		c._fxFadeIn = s.fadeIn == true;
		c._fxFadeAlpha = s.fadeAlpha;
		c._fxShakeIntensity = s.shakeIntensity;
		c._fxShakeDuration = s.shakeDuration;
		c._fxShakeAxes = FlxAxes.fromBools(s.shakeX == true, s.shakeY == true);
		c.filtersEnabled = s.filtersEnabled == true;
		c.updateFlashSpritePosition();
	}

	static function shaded(skip:Array<Dynamic>):Array<FlxSprite>
	{
		var out:Array<FlxSprite> = [];
		collect(FlxG.state, skip, out, 0);

		var vars = GensRefs.variables();
		if (vars != null)
			for (value in vars)
				if (value != null && Std.isOfType(value, FlxSprite)) add(cast value, out);

		return out;
	}

	static function collect(o:Dynamic, skip:Array<Dynamic>, out:Array<FlxSprite>, depth:Int):Void
	{
		if (o == null || depth > 8 || skip.indexOf(o) >= 0) return;
		if (Std.isOfType(o, FlxSprite)) add(cast o, out);

		var list = GensRefs.members(o);
		if (list != null)
			for (m in list) collect(m, skip, out, depth + 1);
	}

	static function add(s:FlxSprite, out:Array<FlxSprite>):Void
	{
		if (s.scale != null && s.shader != null && out.indexOf(s) < 0) out.push(s);
	}

	static function clearAdded(keep:Array<FlxSprite>, skip:Array<Dynamic>):Void
	{
		#if (!flash && sys)
		for (s in shaded(skip))
			if (keep.indexOf(s) < 0 && Std.isOfType(s.shader, flixel.addons.display.FlxRuntimeShader)) s.shader = null;
		#end
	}

	static function shaderName(shader:Dynamic):String
	{
		if (!Std.isOfType(shader, IErrorHandler)) return null;
		var name:String = (cast shader : IErrorHandler).shaderName;
		return name == "" ? null : name;
	}

	static function shaderRecord(shader:Dynamic):Dynamic
		return {cls: GensRefs.className(shader), name: shaderName(shader), params: params(shader)};

	static function matches(shader:Dynamic, record:Dynamic):Bool
		return GensRefs.className(shader) == record.cls && shaderName(shader) == record.name;

	static function liveShader(shader:Dynamic):LiveShader
		return {shader: cast shader, params: params(shader)};

	static function params(shader:Dynamic):Dynamic
	{
		var out:Dynamic = {};
		if (shader == null) return out;
		try
		{
			var data:Dynamic = (cast shader : Shader).data;
			for (name in Reflect.fields(data))
			{
				if (StringTools.startsWith(name, "openfl_") || ATTRIBUTES.indexOf(name) >= 0) continue;
				var p:Dynamic = Reflect.field(data, name);
				if (p == null || !Std.isOfType(p, ShaderParameter)) continue;
				var value:Array<Dynamic> = Reflect.getProperty(p, "value");
				if (value != null) Reflect.setField(out, name, [for (v in value) v]);
			}
		}
		catch (e:Dynamic) {}
		return out;
	}

	static function applyParams(shader:Dynamic, saved:Dynamic):Void
	{
		if (shader == null || saved == null) return;
		try
		{
			var data:Dynamic = (cast shader : Shader).data;
			for (name in Reflect.fields(saved))
			{
				var p:Dynamic = Reflect.field(data, name);
				if (p == null) continue;
				var want:Array<Dynamic> = Reflect.field(saved, name);
				var value:Array<Dynamic> = Reflect.getProperty(p, "value");
				if (value != null && value.length == want.length)
					for (i in 0...want.length) value[i] = want[i];
				else
					Reflect.setProperty(p, "value", want.copy());
			}
		}
		catch (e:Dynamic) {}
	}
}
