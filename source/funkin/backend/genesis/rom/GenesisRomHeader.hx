package backend.genesis.rom;

import haxe.io.Bytes;

/** Leitura do cabecalho de uma ROM de Mega Drive (offset 0x100) e checagem do checksum. */
class GenesisRomHeader
{
	public var valid:Bool = false;
	public var console:String = "";
	public var copyright:String = "";
	public var domesticName:String = "";
	public var overseasName:String = "";
	public var serial:String = "";
	public var checksum:Int = 0;
	public var computedChecksum:Int = 0;
	public var devices:String = "";
	public var romStart:Int = 0;
	public var romEnd:Int = 0;
	public var ramStart:Int = 0;
	public var ramEnd:Int = 0;
	public var sramInfo:String = "";
	public var region:String = "";

	public function new() {}

	public var checksumOk(get, never):Bool;

	inline function get_checksumOk():Bool
		return valid && checksum == computedChecksum;

	/** ROMs .smd tem 512 bytes de cabecalho extra e blocos intercalados (deinterleave nao implementado). */
	public static function isSmd(rom:Bytes):Bool
		return rom.length > 512 && (rom.length - 512) % 16384 == 0 && rom.get(8) == 0xAA && rom.get(9) == 0xBB;

	public static function parse(rom:Bytes):GenesisRomHeader
	{
		var h:GenesisRomHeader = new GenesisRomHeader();
		if (rom == null || rom.length < 0x200) return h;

		h.console = ascii(rom, 0x100, 16);
		h.copyright = ascii(rom, 0x110, 16);
		h.domesticName = ascii(rom, 0x120, 48);
		h.overseasName = ascii(rom, 0x150, 48);
		h.serial = ascii(rom, 0x180, 14);
		h.checksum = (rom.get(0x18E) << 8) | rom.get(0x18F);
		h.devices = ascii(rom, 0x190, 16);
		h.romStart = u32(rom, 0x1A0);
		h.romEnd = u32(rom, 0x1A4);
		h.ramStart = u32(rom, 0x1A8);
		h.ramEnd = u32(rom, 0x1AC);
		h.sramInfo = ascii(rom, 0x1B0, 12);
		h.region = ascii(rom, 0x1F0, 3);

		h.valid = h.console.indexOf("SEGA") == 0;
		h.computedChecksum = calculateChecksum(rom, h.romEnd);
		return h;
	}

	/** Soma de palavras de 16 bits de 0x200 ate o fim da ROM, modulo 0x10000. */
	public static function calculateChecksum(rom:Bytes, romEnd:Int):Int
	{
		var end:Int = romEnd + 1;
		if (end <= 0x200 || end > rom.length) end = rom.length;

		var sum:Int = 0;
		var pos:Int = 0x200;
		while (pos + 1 < end)
		{
			sum = (sum + ((rom.get(pos) << 8) | rom.get(pos + 1))) & 0xFFFF;
			pos += 2;
		}
		return sum;
	}

	static function u32(b:Bytes, pos:Int):Int
		return (b.get(pos) << 24) | (b.get(pos + 1) << 16) | (b.get(pos + 2) << 8) | b.get(pos + 3);

	static function ascii(b:Bytes, pos:Int, len:Int):String
	{
		var sb:StringBuf = new StringBuf();
		for (i in 0...len)
		{
			var c:Int = b.get(pos + i);
			sb.addChar(c >= 32 && c < 127 ? c : 32);
		}
		return StringTools.trim(sb.toString());
	}

	public function toString():String
		return 'GenesisRomHeader(${overseasName} | ${console} | region ${region} | checksum ${StringTools.hex(checksum, 4)}/${StringTools.hex(computedChecksum, 4)} ${checksumOk ? "OK" : "BAD"})';
}
