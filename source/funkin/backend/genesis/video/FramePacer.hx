package backend.genesis.video;

/**
 * Acumulador de tempo para rodar logica em passos fixos de 60 Hz (NTSC) ou 50 Hz (PAL),
 * independente do framerate do jogo.
 */
class FramePacer
{
	public var pal:Bool;
	public var maxCatchUp:Int = 4;
	public var accumulator:Float = 0;

	public function new(pal:Bool = false)
	{
		this.pal = pal;
	}

	public inline function frameTime():Float
		return VDPTiming.frameSeconds(pal);

	/** Quantos quadros emulados devem rodar para esse `elapsed` (segundos). */
	public function step(elapsed:Float):Int
	{
		accumulator += elapsed;
		var ft:Float = frameTime();
		var steps:Int = 0;
		while (accumulator >= ft && steps < maxCatchUp)
		{
			accumulator -= ft;
			steps++;
		}
		if (accumulator >= ft) accumulator = 0; // descarta atraso acumulado
		return steps;
	}

	/** Progresso (0-1) ate o proximo quadro, util para interpolar. */
	public inline function alpha():Float
		return accumulator / frameTime();

	public inline function reset():Void
		accumulator = 0;
}
