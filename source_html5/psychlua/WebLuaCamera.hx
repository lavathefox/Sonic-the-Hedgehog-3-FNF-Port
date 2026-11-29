package psychlua;

#if html5
import backend.Conductor;
import states.PlayState;

using psychlua.WebLuaArgs;

class WebLuaCamera
{
	public static function register(vm:LuaVM):Void
	{
		vm.register("cameraShake", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).shake(a.num(1, 0.01), a.num(2, 0.5));
			return null;
		});

		vm.register("cameraFlash", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).flash(WebLuaUtils.color(a.length > 1 ? a[1] : "FFFFFF"), a.num(2, 0.5), null, a.bool(3, false));
			return null;
		});

		vm.register("cameraFade", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).fade(WebLuaUtils.color(a.length > 1 ? a[1] : "000000"), a.num(2, 0.5), a.bool(4, false), null, a.bool(3, false));
			return null;
		});

		vm.register("cameraSetScroll", function(a:Array<Dynamic>):Dynamic
		{
			var cam = WebLuaUtils.cameraFromString(a.str(0, "camGame"));
			cam.scroll.set(a.num(1, 0), a.num(2, 0));
			return null;
		});

		vm.register("cameraSetZoom", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).zoom = a.num(1, 1);
			return null;
		});

		vm.register("cameraGetZoom", function(a:Array<Dynamic>):Dynamic
			return WebLuaUtils.cameraFromString(a.str(0, "camGame")).zoom);

		vm.register("cameraSetAngle", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).angle = a.num(1, 0);
			return null;
		});

		vm.register("cameraSetBgColor", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.cameraFromString(a.str(0, "camGame")).bgColor = WebLuaUtils.color(a.length > 1 ? a[1] : "000000");
			return null;
		});

		vm.register("triggerEvent", function(a:Array<Dynamic>):Dynamic
		{
			WebLuaUtils.callMethod(PlayState.instance, "triggerEvent", [a.str(0, ""), a.str(1, ""), a.str(2, ""), Conductor.songPosition]);
			return null;
		});
	}
}
#end
