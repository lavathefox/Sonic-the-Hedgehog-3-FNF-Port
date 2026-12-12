package diagnostics;

import debug.DebugReport;
import debug.tools.BuildInfo;
import stability.SafeMode;
import util.SystemUtil;

class SonicReport
{
	public static inline var DIVIDER:String = '------------------------------------------------------------';

	public static function header(kind:String, headline:String):String
	{
		var out:StringBuf = new StringBuf();

		out.add('=== SONIC 3 FNF PORT - ' + kind.toUpperCase() + ' REPORT ===\n');
		out.add('Date: ' + Date.now().toString() + '\n');
		out.add('Version: ' + safe(BuildInfo.gameVersion) + '\n');
		out.add('Build: ' + safe(BuildInfo.describe) + '\n');
		out.add('Uptime: ' + Math.round(SystemUtil.getUptime()) + ' s\n');
		out.add('Safe mode: ' + (SafeMode.active ? 'ACTIVE' : 'off') + '\n');

		if (headline != null && headline != '')
			out.add('Summary: ' + headline + '\n');

		out.add(DIVIDER + '\n');
		return out.toString();
	}

	public static function section(title:String, body:String):String
	{
		return '\n-- ' + title + ' --\n' + (body == null || body == '' ? '(empty)' : body) + '\n';
	}

	public static function safe(provider:Void->String):String
	{
		try
		{
			return provider();
		}
		catch (e:Dynamic)
		{
			return '(unavailable: ' + Std.string(e) + ')';
		}
	}

	public static function full():String
	{
		return safe(DebugReport.build);
	}

	public static function save(kind:String, content:String):Null<String>
	{
		return DebugReport.writeFile('sonic_' + kind, content);
	}
}
