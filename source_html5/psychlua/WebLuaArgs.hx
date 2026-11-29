package psychlua;

#if html5
class WebLuaArgs
{
	public static inline function num(a:Array<Dynamic>, i:Int, def:Float):Float
		return (a.length > i && a[i] != null) ? a[i] : def;

	public static inline function integer(a:Array<Dynamic>, i:Int, def:Int):Int
		return (a.length > i && a[i] != null) ? Std.int(a[i]) : def;

	public static inline function str(a:Array<Dynamic>, i:Int, def:String):String
		return (a.length > i && a[i] != null) ? Std.string(a[i]) : def;

	public static inline function bool(a:Array<Dynamic>, i:Int, def:Bool):Bool
		return (a.length > i && a[i] != null) ? a[i] == true : def;

	public static function safe(v:Dynamic):Dynamic
	{
		if (v == null) return null;
		switch (Type.typeof(v))
		{
			case TInt | TFloat | TBool | TObject:
				return v;
			case TClass(c):
				return (c == String || c == Array) ? v : null;
			default:
				return null;
		}
	}
}
#end
