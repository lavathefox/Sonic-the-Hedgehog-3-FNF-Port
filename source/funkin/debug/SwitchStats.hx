package debug;

#if SWITCH_BUILD
@:keep
@:cppFileCode('
extern "C" {
	unsigned int svcGetInfo(unsigned long long* out, unsigned int id0, unsigned int handle, unsigned long long id1);
}

static double sonic3_process_info(unsigned int id)
{
	unsigned long long value = 0;

	if (svcGetInfo(&value, id, 0xFFFF8001u, 0ULL) != 0)
		return -1.0;

	return (double)value;
}
')
#end
class SwitchStats
{
	static inline var INFO_TOTAL_MEMORY:Int = 6;

	static inline var INFO_USED_MEMORY:Int = 7;

	public static function usedBytes():Float
	{
		#if SWITCH_BUILD
		final value:Float = untyped __cpp__('sonic3_process_info({0})', INFO_USED_MEMORY);
		return value < 0 ? 0 : value;
		#else
		return 0;
		#end
	}

	public static function totalBytes():Float
	{
		#if SWITCH_BUILD
		final value:Float = untyped __cpp__('sonic3_process_info({0})', INFO_TOTAL_MEMORY);
		return value < 0 ? 0 : value;
		#else
		return 0;
		#end
	}

	public static function freeBytes():Float
	{
		final total:Float = totalBytes();
		final used:Float = usedBytes();
		return total > 0 && used > 0 ? Math.max(0, total - used) : -1;
	}

	public static function isSupported():Bool
	{
		#if SWITCH_BUILD
		return usedBytes() > 0;
		#else
		return false;
		#end
	}
}
