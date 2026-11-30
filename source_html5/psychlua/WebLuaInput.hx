package psychlua;

#if html5
import backend.Conductor;
import backend.Controls;
import backend.Paths;
import flixel.FlxG;
import flixel.sound.FlxSound;

using StringTools;
using psychlua.WebLuaArgs;

class WebLuaInput
{
	static function controlName(key:String, suffix:String):String
	{
		switch (key.toLowerCase())
		{
			case "left": return "NOTE_LEFT" + suffix;
			case "down": return "NOTE_DOWN" + suffix;
			case "up": return "NOTE_UP" + suffix;
			case "right": return "NOTE_RIGHT" + suffix;
			case "accept": return suffix == "_P" ? "ACCEPT" : null;
			case "back": return suffix == "_P" ? "BACK" : null;
			case "pause": return suffix == "_P" ? "PAUSE" : null;
			case "reset": return suffix == "_P" ? "RESET" : null;
		}
		return null;
	}

	static function control(key:String, suffix:String):Bool
	{
		var n:String = controlName(key, suffix);
		if (n == null || Controls.instance == null) return false;
		return Reflect.getProperty(Controls.instance, n) == true;
	}

	static function mouseButton(name:String):Dynamic
	{
		switch (name.toLowerCase())
		{
			case "middle": return FlxG.mouse.justPressedMiddle;
			case "right": return FlxG.mouse.justPressedRight;
		}
		return FlxG.mouse.justPressed;
	}

	static function sound(tag:String):FlxSound
	{
		var o:Dynamic = WebLuaUtils.variables().get('sound_' + WebLuaUtils.formatVariable(tag));
		if (Std.isOfType(o, FlxSound))
		{
			var s:FlxSound = cast o;
			return s;
		}
		return null;
	}

	public static function register(vm:LuaVM):Void
	{
		vm.register("keyboardJustPressed", function(a:Array<Dynamic>):Dynamic
			return Reflect.getProperty(FlxG.keys.justPressed, a.str(0, "").toUpperCase()) == true);
		vm.register("keyboardPressed", function(a:Array<Dynamic>):Dynamic
			return Reflect.getProperty(FlxG.keys.pressed, a.str(0, "").toUpperCase()) == true);
		vm.register("keyboardReleased", function(a:Array<Dynamic>):Dynamic
			return Reflect.getProperty(FlxG.keys.justReleased, a.str(0, "").toUpperCase()) == true);

		vm.register("keyJustPressed", function(a:Array<Dynamic>):Dynamic
			return control(a.str(0, ""), "_P"));
		vm.register("keyPressed", function(a:Array<Dynamic>):Dynamic
			return control(a.str(0, ""), ""));
		vm.register("keyReleased", function(a:Array<Dynamic>):Dynamic
			return control(a.str(0, ""), "_R"));

		vm.register("mouseClicked", function(a:Array<Dynamic>):Dynamic
			return mouseButton(a.str(0, "left")) == true);
		vm.register("mousePressed", function(a:Array<Dynamic>):Dynamic
		{
			switch (a.str(0, "left").toLowerCase())
			{
				case "middle": return FlxG.mouse.pressedMiddle;
				case "right": return FlxG.mouse.pressedRight;
			}
			return FlxG.mouse.pressed;
		});
		vm.register("mouseReleased", function(a:Array<Dynamic>):Dynamic
		{
			switch (a.str(0, "left").toLowerCase())
			{
				case "middle": return FlxG.mouse.justReleasedMiddle;
				case "right": return FlxG.mouse.justReleasedRight;
			}
			return FlxG.mouse.justReleased;
		});
		vm.register("getMouseX", function(a:Array<Dynamic>):Dynamic
		{
			var p = FlxG.mouse.getScreenPosition(WebLuaUtils.cameraFromString(a.str(0, "camGame")));
			var x:Float = p.x;
			p.put();
			return x;
		});
		vm.register("getMouseY", function(a:Array<Dynamic>):Dynamic
		{
			var p = FlxG.mouse.getScreenPosition(WebLuaUtils.cameraFromString(a.str(0, "camGame")));
			var y:Float = p.y;
			p.put();
			return y;
		});

		vm.register("playSound", function(a:Array<Dynamic>):Dynamic
		{
			var name:String = a.str(0, "");
			var vol:Float = a.num(1, 1);
			var tag:String = a.str(2, "");
			if (tag.length == 0)
			{
				FlxG.sound.play(Paths.sound(name), vol);
				return null;
			}
			tag = WebLuaUtils.formatVariable(tag);
			var key:String = 'sound_' + tag;
			var old:FlxSound = sound(tag);
			if (old != null) old.stop();
			WebLuaUtils.variables().set(key, FlxG.sound.play(Paths.sound(name), vol, a.bool(3, false), null, true, function()
			{
				WebLuaUtils.variables().remove(key);
				WebLua.callAll("onSoundFinished", [tag]);
			}));
			return null;
		});

		vm.register("playMusic", function(a:Array<Dynamic>):Dynamic
		{
			FlxG.sound.playMusic(Paths.music(a.str(0, "")), a.num(1, 1), a.bool(2, false));
			return null;
		});

		vm.register("stopSound", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.stop();
			return null;
		});
		vm.register("pauseSound", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.pause();
			return null;
		});
		vm.register("resumeSound", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.resume();
			return null;
		});
		vm.register("soundFadeIn", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.fadeIn(a.num(1, 1), a.num(2, 0), a.num(3, 1));
			return null;
		});
		vm.register("soundFadeOut", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.fadeOut(a.num(1, 1), a.num(2, 0));
			return null;
		});
		vm.register("getSoundVolume", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			return s == null ? 0 : s.volume;
		});
		vm.register("setSoundVolume", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.volume = a.num(1, 1);
			return null;
		});
		vm.register("getSoundTime", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			return s == null ? 0 : s.time;
		});
		vm.register("setSoundTime", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSound = sound(a.str(0, ""));
			if (s != null) s.time = a.num(1, 0);
			return null;
		});
		vm.register("getSongPosition", function(a:Array<Dynamic>):Dynamic
			return Conductor.songPosition);
	}
}
#end
