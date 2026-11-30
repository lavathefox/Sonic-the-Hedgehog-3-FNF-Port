package psychlua;

#if html5
import backend.Paths;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import states.PlayState;

using StringTools;
using psychlua.WebLuaArgs;

class WebLuaText
{
	static function text(tag:String):FlxText
	{
		var o:Dynamic = WebLuaUtils.variables().get(WebLuaUtils.formatVariable(tag));
		if (Std.isOfType(o, FlxText))
		{
			var t:FlxText = cast o;
			return t;
		}
		return null;
	}

	public static function register(vm:LuaVM):Void
	{
		vm.register("makeLuaText", function(a:Array<Dynamic>):Dynamic
		{
			var tag:String = WebLuaUtils.formatVariable(a.str(0, ""));
			WebLuaSprites.destroyObject(tag);
			var t:FlxText = new FlxText(a.num(3, 0), a.num(4, 0), a.integer(2, 0), a.str(1, ""), 16);
			t.setBorderStyle(FlxTextBorderStyle.OUTLINE, FlxColor.BLACK, 2);
			t.scrollFactor.set();
			t.cameras = [PlayState.instance.camHUD];
			WebLuaUtils.variables().set(tag, t);
			return null;
		});

		vm.register("addLuaText", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			PlayState.instance.add(t);
			return true;
		});

		vm.register("removeLuaText", function(a:Array<Dynamic>):Dynamic
		{
			var tag:String = WebLuaUtils.formatVariable(a.str(0, ""));
			if (a.bool(1, true)) WebLuaSprites.destroyObject(tag);
			else
			{
				var t:FlxText = text(tag);
				if (t != null) PlayState.instance.remove(t, true);
			}
			return null;
		});

		vm.register("luaTextExists", function(a:Array<Dynamic>):Dynamic
			return text(a.str(0, "")) != null);

		vm.register("setTextString", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.text = a.str(1, "");
			return true;
		});

		vm.register("getTextString", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			return t == null ? null : t.text;
		});

		vm.register("setTextSize", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.size = a.integer(1, 16);
			return true;
		});

		vm.register("getTextSize", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			return t == null ? 0 : t.size;
		});

		vm.register("setTextWidth", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.fieldWidth = a.num(1, 0);
			return true;
		});

		vm.register("setTextColor", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.color = WebLuaUtils.color(a.length > 1 ? a[1] : "FFFFFF");
			return true;
		});

		vm.register("setTextBorder", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			var size:Float = a.num(1, 2);
			if (size > 0) t.setBorderStyle(FlxTextBorderStyle.OUTLINE, WebLuaUtils.color(a.length > 2 ? a[2] : "000000"), size);
			else t.borderStyle = FlxTextBorderStyle.NONE;
			return true;
		});

		vm.register("setTextFont", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.font = Paths.font(a.str(1, "vcr.ttf"));
			return true;
		});

		vm.register("setTextItalic", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			t.italic = a.bool(1, true);
			return true;
		});

		vm.register("setTextAlignment", function(a:Array<Dynamic>):Dynamic
		{
			var t:FlxText = text(a.str(0, ""));
			if (t == null) return false;
			switch (a.str(1, "left").toLowerCase())
			{
				case "center": t.alignment = FlxTextAlign.CENTER;
				case "right": t.alignment = FlxTextAlign.RIGHT;
				case "justify": t.alignment = FlxTextAlign.JUSTIFY;
				default: t.alignment = FlxTextAlign.LEFT;
			}
			return true;
		});
	}
}
#end
