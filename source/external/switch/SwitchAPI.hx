package;

import flixel.FlxG;
import haxe.io.Path;

#if (cpp && SWITCH_BUILD)
@:cppFileCode('
#include <switch.h>
#include <string>
#include <cstring>

namespace SonicSwitchAPI
{
    static bool psmReady = false;
    static bool nifmReady = false;
    static bool setReady = false;
    static bool setsysReady = false;
    static bool tsReady = false;
    static HidVibrationDeviceHandle handles[2];
    static int handleCount = 0;
    static HidNpadIdType handleId = HidNpadIdType_No1;
    static u32 handleStyle = 0;
    static std::string keyboardText;

    static void open()
    {
        if (!psmReady) psmReady = R_SUCCEEDED(psmInitialize());
        if (!nifmReady) nifmReady = R_SUCCEEDED(nifmInitialize(NifmServiceType_User));
        if (!setReady) setReady = R_SUCCEEDED(setInitialize());
        if (!setsysReady) setsysReady = R_SUCCEEDED(setsysInitialize());
        if (!tsReady) tsReady = R_SUCCEEDED(tsInitialize());
    }

    static void close()
    {
        if (tsReady) tsExit();
        if (setsysReady) setsysExit();
        if (setReady) setExit();
        if (nifmReady) nifmExit();
        if (psmReady) psmExit();
        psmReady = nifmReady = setReady = setsysReady = tsReady = false;
        handleCount = 0;
        handleStyle = 0;
    }

    static bool docked()
    {
        return appletGetOperationMode() == AppletOperationMode_Console;
    }

    static bool focused()
    {
        return appletGetFocusState() == AppletFocusState_InFocus;
    }

    static bool fullMemory()
    {
        AppletType type = appletGetAppletType();
        return type == AppletType_Application || type == AppletType_SystemApplication;
    }

    static int battery()
    {
        u32 value = 0;
        return psmReady && R_SUCCEEDED(psmGetBatteryChargePercentage(&value)) ? (int)value : -1;
    }

    static int charger()
    {
        PsmChargerType type = PsmChargerType_Unconnected;
        return psmReady && R_SUCCEEDED(psmGetChargerType(&type)) ? (int)type : -1;
    }

    static bool network(int* type, int* strength)
    {
        NifmInternetConnectionType connection = (NifmInternetConnectionType)0;
        NifmInternetConnectionStatus status = (NifmInternetConnectionStatus)0;
        u32 bars = 0;
        if (!nifmReady || R_FAILED(nifmGetInternetConnectionStatus(&connection, &bars, &status))) return false;
        if (status != NifmInternetConnectionStatus_Connected) return false;
        *type = (int)connection;
        *strength = (int)bars;
        return true;
    }

    static int networkType()
    {
        int type = 0, strength = 0;
        return network(&type, &strength) ? type : 0;
    }

    static int wifiStrength()
    {
        int type = 0, strength = 0;
        return network(&type, &strength) && type == NifmInternetConnectionType_WiFi ? strength : 0;
    }

    static const char* language()
    {
        static char text[sizeof(u64) + 1];
        u64 code = 0;
        if (!setReady || R_FAILED(setGetSystemLanguage(&code))) return "en-US";
        std::memcpy(text, &code, sizeof(code));
        text[sizeof(code)] = 0;
        return text;
    }

    static bool darkTheme()
    {
        ColorSetId theme = ColorSetId_Light;
        return setsysReady && R_SUCCEEDED(setsysGetColorSetId(&theme)) && theme == ColorSetId_Dark;
    }

    static double temperature()
    {
        if (!tsReady) return -1;
        if (hosversionAtLeast(10, 0, 0))
        {
            TsSession session;
            float value = -1;
            if (R_FAILED(tsOpenSession(&session, TsDeviceCode_LocationExternal))) return -1;
            Result rc = tsSessionGetTemperature(&session, &value);
            tsSessionClose(&session);
            return R_SUCCEEDED(rc) ? value : -1;
        }
        s32 value = 0;
        return R_SUCCEEDED(tsGetTemperature(TsLocation_External, &value)) ? value : -1;
    }

    static double totalMemory()
    {
        u64 value = 0;
        return R_SUCCEEDED(svcGetInfo(&value, InfoType_TotalMemorySize, CUR_PROCESS_HANDLE, 0)) ? (double)value : 0;
    }

    static bool boost(bool enabled)
    {
        if (!hosversionAtLeast(7, 0, 0)) return false;
        return R_SUCCEEDED(appletSetCpuBoostMode(enabled ? ApmCpuBoostMode_FastLoad : ApmCpuBoostMode_Normal));
    }

    static bool prepareVibration()
    {
        HidNpadIdType id = HidNpadIdType_No1;
        u32 style = hidGetNpadStyleSet(id);
        if (style == 0)
        {
            id = HidNpadIdType_Handheld;
            style = hidGetNpadStyleSet(id);
        }
        if (handleCount > 0 && id == handleId && style == handleStyle) return true;

        handleCount = 0;
        handleId = id;
        handleStyle = style;
        const u32 pairs[] = {HidNpadStyleTag_NpadHandheld, HidNpadStyleTag_NpadFullKey, HidNpadStyleTag_NpadJoyDual};
        for (u32 tag : pairs)
        {
            if ((style & tag) == 0) continue;
            if (R_SUCCEEDED(hidInitializeVibrationDevices(handles, 2, id, (HidNpadStyleTag)tag))) handleCount = 2;
            return handleCount > 0;
        }
        const u32 singles[] = {HidNpadStyleTag_NpadJoyLeft, HidNpadStyleTag_NpadJoyRight};
        for (u32 tag : singles)
        {
            if ((style & tag) == 0) continue;
            if (R_SUCCEEDED(hidInitializeVibrationDevices(handles, 1, id, (HidNpadStyleTag)tag))) handleCount = 1;
            return handleCount > 0;
        }
        return false;
    }

    static bool vibrate(double low, double high)
    {
        if (!prepareVibration()) return false;
        HidVibrationValue values[2];
        for (int i = 0; i < 2; i++)
        {
            values[i].amp_low = (float)low;
            values[i].freq_low = 160.0f;
            values[i].amp_high = (float)high;
            values[i].freq_high = 320.0f;
        }
        return R_SUCCEEDED(hidSendVibrationValues(handles, values, handleCount));
    }

    static bool keyboard(const char* header, const char* initial, int maxLength)
    {
        std::string headerText(header ? header : "");
        std::string initialText(initial ? initial : "");
        std::string buffer((size_t)maxLength * 4 + 1, 0);
        bool accepted = false;
        keyboardText.clear();
        ::hx::EnterGCFreeZone();
        SwkbdConfig config;
        if (R_SUCCEEDED(swkbdCreate(&config, 0)))
        {
            swkbdConfigMakePresetDefault(&config);
            swkbdConfigSetHeaderText(&config, headerText.c_str());
            swkbdConfigSetInitialText(&config, initialText.c_str());
            swkbdConfigSetStringLenMax(&config, (u32)maxLength);
            accepted = R_SUCCEEDED(swkbdShow(&config, &buffer[0], buffer.size()));
            swkbdClose(&config);
        }
        ::hx::ExitGCFreeZone();
        if (accepted) keyboardText = buffer.c_str();
        return accepted;
    }

    static bool errorDialog(const char* message, const char* details)
    {
        std::string messageText(message ? message : "");
        std::string detailsText(details ? details : "");
        ErrorApplicationConfig config;
        ::hx::EnterGCFreeZone();
        Result rc = errorApplicationCreate(&config, messageText.c_str(), detailsText.empty() ? NULL : detailsText.c_str());
        if (R_SUCCEEDED(rc)) rc = errorApplicationShow(&config);
        ::hx::ExitGCFreeZone();
        return R_SUCCEEDED(rc);
    }

    static bool controllerApplet(int maxPlayers)
    {
        HidLaControllerSupportArg arg;
        hidLaCreateControllerSupportArg(&arg);
        arg.hdr.player_count_min = 1;
        arg.hdr.player_count_max = (s8)maxPlayers;
        arg.hdr.enable_single_mode = maxPlayers == 1 ? 1 : 0;
        ::hx::EnterGCFreeZone();
        Result rc = hidLaShowControllerSupport(NULL, &arg);
        ::hx::ExitGCFreeZone();
        return R_SUCCEEDED(rc);
    }
}
')
#end
class SwitchAPI
{
    public static inline var ROOT:String = "sdmc:/switch/Sonic3-FNF-Port";

    public static var initialized(default, null):Bool = false;
    public static var docked(default, null):Bool = false;
    public static var focused(default, null):Bool = true;
    public static var keepAwake(default, null):Bool = false;
    public static var cpuBoost(default, null):Bool = false;
    public static var exitLocked(default, null):Bool = false;
    public static var vibrationEnabled(default, set):Bool = true;
    public static var lowBatteryLevel:Int = 15;

    public static var onDockChanged:Bool->Void = null;
    public static var onFocusChanged:Bool->Void = null;
    public static var onLowBattery:Int->Void = null;

    static inline var BATTERY_INTERVAL:Float = 10;

    static var vibrationTime:Float = 0;
    static var batteryClock:Float = 0;
    static var batteryWarned:Bool = false;

    public static inline function isSwitch():Bool
    {
        #if SWITCH_BUILD
        return true;
        #else
        return false;
        #end
    }

    public static function initialize():Bool
    {
        #if (cpp && SWITCH_BUILD)
        if (initialized) return true;
        untyped __cpp__("SonicSwitchAPI::open()");
        docked = isDocked();
        focused = isFocused();
        batteryClock = BATTERY_INTERVAL;
        batteryWarned = false;
        initialized = true;
        if (FlxG.signals != null) FlxG.signals.postUpdate.add(update);
        return true;
        #else
        return false;
        #end
    }

    public static function dispose():Void
    {
        if (!initialized) return;
        if (FlxG.signals != null) FlxG.signals.postUpdate.remove(update);
        stopVibration();
        setCpuBoost(false);
        setKeepAwake(false);
        setExitLocked(false);
        #if (cpp && SWITCH_BUILD)
        untyped __cpp__("SonicSwitchAPI::close()");
        #end
        initialized = false;
        onDockChanged = null;
        onFocusChanged = null;
        onLowBattery = null;
    }

    public static function isDocked():Bool
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::docked()");
        #else
        return false;
        #end
    }

    public static function isHandheld():Bool
    {
        return isSwitch() && !isDocked();
    }

    public static function isFocused():Bool
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::focused()");
        #else
        return true;
        #end
    }

    public static function hasFullMemory():Bool
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::fullMemory()");
        #else
        return true;
        #end
    }

    public static function getTotalMemoryMB():Int
    {
        #if (cpp && SWITCH_BUILD)
        var bytes:Float = untyped __cpp__("SonicSwitchAPI::totalMemory()");
        return Std.int(bytes / 1048576);
        #else
        return 0;
        #end
    }

    public static function getBatteryLevel():Int
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::battery()");
        #else
        return -1;
        #end
    }

    public static function isCharging():Bool
    {
        #if (cpp && SWITCH_BUILD)
        var type:Int = untyped __cpp__("SonicSwitchAPI::charger()");
        return type == 1 || type == 2;
        #else
        return false;
        #end
    }

    public static function getTemperature():Float
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::temperature()");
        #else
        return -1;
        #end
    }

    public static function isOnline():Bool
    {
        return getNetworkType() != "none";
    }

    public static function getNetworkType():String
    {
        #if (cpp && SWITCH_BUILD)
        var type:Int = untyped __cpp__("SonicSwitchAPI::networkType()");
        return switch (type)
        {
            case 1: "wifi";
            case 2: "ethernet";
            default: "none";
        }
        #else
        return "none";
        #end
    }

    public static function getWifiStrength():Int
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::wifiStrength()");
        #else
        return 0;
        #end
    }

    public static function getLanguage():String
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("::String::create(SonicSwitchAPI::language())");
        #else
        return "en-US";
        #end
    }

    public static function isDarkTheme():Bool
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("SonicSwitchAPI::darkTheme()");
        #else
        return false;
        #end
    }

    public static function getFirmwareVersion():String
    {
        #if (cpp && SWITCH_BUILD)
        var version:Int = untyped __cpp__("(int)hosversionGet()");
        return ((version >> 16) & 0xFF) + "." + ((version >> 8) & 0xFF) + "." + (version & 0xFF);
        #else
        return "";
        #end
    }

    public static function isAtmosphere():Bool
    {
        #if (cpp && SWITCH_BUILD)
        return untyped __cpp__("hosversionIsAtmosphere()");
        #else
        return false;
        #end
    }

    public static function setKeepAwake(value:Bool):Bool
    {
        #if (cpp && SWITCH_BUILD)
        if (value == keepAwake) return true;
        var success:Bool = untyped __cpp__("R_SUCCEEDED(appletSetMediaPlaybackState({0}))", value);
        if (success) keepAwake = value;
        return success;
        #else
        return false;
        #end
    }

    public static function setCpuBoost(value:Bool):Bool
    {
        #if (cpp && SWITCH_BUILD)
        if (value == cpuBoost) return true;
        var success:Bool = untyped __cpp__("SonicSwitchAPI::boost({0})", value);
        if (success) cpuBoost = value;
        return success;
        #else
        return false;
        #end
    }

    public static function setExitLocked(value:Bool):Bool
    {
        #if (cpp && SWITCH_BUILD)
        if (value == exitLocked) return true;
        var success:Bool = untyped __cpp__("R_SUCCEEDED({0} ? appletLockExit() : appletUnlockExit())", value);
        if (success) exitLocked = value;
        return success;
        #else
        return false;
        #end
    }

    public static function vibrate(seconds:Float = 0.1, low:Float = 0.5, high:Float = 0.5):Bool
    {
        #if (cpp && SWITCH_BUILD)
        if (!initialized || !vibrationEnabled || !focused || Math.isNaN(seconds) || seconds <= 0) return false;
        var lowBand = clamp(low);
        var highBand = clamp(high);
        var success:Bool = untyped __cpp__("SonicSwitchAPI::vibrate({0}, {1})", lowBand, highBand);
        vibrationTime = success ? Math.min(seconds, 5) : 0;
        return success;
        #else
        return false;
        #end
    }

    public static function stopVibration():Void
    {
        if (vibrationTime <= 0) return;
        vibrationTime = 0;
        #if (cpp && SWITCH_BUILD)
        untyped __cpp__("SonicSwitchAPI::vibrate(0, 0)");
        #end
    }

    public static function showKeyboard(header:String = "", initial:String = "", maxLength:Int = 64):Null<String>
    {
        #if (cpp && SWITCH_BUILD)
        stopVibration();
        var headerText = header == null ? "" : header;
        var initialText = initial == null ? "" : initial;
        var limit = Std.int(Math.max(1, Math.min(500, maxLength)));
        var accepted:Bool = untyped __cpp__("SonicSwitchAPI::keyboard({0}.utf8_str(), {1}.utf8_str(), {2})", headerText, initialText, limit);
        if (!accepted) return null;
        return untyped __cpp__("::String::create(SonicSwitchAPI::keyboardText.c_str())");
        #else
        return null;
        #end
    }

    public static function showError(message:String, ?details:String):Bool
    {
        #if (cpp && SWITCH_BUILD)
        stopVibration();
        var messageText = message == null ? "" : message;
        var detailsText = details == null ? "" : details;
        return untyped __cpp__("SonicSwitchAPI::errorDialog({0}.utf8_str(), {1}.utf8_str())", messageText, detailsText);
        #else
        return false;
        #end
    }

    public static function showControllerApplet(maxPlayers:Int = 1):Bool
    {
        #if (cpp && SWITCH_BUILD)
        stopVibration();
        var players = Std.int(Math.max(1, Math.min(8, maxPlayers)));
        return untyped __cpp__("SonicSwitchAPI::controllerApplet({0})", players);
        #else
        return false;
        #end
    }

    public static function getPath(path:String = ""):String
    {
        return path == null || path.length == 0 ? ROOT : Path.join([ROOT, path]);
    }

    public static function describe():String
    {
        if (!isSwitch()) return "Not running on Switch";
        return [
            "Firmware " + getFirmwareVersion() + (isAtmosphere() ? " (Atmosphere)" : ""),
            isDocked() ? "Docked" : "Handheld",
            hasFullMemory() ? "Full memory" : "Applet mode",
            "Memory " + getTotalMemoryMB() + " MB",
            "Battery " + getBatteryLevel() + "%",
            "Network " + getNetworkType(),
            "Language " + getLanguage()
        ].join(" | ");
    }

    static function update():Void
    {
        var nowDocked = isDocked();
        if (nowDocked != docked)
        {
            docked = nowDocked;
            if (onDockChanged != null) onDockChanged(docked);
        }

        var nowFocused = isFocused();
        if (nowFocused != focused)
        {
            focused = nowFocused;
            if (!focused) stopVibration();
            if (onFocusChanged != null) onFocusChanged(focused);
        }

        if (vibrationTime > 0)
        {
            if (vibrationTime > FlxG.elapsed) vibrationTime -= FlxG.elapsed;
            else stopVibration();
        }

        batteryClock += FlxG.elapsed;
        if (batteryClock < BATTERY_INTERVAL) return;
        batteryClock = 0;
        checkBattery();
    }

    static function checkBattery():Void
    {
        if (onLowBattery == null) return;
        var level = getBatteryLevel();
        if (level < 0) return;
        if (level > lowBatteryLevel || isCharging())
        {
            batteryWarned = false;
            return;
        }
        if (batteryWarned) return;
        batteryWarned = true;
        onLowBattery(level);
    }

    static function clamp(value:Float):Float
    {
        return Math.isNaN(value) ? 0 : Math.max(0, Math.min(1, value));
    }

    static function set_vibrationEnabled(value:Bool):Bool
    {
        if (!value) stopVibration();
        return vibrationEnabled = value;
    }
}
