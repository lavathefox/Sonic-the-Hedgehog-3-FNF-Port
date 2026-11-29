package psychlua;

#if html5
import api.EventBus;
import api.LogAPI;
import api.OptionsAPI;
import api.SonicAPI;
import api.StatsAPI;

using psychlua.WebLuaArgs;

class WebLuaSonic
{
	public static function register(vm:LuaVM):Void
	{
		vm.register("sonicGetInfoJSON", function(a:Array<Dynamic>):Dynamic return SonicAPI.getInfoJSON());
		vm.register("sonicGetPlatform", function(a:Array<Dynamic>):Dynamic return SonicAPI.getPlatform());
		vm.register("sonicGetLastError", function(a:Array<Dynamic>):Dynamic return SonicAPI.getLastError());
		vm.register("sonicSetFlag", function(a:Array<Dynamic>):Dynamic
		{
			SonicAPI.setFlag(a.str(0, ""), a.bool(1, false));
			return null;
		});
		vm.register("sonicGetFlag", function(a:Array<Dynamic>):Dynamic return SonicAPI.getFlag(a.str(0, ""), a.bool(1, false)));

		vm.register("sonicGetPlayer", function(a:Array<Dynamic>):Dynamic return SonicAPI.getPlayer());
		vm.register("sonicSetPlayer", function(a:Array<Dynamic>):Dynamic return SonicAPI.setPlayer(a.str(0, "")));
		vm.register("sonicIsLevelUnlocked", function(a:Array<Dynamic>):Dynamic return SonicAPI.isLevelUnlocked(a.str(0, "")));
		vm.register("sonicUnlockLevel", function(a:Array<Dynamic>):Dynamic return SonicAPI.unlockLevel(a.str(0, "")));
		vm.register("sonicIsLevelCompleted", function(a:Array<Dynamic>):Dynamic return SonicAPI.isLevelCompleted(a.str(0, "")));
		vm.register("sonicCompleteLevel", function(a:Array<Dynamic>):Dynamic
			return SonicAPI.completeLevel(a.str(0, ""), a.integer(1, 0), a.integer(2, 0)));
		vm.register("sonicGetHighscore", function(a:Array<Dynamic>):Dynamic return SonicAPI.getHighscore(a.str(0, "")));
		vm.register("sonicGetRings", function(a:Array<Dynamic>):Dynamic return SonicAPI.getRings());
		vm.register("sonicAddRings", function(a:Array<Dynamic>):Dynamic return SonicAPI.addRings(a.integer(0, 0)));
		vm.register("sonicGetLives", function(a:Array<Dynamic>):Dynamic return SonicAPI.getLives());
		vm.register("sonicSetLives", function(a:Array<Dynamic>):Dynamic return SonicAPI.setLives(a.integer(0, 0)));
		vm.register("sonicCollectEmerald", function(a:Array<Dynamic>):Dynamic return SonicAPI.collectEmerald(a.integer(0, 0)));
		vm.register("sonicHasEmerald", function(a:Array<Dynamic>):Dynamic return SonicAPI.hasEmerald(a.integer(0, 0)));
		vm.register("sonicGetEmeraldCount", function(a:Array<Dynamic>):Dynamic return SonicAPI.getEmeraldCount());
		vm.register("sonicHasAllEmeralds", function(a:Array<Dynamic>):Dynamic return SonicAPI.hasAllEmeralds());
		vm.register("sonicUnlockCharacter", function(a:Array<Dynamic>):Dynamic return SonicAPI.unlockCharacter(a.str(0, "")));
		vm.register("sonicIsCharacterUnlocked", function(a:Array<Dynamic>):Dynamic return SonicAPI.isCharacterUnlocked(a.str(0, "")));
		vm.register("sonicSaveProgress", function(a:Array<Dynamic>):Dynamic return SonicAPI.saveProgress());

		vm.register("optionsList", function(a:Array<Dynamic>):Dynamic return WebLuaArgs.safe(OptionsAPI.list()));
		vm.register("optionsHas", function(a:Array<Dynamic>):Dynamic return OptionsAPI.has(a.str(0, "")));
		vm.register("optionsGet", function(a:Array<Dynamic>):Dynamic
			return WebLuaArgs.safe(OptionsAPI.get(a.str(0, ""), a.length > 1 ? a[1] : null)));
		vm.register("optionsSet", function(a:Array<Dynamic>):Dynamic return OptionsAPI.set(a.str(0, ""), a.length > 1 ? a[1] : null));
		vm.register("optionsGetJSON", function(a:Array<Dynamic>):Dynamic return OptionsAPI.toJson());

		vm.register("statsIncrement", function(a:Array<Dynamic>):Dynamic return StatsAPI.increment(a.str(0, ""), a.num(1, 1)));
		vm.register("statsSet", function(a:Array<Dynamic>):Dynamic return StatsAPI.set(a.str(0, ""), a.num(1, 0)));
		vm.register("statsSetMax", function(a:Array<Dynamic>):Dynamic return StatsAPI.setMax(a.str(0, ""), a.num(1, 0)));
		vm.register("statsGet", function(a:Array<Dynamic>):Dynamic return StatsAPI.get(a.str(0, ""), a.num(1, 0)));
		vm.register("statsSave", function(a:Array<Dynamic>):Dynamic return StatsAPI.save());

		vm.register("emitEvent", function(a:Array<Dynamic>):Dynamic return EventBus.emit(a.str(0, ""), a.length > 1 ? a[1] : null));

		vm.register("logDebug", function(a:Array<Dynamic>):Dynamic
		{
			LogAPI.debug(a.str(0, ""));
			return null;
		});
		vm.register("logInfo", function(a:Array<Dynamic>):Dynamic
		{
			LogAPI.info(a.str(0, ""));
			return null;
		});
		vm.register("logWarn", function(a:Array<Dynamic>):Dynamic
		{
			LogAPI.warn(a.str(0, ""));
			return null;
		});
		vm.register("logError", function(a:Array<Dynamic>):Dynamic
		{
			LogAPI.error(a.str(0, ""));
			return null;
		});
		vm.register("logExport", function(a:Array<Dynamic>):Dynamic return LogAPI.exportToFile(a.str(0, "")));
	}
}
#end
