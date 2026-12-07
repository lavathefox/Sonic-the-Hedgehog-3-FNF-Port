package debug;

class HelpPanel extends TextPanel
{
	public function refresh():Void
	{
		final accent:Int = OverlayTheme.palette.accent;

		final lines:Array<String> = ['Debug overlay'];
		final colors:Array<Int> = [accent];

		#if mobile
		lines.push('Double tap   Next mode');
		lines.push('Hold 1s      Export report');
		colors.push(-1);
		colors.push(-1);
		#else
		for (row in OverlayHotkeys.describe())
		{
			lines.push(row);
			colors.push(-1);
		}
		#end

		lines.push('');
		colors.push(-1);

		lines.push('Modes');
		colors.push(accent);

		for (row in FPSCounter.modeLines())
		{
			lines.push(row);
			colors.push(-1);
		}

		setLines(lines, colors);
	}
}
