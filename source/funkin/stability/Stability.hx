package stability;

import diagnostics.Breadcrumbs;
import diagnostics.FreezeWatchdog;
import diagnostics.SonicSnapshot;

class Stability
{
	public static var initialized(default, null):Bool = false;

	public static function init():Void
	{
		if (initialized) return;
		initialized = true;

		Breadcrumbs.init();
		SonicSnapshot.init();
		SafeMode.begin();
		FreezeWatchdog.start();
	}
}
