package backend.genesis.memory;

class GenesisMemoryMap
{
	public static inline var ROM_START:Int = 0x000000;
	public static inline var ROM_END:Int = 0x3FFFFF;
	public static inline var Z80_START:Int = 0xA00000;
	public static inline var Z80_END:Int = 0xA0FFFF;
	public static inline var IO_START:Int = 0xA10000;
	public static inline var IO_END:Int = 0xA1001F;
	public static inline var Z80_BUS_REQUEST:Int = 0xA11100;
	public static inline var Z80_RESET:Int = 0xA11200;
	public static inline var TMSS_REGISTER:Int = 0xA14000;
	public static inline var VDP_DATA:Int = 0xC00000;
	public static inline var VDP_CONTROL:Int = 0xC00004;
	public static inline var VDP_HV_COUNTER:Int = 0xC00008;
	public static inline var VDP_PSG:Int = 0xC00011;
	public static inline var RAM_START:Int = 0xE00000;
	public static inline var RAM_END:Int = 0xFFFFFF;

	public static function describe(address:Int):String
	{
		var a:Int = address & 0xFFFFFF;
		if (a <= ROM_END) return "ROM / cartucho";
		if (a >= Z80_START && a <= Z80_END) return "Espaco do Z80";
		if (a >= IO_START && a <= IO_END) return "Registradores de I/O";
		if (a == Z80_BUS_REQUEST) return "Z80 bus request";
		if (a == Z80_RESET) return "Z80 reset";
		if (a == TMSS_REGISTER) return "TMSS";
		if (a >= 0xC00000 && a <= 0xDFFFFF) return "VDP (" + describeVdpPort(a) + ")";
		if (a >= RAM_START) return "Work RAM (64 KB espelhada)";
		return "Nao mapeado";
	}

	public static function describeVdpPort(address:Int):String
	{
		var p:Int = address & 0x1F;
		if (p < 4) return "dados";
		if (p < 8) return "controle";
		if (p < 0x10) return "contador H/V";
		if (p < 0x18) return "PSG";
		return "reservado";
	}

	public static inline function isWorkRam(address:Int):Bool
		return (address & 0xFFFFFF) >= RAM_START;

	public static inline function workRamOffset(address:Int):Int
		return address & 0xFFFF;
}
