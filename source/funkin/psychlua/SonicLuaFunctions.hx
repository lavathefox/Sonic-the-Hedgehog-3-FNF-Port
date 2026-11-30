package psychlua;

import api.SonicAPI;
import api.OptionsAPI;
import api.StatsAPI;
import api.EventBus;
import api.LogAPI;
import api.SwitchAPI;

class SonicLuaFunctions
{
	public static function implement(funk:FunkinLua)
	{
		var lua:State = funk.lua;

		Lua_helper.add_callback(lua, "sonicGetInfoJSON", function() return SonicAPI.getInfoJSON());
		Lua_helper.add_callback(lua, "sonicGetPlatform", function() return SonicAPI.getPlatform());
		Lua_helper.add_callback(lua, "sonicGetLastError", function() return SonicAPI.getLastError());
		Lua_helper.add_callback(lua, "sonicSetFlag", function(key:String, value:Bool) SonicAPI.setFlag(key, value));
		Lua_helper.add_callback(lua, "sonicGetFlag", function(key:String, ?fallback:Bool = false) return SonicAPI.getFlag(key, fallback));

		Lua_helper.add_callback(lua, "sonicGetPlayer", function() return SonicAPI.getPlayer());
		Lua_helper.add_callback(lua, "sonicSetPlayer", function(name:String) return SonicAPI.setPlayer(name));
		Lua_helper.add_callback(lua, "sonicIsLevelUnlocked", function(level:String) return SonicAPI.isLevelUnlocked(level));
		Lua_helper.add_callback(lua, "sonicUnlockLevel", function(level:String) return SonicAPI.unlockLevel(level));
		Lua_helper.add_callback(lua, "sonicIsLevelCompleted", function(level:String) return SonicAPI.isLevelCompleted(level));
		Lua_helper.add_callback(lua, "sonicCompleteLevel", function(level:String, ?score:Int = 0, ?rings:Int = 0) return SonicAPI.completeLevel(level, score, rings));
		Lua_helper.add_callback(lua, "sonicGetHighscore", function(level:String) return SonicAPI.getHighscore(level));
		Lua_helper.add_callback(lua, "sonicGetRings", function() return SonicAPI.getRings());
		Lua_helper.add_callback(lua, "sonicAddRings", function(amount:Int) return SonicAPI.addRings(amount));
		Lua_helper.add_callback(lua, "sonicGetLives", function() return SonicAPI.getLives());
		Lua_helper.add_callback(lua, "sonicSetLives", function(amount:Int) return SonicAPI.setLives(amount));
		Lua_helper.add_callback(lua, "sonicCollectEmerald", function(id:Int) return SonicAPI.collectEmerald(id));
		Lua_helper.add_callback(lua, "sonicHasEmerald", function(id:Int) return SonicAPI.hasEmerald(id));
		Lua_helper.add_callback(lua, "sonicGetEmeraldCount", function() return SonicAPI.getEmeraldCount());
		Lua_helper.add_callback(lua, "sonicHasAllEmeralds", function() return SonicAPI.hasAllEmeralds());
		Lua_helper.add_callback(lua, "sonicUnlockCharacter", function(id:String) return SonicAPI.unlockCharacter(id));
		Lua_helper.add_callback(lua, "sonicIsCharacterUnlocked", function(id:String) return SonicAPI.isCharacterUnlocked(id));
		Lua_helper.add_callback(lua, "sonicSaveProgress", function() return SonicAPI.saveProgress());

		Lua_helper.add_callback(lua, "optionsList", function() return OptionsAPI.list());
		Lua_helper.add_callback(lua, "optionsHas", function(id:String) return OptionsAPI.has(id));
		Lua_helper.add_callback(lua, "optionsGet", function(id:String, ?fallback:Dynamic = null) return OptionsAPI.get(id, fallback));
		Lua_helper.add_callback(lua, "optionsSet", function(id:String, value:Dynamic) return OptionsAPI.set(id, value));
		Lua_helper.add_callback(lua, "optionsGetJSON", function() return OptionsAPI.toJson());

		Lua_helper.add_callback(lua, "statsIncrement", function(key:String, ?amount:Float = 1) return StatsAPI.increment(key, amount));
		Lua_helper.add_callback(lua, "statsSet", function(key:String, value:Float) return StatsAPI.set(key, value));
		Lua_helper.add_callback(lua, "statsSetMax", function(key:String, value:Float) return StatsAPI.setMax(key, value));
		Lua_helper.add_callback(lua, "statsGet", function(key:String, ?fallback:Float = 0) return StatsAPI.get(key, fallback));
		Lua_helper.add_callback(lua, "statsSave", function() return StatsAPI.save());

		Lua_helper.add_callback(lua, "emitEvent", function(name:String, ?data:Dynamic = null) return EventBus.emit(name, data));

		Lua_helper.add_callback(lua, "logDebug", function(message:String) LogAPI.debug(message));
		Lua_helper.add_callback(lua, "logInfo", function(message:String) LogAPI.info(message));
		Lua_helper.add_callback(lua, "logWarn", function(message:String) LogAPI.warn(message));
		Lua_helper.add_callback(lua, "logError", function(message:String) LogAPI.error(message));
		Lua_helper.add_callback(lua, "logExport", function(path:String) return LogAPI.exportToFile(path));

		Lua_helper.add_callback(lua, "switchIsSwitch", function() return SwitchAPI.isSwitch());
		Lua_helper.add_callback(lua, "switchIsEmulator", function() return SwitchAPI.isEmulator());
		Lua_helper.add_callback(lua, "switchIsDocked", function() return SwitchAPI.isDocked());
		Lua_helper.add_callback(lua, "switchGetHorizonVersion", function() return SwitchAPI.getHorizonVersion());
		Lua_helper.add_callback(lua, "switchGetHeapMB", function() return SwitchAPI.getHeapMB());
		Lua_helper.add_callback(lua, "switchGetMemoryMB", function() return SwitchAPI.getMemoryMB());
		Lua_helper.add_callback(lua, "switchGetDataDir", function() return SwitchAPI.getDataDir());
		Lua_helper.add_callback(lua, "switchGetLogPath", function() return SwitchAPI.getLogPath());
		Lua_helper.add_callback(lua, "switchGetInfoJSON", function() return SwitchAPI.getInfoJSON());
		Lua_helper.add_callback(lua, "switchBreadcrumb", function(tag:String) SwitchAPI.breadcrumb(tag));
		Lua_helper.add_callback(lua, "switchLog", function(message:String) SwitchAPI.logInfo(message));
		Lua_helper.add_callback(lua, "switchLogWarn", function(message:String) SwitchAPI.logWarn(message));
		Lua_helper.add_callback(lua, "switchGetConfig", function(key:String, ?fallback:Dynamic = null) return SwitchAPI.getConfig(key, fallback));
		Lua_helper.add_callback(lua, "switchCollectGarbage", function() SwitchAPI.collectGarbage());
		Lua_helper.add_callback(lua, "switchSetTargetFps", function(fps:Int) return SwitchAPI.setTargetFps(fps));
	}
}
