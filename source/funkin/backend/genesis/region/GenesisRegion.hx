package backend.genesis.region;

/** Regioes do console e leitura do campo de regiao do cabecalho da ROM. */
class GenesisRegion
{
	public static inline var JAPAN:Int = 0; // NTSC-J
	public static inline var USA:Int = 1; // NTSC-U
	public static inline var EUROPE:Int = 2; // PAL

	public static inline function isPal(region:Int):Bool
		return region == EUROPE;

	public static function name(region:Int):String
	{
		return switch (region)
		{
			case 0: "Mega Drive (Japan, NTSC)";
			case 1: "Genesis (USA, NTSC)";
			default: "Mega Drive (Europe, PAL)";
		}
	}

	/**
	 * Regioes aceitas pela ROM. Aceita o formato antigo em letras (J/U/E)
	 * e o novo em bitmask hexadecimal (1 = Japao, 4 = USA, 8 = Europa).
	 */
	public static function supported(field:String):Array<Int>
	{
		var out:Array<Int> = [];
		var text:String = StringTools.trim(field == null ? "" : field.toUpperCase());
		if (text.length == 0) return [JAPAN, USA, EUROPE];

		var head:String = text.substr(0, 3);
		var letters:Bool = true;
		for (i in 0...head.length)
			if ("JUE ".indexOf(head.charAt(i)) < 0) letters = false;

		if (letters)
		{
			if (head.indexOf("J") >= 0) out.push(JAPAN);
			if (head.indexOf("U") >= 0) out.push(USA);
			if (head.indexOf("E") >= 0) out.push(EUROPE);
		}
		else
		{
			var mask:Null<Int> = Std.parseInt("0x" + head.charAt(0));
			if (mask != null)
			{
				if ((mask & 1) != 0) out.push(JAPAN);
				if ((mask & 4) != 0) out.push(USA);
				if ((mask & 8) != 0) out.push(EUROPE);
			}
		}

		if (out.length == 0) out = [JAPAN, USA, EUROPE];
		return out;
	}

	/** Escolhe a regiao preferida se a ROM aceitar; senao a primeira que ela aceita. */
	public static function pick(field:String, preferred:Int):Int
	{
		var list:Array<Int> = supported(field);
		return list.indexOf(preferred) >= 0 ? preferred : list[0];
	}

	/** Valor do registrador de versao (0xA10001): bit7 = exterior, bit6 = PAL. */
	public static function versionRegister(region:Int):Int
	{
		var v:Int = 0x20; // sem unidade de expansao
		if (region != JAPAN) v |= 0x80;
		if (isPal(region)) v |= 0x40;
		return v;
	}
}
