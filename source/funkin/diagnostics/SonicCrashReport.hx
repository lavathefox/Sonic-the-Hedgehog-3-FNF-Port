package diagnostics;

import haxe.CallStack;

class SonicCrashReport
{
	public static var lastPath(default, null):Null<String> = null;

	public static function build(error:Dynamic):String
	{
		var out:StringBuf = new StringBuf();

		out.add(SonicReport.header('crash', Std.string(error)));
		out.add(SonicReport.section('Error', describe(error)));
		out.add(SonicReport.section('Stack', SonicReport.safe(stack)));
		out.add(SonicReport.section('Last snapshot', SonicSnapshot.latest()));
		out.add(SonicReport.section('Breadcrumbs', Breadcrumbs.dump()));
		out.add(SonicReport.section('Full debug report', SonicReport.full()));

		return out.toString();
	}

	public static function save(error:Dynamic):Null<String>
	{
		lastPath = SonicReport.save('crash', build(error));
		return lastPath;
	}

	static function stack():String
	{
		return CallStack.toString(CallStack.exceptionStack(true));
	}

	static function describe(error:Dynamic):String
	{
		if (error == null)
			return 'null';

		var type:Class<Dynamic> = Type.getClass(error);

		return Std.string(error) + ' (' + (type == null ? 'unknown type' : Type.getClassName(type)) + ')';
	}
}
