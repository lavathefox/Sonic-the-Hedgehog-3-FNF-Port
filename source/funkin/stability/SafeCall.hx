package stability;

import diagnostics.Breadcrumbs;

class SafeCall
{
	public static function run(name:String, action:Void->Void):Bool
	{
		try
		{
			action();
			return true;
		}
		catch (e:Dynamic)
		{
			fail(name, e);
			return false;
		}
	}

	public static function value<T>(name:String, action:Void->T, fallback:T):T
	{
		try
		{
			return action();
		}
		catch (e:Dynamic)
		{
			fail(name, e);
			return fallback;
		}
	}

	static function fail(name:String, error:Dynamic):Void
	{
		Breadcrumbs.add('error', name + ': ' + Std.string(error));
		trace('SafeCall: ' + name + ' failed: ' + Std.string(error));
	}
}
