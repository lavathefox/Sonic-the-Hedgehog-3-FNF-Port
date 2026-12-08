package psvita;

class PSVitaConfig
{
    public static inline var SCREEN_WIDTH:Int = 960;
    public static inline var SCREEN_HEIGHT:Int = 544;
    public static inline var TARGET_FPS:Int = 60;
    public static inline var PLATFORM_NAME:String = "PlayStation Vita";
    public static inline var IS_VITA:Bool = #if vita true #else false #end;
    public static inline var HAS_NATIVE_RUNTIME:Bool = false;
}
