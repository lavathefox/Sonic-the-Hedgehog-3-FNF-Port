package debug;

import debug.DebugLog.LogEntry;
import debug.DebugLog.LogLevel;

class LogOverlay extends TextPanel
{
	public var lineCount:Int = 12;
	public var maxLineLength:Int = 110;

	var offset:Int = 0;

	public function scroll(delta:Int):Void
	{
		final total:Int = DebugLog.countAtLeast(DebugLog.viewLevel);
		final limit:Int = total > lineCount ? total - lineCount : 0;

		offset = Std.int(Math.max(0, Math.min(limit, offset + delta)));

		refresh();
	}

	public function jumpToLatest():Void
	{
		offset = 0;
		refresh();
	}

	public function refresh():Void
	{
		final level:LogLevel = DebugLog.viewLevel;
		final entries:Array<LogEntry> = DebugLog.recent(lineCount, level, offset);

		final lines:Array<String> = [
			'Log >= ' + level.label() + ' • ' + DebugLog.levelSummary() + (offset > 0 ? ' • scrolled -' + offset : '')
		];
		final colors:Array<Int> = [OverlayTheme.palette.accent];

		for (entry in entries)
		{
			lines.push(shorten(DebugLog.format(entry)));
			colors.push(entry.level.color());
		}

		if (entries.length == 0)
		{
			lines.push('No entries at this level');
			colors.push(-1);
		}

		setLines(lines, colors);
	}

	function shorten(text:String):String
	{
		return text.length > maxLineLength ? text.substr(0, maxLineLength) + '...' : text;
	}
}
