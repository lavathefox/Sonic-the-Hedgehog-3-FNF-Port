package backend.genesis.input;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;

/**
 * Controle de 3 ou 6 botoes. Mapeia teclado para os bits do pad e reproduz
 * a leitura da porta (ativo em nivel baixo, selecionada pelo pino TH).
 */
class GenesisPad
{
	public static inline var UP:Int = 0x001;
	public static inline var DOWN:Int = 0x002;
	public static inline var LEFT:Int = 0x004;
	public static inline var RIGHT:Int = 0x008;
	public static inline var B:Int = 0x010;
	public static inline var C:Int = 0x020;
	public static inline var A:Int = 0x040;
	public static inline var START:Int = 0x080;
	public static inline var X:Int = 0x100;
	public static inline var Y:Int = 0x200;
	public static inline var Z:Int = 0x400;
	public static inline var MODE:Int = 0x800;

	public var sixButton:Bool = false;
	public var keys:Map<Int, Array<FlxKey>> = new Map();

	public function new(sixButton:Bool = false)
	{
		this.sixButton = sixButton;
		setDefaults();
	}

	public function setDefaults():Void
	{
		keys.set(UP, [FlxKey.UP, FlxKey.W]);
		keys.set(DOWN, [FlxKey.DOWN, FlxKey.S]);
		keys.set(LEFT, [FlxKey.LEFT, FlxKey.A]);
		keys.set(RIGHT, [FlxKey.RIGHT, FlxKey.D]);
		keys.set(A, [FlxKey.Z]);
		keys.set(B, [FlxKey.X]);
		keys.set(C, [FlxKey.C]);
		keys.set(START, [FlxKey.ENTER]);
		keys.set(X, [FlxKey.V]);
		keys.set(Y, [FlxKey.B]);
		keys.set(Z, [FlxKey.N]);
		keys.set(MODE, [FlxKey.SHIFT]);
	}

	/** Mascara dos botoes pressionados agora (bit = 1 pressionado). */
	public function pressedMask():Int
	{
		if (FlxG.keys == null) return 0;

		var mask:Int = 0;
		for (bit in keys.keys())
			if (FlxG.keys.anyPressed(keys.get(bit))) mask |= bit;

		return sixButton ? mask : (mask & 0xFF);
	}

	/**
	 * Valor lido da porta do controle (bits em nivel baixo = pressionado).
	 * TH alto: C B Direita Esquerda Baixo Cima. TH baixo: Start A 0 0 Baixo Cima.
	 */
	public static function readPort(th:Bool, mask:Int):Int
	{
		var v:Int = (~mask) & 0x03;
		if (th)
		{
			v |= (~mask) & 0x0C;
			if ((mask & B) == 0) v |= 0x10;
			if ((mask & C) == 0) v |= 0x20;
			v |= 0x40;
		}
		else
		{
			if ((mask & A) == 0) v |= 0x10;
			if ((mask & START) == 0) v |= 0x20;
		}
		return v & 0x7F;
	}
}
