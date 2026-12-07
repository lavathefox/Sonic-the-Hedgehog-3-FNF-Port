package debug;

import backend.Sonic3Storage;
import debug.tools.BuildInfo;
import debug.tools.FramerateCap;
import debug.tools.ObjectCensus;
import debug.tools.OverlayLayout;
import debug.tools.SessionStats;
import haxe.io.Path;
import lime.system.Clipboard;
import util.SystemUtil;

class DebugReport
{
	public static var logLines:Int = 40;

	public static function build():String
	{
		final out:StringBuf = new StringBuf();

		out.add('=== Sonic 3 FNF Port debug report ===\n');
		out.add('Date: ' + Date.now().toString() + '\n');
		out.add('Version: ' + BuildInfo.gameVersion() + '\n');
		out.add(BuildInfo.describe() + '\n');
		out.add('Uptime: ' + Math.round(SystemUtil.getUptime()) + ' s\n\n');

		out.add('-- Device --\n');
		DeviceMonitor.update(true);
		out.add(DeviceMonitor.deviceLine() + '\n');

		final battery:Null<String> = DeviceMonitor.batteryLine();
		final thermal:Null<String> = DeviceMonitor.thermalLine();
		final ram:Null<String> = DeviceMonitor.ramLine();

		if (battery != null)
			out.add('Battery: ' + battery + '\n');

		if (thermal != null)
			out.add('Thermal: ' + thermal + '\n');

		if (ram != null)
			out.add('RAM: ' + ram + '\n');

		out.add('\n-- System --\n');
		out.add(SystemUtil.getSummary() + '\n');

		out.add('\n-- Memory --\n');
		MemoryMonitor.update();
		out.add('Haxe heap: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakHeapBytes) + ')\n');

		if (MemoryMonitor.reservedBytes > 0)
			out.add('GC reserved: ' + MemoryMonitor.formatBytes(MemoryMonitor.reservedBytes) + '\n');

		if (MemoryMonitor.processBytes > 0)
			out.add('Process: ' + MemoryMonitor.formatBytes(MemoryMonitor.processBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakProcessBytes) + ')\n');

		if (DeviceMonitor.nativeHeapBytes > 0)
			out.add('Native heap: ' + MemoryMonitor.formatBytes(DeviceMonitor.nativeHeapBytes) + '\n');

		if (MemoryMonitor.textureCount > 0)
			out.add('Textures: ' + MemoryMonitor.textureCount + ' (~' + MemoryMonitor.formatBytes(MemoryMonitor.textureBytes) + ')\n');

		out.add('Leak suspected: ' + (MemoryMonitor.leakSuspected ? 'YES' : 'no') + '\n');

		out.add('\n-- Objects --\n');
		ObjectCensus.scan();
		out.add(ObjectCensus.summary(8) + '\n');

		out.add('\n-- Performance --\n');
		final counter:Null<FPSCounter> = FPSCounter.instance;

		if (counter != null)
			out.add(counter.statsSummary() + '\n');

		out.add('Quality: ' + PerformanceGovernor.level.label() + ' (' + PerformanceGovernor.lastReason + ')'
			+ (PerformanceGovernor.running ? '' : ' [governor off]') + '\n');
		out.add('Framerate: ' + FramerateCap.label() + '\n');

		if (Profiler.enabled)
		{
			for (section in Profiler.top(8))
				out.add('  ' + section.name + ': ' + MemoryMonitor.round(section.avgMs, 2) + ' ms (peak ' + MemoryMonitor.round(section.peakMs, 2) + ')\n');
		}

		out.add('\n-- Session --\n');

		for (line in SessionStats.lines())
			out.add(line + '\n');

		out.add('Overlay: ' + OverlayLayout.describe() + '\n');

		if (FrameRecorder.count > 0)
			out.add('Last recording: ' + FrameRecorder.summary() + '\n');

		out.add('\n-- Log (last ' + logLines + ') --\n');
		out.add('Errors: ' + DebugLog.errorCount + ' • Warnings: ' + DebugLog.warningCount + '\n');
		out.add('Levels: ' + DebugLog.levelSummary() + '\n');
		out.add(DebugLog.tail(logLines) + '\n');

		return out.toString();
	}

	public static function copyToClipboard():Bool
	{
		try
		{
			Clipboard.text = build();
			return true;
		}
		catch (e:Dynamic)
		{
			DebugLog.warn('Clipboard unavailable: ' + e, 'Report');
			return false;
		}
	}

	public static function save():Null<String>
	{
		return writeFile('report', build());
	}

	public static function writeFile(prefix:String, content:String, extension:String = 'txt'):Null<String>
	{
		#if sys
		final stamp:String = Date.now().toString().split(' ').join('_').split(':').join('-');
		final name:String = prefix + '_' + stamp + '.' + extension;

		for (folder in candidateFolders())
		{
			final path:String = Path.join([folder, name]);

			if (SystemUtil.writeText(path, content))
				return path;
		}

		DebugLog.warn('Could not write ' + name + ': ' + SystemUtil.lastError, 'Report');
		#end

		return null;
	}

	static function candidateFolders():Array<String>
	{
		final folders:Array<String> = [];

		#if sys
		folders.push(Path.join([Sonic3Storage.getRoot(), 'debug']));

		final appStorage:String = SystemUtil.getStorageDirectory();

		if (appStorage != null && appStorage.length > 0)
			folders.push(Path.join([appStorage, 'debug']));
		#end

		return folders;
	}
}
