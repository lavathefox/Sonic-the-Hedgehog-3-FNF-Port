package debug;

import debug.DebugLog.LogEntry;
import debug.DebugLog.LogLevel;
import debug.OverlayHotkeys.OverlayAction;
import debug.OverlayTheme.OverlayFont;
import debug.OverlayTheme.OverlayPalette;
import debug.Profiler.ProfilerSection;
import debug.tools.BuildInfo;
import debug.tools.FramerateCap;
import debug.tools.InputMonitor;
import debug.tools.ObjectCensus;
import debug.tools.OverlayLayout;
import debug.tools.OverlayOrder;
import debug.tools.SessionStats;
import flixel.FlxG;
import haxe.Timer;
import haxe.io.Path;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
#if SWITCH_BUILD
import backend.nx.SwitchRuntime;
import flixel.input.gamepad.FlxGamepadInputID;
#end
#if html5
import flixel.input.keyboard.FlxKey;
#end

enum abstract DebugMode(Int) from Int to Int
{
	var MINIMAL = 0;
	var NORMAL = 1;
	var DETAILED = 2;
	var FULL = 3;

	var GRAPH = 4;
	var MEMORY = 5;
	var CONSOLE = 6;

	var LOG = 7;
	var PROFILER = 8;
	var OBJECTS = 9;
	var INPUT = 10;
	var SESSION = 11;
	var DEVICE = 12;

	@:op(A < B) static inline function lt(a:DebugMode, b:DebugMode):Bool
		return (a : Int) < (b : Int);

	@:op(A <= B) static inline function lte(a:DebugMode, b:DebugMode):Bool
		return (a : Int) <= (b : Int);

	@:op(A > B) static inline function gt(a:DebugMode, b:DebugMode):Bool
		return (a : Int) > (b : Int);

	@:op(A >= B) static inline function gte(a:DebugMode, b:DebugMode):Bool
		return (a : Int) >= (b : Int);

	public function label():String
	{
		return switch (this)
		{
			case 0: 'MINIMAL';
			case 1: 'NORMAL';
			case 2: 'DETAILED';
			case 3: 'FULL';
			case 4: 'GRAPH';
			case 5: 'MEMORY';
			case 6: 'CONSOLE';
			case 7: 'LOG';
			case 8: 'PROFILER';
			case 9: 'OBJECTS';
			case 10: 'INPUT';
			case 11: 'SESSION';
			case 12: 'DEVICE';
			default: 'FULL';
		}
	}
}

class FPSCounter extends Sprite
{
	public static var instance(default, null):Null<FPSCounter>;

	public static var hotkeysEnabled:Bool = true;

	public static var safeInsetX:Float = #if mobile 24 #elseif SWITCH_BUILD 16 #else 0 #end;

	public static var topInset(default, set):Float = 0;

	static inline var PADDING:Int = 4;
	static inline var EDGE:Int = 3;
	static inline var BAR_HEIGHT:Int = 4;
	static inline var MAX_LINE_LENGTH:Int = 90;
	static inline var COMPACT_LINES:Int = 3;
	static inline var PANEL_GAP:Int = 4;
	static inline var MODE_COUNT:Int = 13;
	static inline var SAVE_KEY:String = 'debugOverlayMode';

	static inline var KEY_PAGE_UP:Int = 33;
	static inline var KEY_PAGE_DOWN:Int = 34;
	static inline var KEY_END:Int = 35;

	static final ORDER:Array<Int> = #if SWITCH_BUILD [0, 1, 4, 5, 2, 3, 6, 7, 8, 9, 12, 11, 10] #else [0, 1, 4, 5, 2, 3, 7, 8, 9, 12, 11, 10] #end;

	public var currentFPS(default, null):Int = 0;

	public var taskTime(default, null):Float = 0;

	public var memoryMegas(get, never):Float;

	public var mode(default, set):DebugMode = DebugMode.NORMAL;

	public var frozen(default, null):Bool = false;

	public var updateInterval:Float = #if (mobile || SWITCH_BUILD) 0.5 #else 0.25 #end;

	public final stats:FrameStats = new FrameStats(240);

	final label:TextField;
	final graph:FrameGraph;
	final baseColor:Int;
	final customColor:Bool;

	var logOverlay:LogOverlay;
	var helpPanel:HelpPanel;

	var baseX:Float;
	var baseY:Float;
	var lastStamp:Float = 0;
	var sinceRefresh:Float = 0;
	var wasHidden:Bool = true;
	var profilerSuspended:Bool = false;
	var graphWanted:Bool = false;

	var overlayWidth:Float = 0;
	var overlayHeight:Float = 0;

	var notice:String = '';
	var noticeUntil:Float = 0;

	var lastTap:Float = -10;
	var pressStart:Float = -1;

	var memoryRatio:Float = 0;

	#if SWITCH_BUILD
	var comboHeld:Bool = false;
	var comboStart:Float = 0;
	var comboUsed:Bool = false;
	#end

	public function new(x:Float = 10, y:Float = 10, color:Int = 0xFFFFFF)
	{
		super();

		baseX = x;
		baseY = y;
		baseColor = color;
		customColor = color != 0xFFFFFF;

		mouseEnabled = false;
		mouseChildren = false;

		OverlayTheme.load();
		OverlayLayout.load();
		OverlayHotkeys.load();
		SessionStats.attach();

		label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.multiline = true;
		label.wordWrap = false;
		label.autoSize = TextFieldAutoSize.LEFT;
		label.y = PADDING;
		applyStyle();
		label.text = 'FPS: 0';
		addChild(label);

		graph = new FrameGraph(#if (mobile || SWITCH_BUILD) 220 #else 180 #end, 36);
		graph.visible = false;
		addChild(graph);

		logOverlay = new LogOverlay();
		helpPanel = new HelpPanel();
		addChild(logOverlay);
		addChild(helpPanel);

		instance = this;
		lastStamp = Timer.stamp();

		DebugLog.hookTrace();

		loadMode();
		applyMode();
		positionOverlay();

		addEventListener(Event.ADDED_TO_STAGE, onAddedToStage);
		addEventListener(Event.REMOVED_FROM_STAGE, onRemovedFromStage);
		addEventListener(Event.ENTER_FRAME, onEnterFrame);
	}

	public static function modeLines():Array<String>
	{
		final rows:Array<String> = [];

		for (i in 0...ORDER.length)
		{
			final item:DebugMode = ORDER[i];

			rows.push((i < 10 ? Std.string((i + 1) % 10) : '-') + '  ' + item.label());
		}

		return rows;
	}

	public function raise():Bool
	{
		return OverlayOrder.raise(this);
	}

	public function cycleMode(step:Int = 1):Void
	{
		final total:Int = ORDER.length;
		final index:Int = ORDER.indexOf(mode);

		mode = ORDER[(((index + step) % total) + total) % total];
		showNotice('Debug: ' + mode.label());
	}

	public function previousMode():Void
	{
		cycleMode(-1);
	}

	public function jumpToMode(index:Int):Void
	{
		if (index < 0 || index >= ORDER.length)
			return;

		mode = ORDER[index];
		showNotice('Debug: ' + mode.label());
	}

	public function cycleFont(step:Int = 1):Void
	{
		final chosen:OverlayFont = OverlayTheme.cycleFont(step);
		applyStyle();
		showNotice('Font: ' + chosen.label + ' (' + OverlayTheme.fontPosition() + ')');
	}

	public function previousFont():Void
	{
		cycleFont(-1);
	}

	public function cyclePalette():Void
	{
		final chosen:OverlayPalette = OverlayTheme.cyclePalette();
		applyStyle();
		showNotice('Theme: ' + chosen.label + ' (' + OverlayTheme.palettePosition() + ')');
	}

	public function cycleMemoryProfile():Void
	{
		backend.Optimizer.cycleMemoryProfile();
		showNotice('Memory profile: ' + backend.Optimizer.memoryProfileName());
	}

	public function cycleFramerate():Void
	{
		showNotice('Framerate: ' + FramerateCap.cycle());
	}

	public function restoreFramerate():Void
	{
		showNotice('Framerate: ' + FramerateCap.restore());
	}

	public function collectGarbage():Void
	{
		MemoryMonitor.collect(true);
		showNotice('GC done: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes));
	}

	public function resetStats():Void
	{
		stats.reset();
		MemoryMonitor.resetPeaks();
		SessionStats.reset();
		sinceRefresh = 0;
		showNotice('Stats reset');
		refresh(true);
	}

	public function toggleHelp():Void
	{
		if (helpPanel.toggle())
			helpPanel.refresh();

		placePanels();
	}

	public function toggleLog():Void
	{
		if (logOverlay.toggle())
			logOverlay.jumpToLatest();

		placePanels();
	}

	public function cycleLogLevel():Void
	{
		final level:LogLevel = DebugLog.cycleViewLevel();

		if (logOverlay.visible)
			logOverlay.jumpToLatest();

		showNotice('Log level: ' + level.label() + ' and up');
	}

	public function clearLog():Void
	{
		DebugLog.clear();

		if (logOverlay.visible)
			logOverlay.refresh();

		showNotice('Log cleared');
	}

	public function dumpLog():Void
	{
		final path:Null<String> = DebugLog.dump();

		showNotice(path != null ? 'Log saved: ' + Path.withoutDirectory(path) : 'Could not save log');
	}

	public function takeScreenshot():Void
	{
		final path:Null<String> = ScreenshotTool.capture();

		showNotice(path != null ? 'Screenshot: ' + Path.withoutDirectory(path) : 'Screenshot failed');
	}

	public function toggleRecording():Void
	{
		if (FrameRecorder.recording)
		{
			showNotice('Recording ' + FrameRecorder.stop(), 4);
		}
		else
		{
			FrameRecorder.start();
			showNotice('Recording frames');
		}
	}

	public function toggleFreeze():Void
	{
		frozen = !frozen;
		showNotice(frozen ? 'Overlay frozen' : 'Overlay live');
	}

	public function cycleAnchor():Void
	{
		final name:String = OverlayLayout.cycleAnchor();
		positionOverlay();
		placePanels();
		showNotice('Position: ' + name);
	}

	public function cycleScale():Void
	{
		final value:Float = OverlayLayout.cycleScale();
		positionOverlay();
		showNotice('Overlay size: x' + value);
	}

	public function cycleOpacity():Void
	{
		final name:String = OverlayLayout.cycleOpacity();
		applyStyle();
		showNotice('Opacity: ' + name);
	}

	public function toggleCompact():Void
	{
		final enabled:Bool = OverlayLayout.toggleCompact();
		updateGraphVisibility();
		showNotice(enabled ? 'Compact on' : 'Compact off');
	}

	public function resetLayout():Void
	{
		OverlayLayout.reset();
		updateGraphVisibility();
		applyStyle();
		positionOverlay();
		placePanels();
		showNotice('Layout reset');
	}

	public function clearInput():Void
	{
		InputMonitor.clear();
		showNotice('Input history cleared');
	}

	public function rebind(action:Int, key:Int, ctrl:Bool = false, shift:Bool = false, alt:Bool = false):Void
	{
		OverlayHotkeys.bind(action, key, ctrl, shift, alt);
		helpPanel.refresh();
		placePanels();
	}

	public function resetHotkeys():Void
	{
		OverlayHotkeys.resetDefaults();
		helpPanel.refresh();
		placePanels();
		showNotice('Hotkeys reset');
	}

	public function runAction(action:Int):Void
	{
		if (action >= OverlayHotkeys.JUMP_BASE)
		{
			jumpToMode(action - OverlayHotkeys.JUMP_BASE);
			return;
		}

		final kind:OverlayAction = action;

		switch (kind)
		{
			case OverlayAction.CYCLE_MODE:
				cycleMode();

			case OverlayAction.PREVIOUS_MODE:
				previousMode();

			case OverlayAction.RESET_STATS:
				resetStats();

			case OverlayAction.EXPORT_REPORT:
				exportReport();

			case OverlayAction.COLLECT_GARBAGE:
				collectGarbage();

			case OverlayAction.DUMP_LOG:
				dumpLog();

			case OverlayAction.CYCLE_FONT:
				cycleFont();

			case OverlayAction.PREVIOUS_FONT:
				previousFont();

			case OverlayAction.CYCLE_PALETTE:
				cyclePalette();

			case OverlayAction.CYCLE_MEMORY_PROFILE:
				cycleMemoryProfile();

			case OverlayAction.CYCLE_FRAMERATE:
				cycleFramerate();

			case OverlayAction.RESTORE_FRAMERATE:
				restoreFramerate();

			case OverlayAction.TOGGLE_HELP:
				toggleHelp();

			case OverlayAction.SCREENSHOT:
				takeScreenshot();

			case OverlayAction.TOGGLE_LOG:
				toggleLog();

			case OverlayAction.CYCLE_LOG_LEVEL:
				cycleLogLevel();

			case OverlayAction.CLEAR_LOG:
				clearLog();

			case OverlayAction.TOGGLE_RECORDING:
				toggleRecording();

			case OverlayAction.TOGGLE_FREEZE:
				toggleFreeze();

			case OverlayAction.CYCLE_ANCHOR:
				cycleAnchor();

			case OverlayAction.CYCLE_SCALE:
				cycleScale();

			case OverlayAction.CYCLE_OPACITY:
				cycleOpacity();

			case OverlayAction.TOGGLE_COMPACT:
				toggleCompact();

			case OverlayAction.RESET_LAYOUT:
				resetLayout();

			case OverlayAction.CLEAR_INPUT:
				clearInput();

			default:
		}
	}

	public function showNotice(text:String, seconds:Float = 2.5):Void
	{
		notice = text;
		noticeUntil = Timer.stamp() + seconds;

		if (visible)
			refresh(true);
	}

	public function exportReport():Void
	{
		final copied:Bool = DebugReport.copyToClipboard();
		final path:Null<String> = DebugReport.save();

		if (copied && path != null)
			showNotice('Report copied and saved');
		else if (copied)
			showNotice('Report copied');
		else if (path != null)
			showNotice('Report saved');
		else
			showNotice('Could not export report');

		#if mobile
		mobile.backend.HapticsUtil.success();
		#end
	}

	public function statsSummary():String
	{
		stats.refresh();

		return 'FPS: ' + currentFPS + ' (avg ' + fixed(stats.avgFps, 1) + ', 1% low ' + Math.round(stats.low1Fps) + ', 0.1% low ' + Math.round(stats.low01Fps) + ')\n'
			+ 'Frame: ' + fixed(stats.avgMs, 2) + ' ms avg, jitter ' + fixed(stats.jitterMs, 2) + ', max ' + fixed(stats.maxMs, 1)
			+ ', hitches ' + stats.hitches + ' in window (' + stats.totalHitches + ' total)';
	}

	public function dispose():Void
	{
		removeEventListener(Event.ADDED_TO_STAGE, onAddedToStage);
		removeEventListener(Event.REMOVED_FROM_STAGE, onRemovedFromStage);
		removeEventListener(Event.ENTER_FRAME, onEnterFrame);
		removeStageListeners(stage);

		InputMonitor.detach();
		SessionStats.detach();

		Profiler.enabled = false;
		Profiler.detachFlixel();
		MemoryMonitor.scanTextures = false;

		if (instance == this)
			instance = null;
	}

	function onEnterFrame(_:Event):Void
	{
		if (!visible)
		{
			wasHidden = true;

			if (Profiler.enabled)
			{
				Profiler.enabled = false;
				profilerSuspended = true;
			}

			return;
		}

		raise();

		final now:Float = Timer.stamp();
		final dt:Float = now - lastStamp;
		lastStamp = now;

		if (wasHidden)
		{
			wasHidden = false;
			stats.reset();
			sinceRefresh = 0;

			if (profilerSuspended)
			{
				profilerSuspended = false;
				Profiler.enabled = wantsProfiler();
			}

			refresh(true);
			return;
		}

		checkLongPress(now);

		#if SWITCH_BUILD
		pollGamepad(now);
		#end

		if (dt <= 0 || dt > 1)
			return;

		stats.push(dt * 1000);
		FrameRecorder.push(dt * 1000);
		Profiler.endFrame();

		sinceRefresh += dt;

		if (sinceRefresh >= updateInterval)
		{
			sinceRefresh = 0;
			refresh();
		}
	}

	function refresh(force:Bool = false):Void
	{
		if (frozen && !force)
			return;

		final targetMs:Float = targetFrameMs();

		stats.hitchThresholdMs = targetMs * 2;
		stats.refresh();

		final lastSecond:Int = Std.int(Math.max(1, Math.round(1000 / targetMs)));
		final average:Float = stats.averageOfLast(lastSecond);

		taskTime = average;
		currentFPS = average > 0 ? Math.round(1000 / average) : 0;

		SessionStats.record(currentFPS);

		MemoryMonitor.update();

		final budget:Float = backend.Optimizer.memoryBudget();
		memoryRatio = budget > 0 ? MemoryMonitor.heapBytes / budget : 0;

		if (mode == DebugMode.FULL || mode == DebugMode.CONSOLE || mode == DebugMode.DEVICE)
			DeviceMonitor.update();

		if (mode == DebugMode.FULL || mode == DebugMode.OBJECTS)
			ObjectCensus.update();

		if (Timer.stamp() > noticeUntil)
			notice = '';

		label.text = buildText();
		label.textColor = pickColor(targetMs);

		if (graph.visible)
			graph.redraw(stats, targetMs);

		if (logOverlay.visible)
			logOverlay.refresh();

		layout();
	}

	function currentBase():Int
	{
		return customColor ? baseColor : OverlayTheme.palette.text;
	}

	function pickColor(targetMs:Float):Int
	{
		final ratio:Float = currentFPS / (1000 / targetMs);

		if (ratio < 0.6)
			return 0xFF4444;

		if (ratio < 0.9 || DeviceMonitor.thermal.isThrottling() || DeviceMonitor.lowMemory || memoryRatio > 0.9)
			return 0xFFD84D;

		return currentBase();
	}

	function applyStyle():Void
	{
		final format = OverlayTheme.format();
		format.color = currentBase();

		label.embedFonts = OverlayTheme.embedded;
		label.defaultTextFormat = format;
		label.setTextFormat(format);
		label.textColor = currentBase();
		label.x = PADDING + EDGE;

		if (logOverlay != null)
			logOverlay.applyStyle();

		if (helpPanel != null)
			helpPanel.applyStyle();

		if (visible && instance == this)
			refresh(true);
	}

	static inline function usedBytes():Float
	{
		return MemoryMonitor.processBytes > 0 ? MemoryMonitor.processBytes : MemoryMonitor.heapBytes;
	}

	function buildText():String
	{
		var lines:Array<String> = [];

		if (frozen)
			lines.push('» Frozen');

		if (notice.length > 0)
			lines.push('» ' + notice);

		if (FrameRecorder.recording)
			lines.push('» REC ' + FrameRecorder.count + ' frames');

		final used:Float = usedBytes();

		switch (mode)
		{
			case DebugMode.MINIMAL:
				lines.push(currentFPS + ' FPS');

			case DebugMode.NORMAL:
				lines.push('FPS: ' + currentFPS + ' • Memory: ' + MemoryMonitor.formatBytes(used) + ' • Frame: ' + fixed(taskTime, 1) + ' ms');

			case DebugMode.GRAPH:
				lines.push(currentFPS + ' FPS • ' + fixed(taskTime, 1) + ' ms • 1% low ' + Math.round(stats.low1Fps));

			case DebugMode.MEMORY:
				addMemoryLines(lines);

			case DebugMode.CONSOLE:
				addConsoleLines(lines);

			case DebugMode.LOG:
				addLogLines(lines);

			case DebugMode.PROFILER:
				addProfilerLines(lines);

			case DebugMode.OBJECTS:
				addObjectLines(lines);

			case DebugMode.INPUT:
				addInputLines(lines);

			case DebugMode.SESSION:
				addSessionLines(lines);

			case DebugMode.DEVICE:
				addDeviceLines(lines);

			default:
				addDetailedLines(lines);

				if (mode == DebugMode.FULL)
					addFullLines(lines);
		}

		if (OverlayLayout.compact && lines.length > COMPACT_LINES)
			lines = lines.slice(0, COMPACT_LINES);

		return lines.join('\n');
	}

	function addMemoryLines(lines:Array<String>):Void
	{
		final budget:Float = backend.Optimizer.memoryBudget();

		var head:String = 'Heap: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes);

		if (budget > 0)
			head += ' / ' + MemoryMonitor.formatBytes(budget, 0) + ' budget (' + Math.round(memoryRatio * 100) + '%)';

		lines.push(head);

		var peak:String = 'Peak: ' + MemoryMonitor.formatBytes(MemoryMonitor.peakHeapBytes);

		if (MemoryMonitor.reservedBytes > 0)
			peak += ' • reserved ' + MemoryMonitor.formatBytes(MemoryMonitor.reservedBytes, 0);

		if (MemoryMonitor.leakSuspected)
			peak += ' • (!) rising';

		lines.push(peak);

		if (MemoryMonitor.processBytes > 0)
			lines.push('Process: ' + MemoryMonitor.formatBytes(MemoryMonitor.processBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakProcessBytes) + ')');

		final cache:Dynamic = backend.Paths.getCacheStats();
		final gpu:Bool = backend.ClientPrefs.data.cacheOnGPU;

		lines.push('Cache: ' + cache.images + ' images • ' + cache.sounds + ' sounds • GPU cache ' + (gpu ? 'on' : 'off'));

		if (MemoryMonitor.textureCount > 0)
			lines.push('Textures: ' + MemoryMonitor.textureCount + ' (~' + MemoryMonitor.formatBytes(MemoryMonitor.textureBytes, 0) + ')');

		lines.push('Profile: ' + backend.Optimizer.memoryProfileName() + ' • GC ' + (backend.Optimizer.gcFrozen ? 'frozen' : 'auto'));
	}

	function addConsoleLines(lines:Array<String>):Void
	{
		#if SWITCH_BUILD
		lines.push('FPS: ' + currentFPS + ' / ' + FlxG.drawFramerate + ' • ' + fixed(taskTime, 1) + ' ms • ' + (SwitchRuntime.docked ? 'docked' : 'handheld'));
		lines.push('1% low ' + Math.round(stats.low1Fps) + ' • jitter ' + fixed(stats.jitterMs, 1) + ' • hitches ' + stats.hitches);

		var memory:String = 'Heap: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes) + ' / ' + Math.round(SwitchRuntime.getHeapMB()) + ' MB';

		if (MemoryMonitor.leakSuspected)
			memory += ' • (!) rising';

		lines.push(memory);

		if (SwitchStats.isSupported())
		{
			var process:String = 'Process: ' + MemoryMonitor.formatBytes(SwitchStats.usedBytes(), 0);

			if (SwitchStats.totalBytes() > 0)
				process += ' of ' + MemoryMonitor.formatBytes(SwitchStats.totalBytes(), 0);

			lines.push(process);
		}

		lines.push('GPU cache ' + (backend.ClientPrefs.data.cacheOnGPU ? 'on' : 'off') + ' • textures ' + MemoryMonitor.textureCount + ' (~'
			+ MemoryMonitor.formatBytes(MemoryMonitor.textureBytes, 0) + ')');
		lines.push('Optimizer: ' + backend.Optimizer.levelName(backend.Optimizer.level) + ' • memory ' + backend.Optimizer.memoryProfileName());
		lines.push('Safe mode: ' + (SwitchRuntime.isSafe() ? 'on' : 'off') + ' • emulator ' + (SwitchRuntime.likelyEmulator ? 'likely' : 'unlikely'));
		#else
		addDetailedLines(lines);
		#end
	}

	function addLogLines(lines:Array<String>):Void
	{
		lines.push('Log >= ' + DebugLog.viewLevel.label() + ' • ' + DebugLog.levelSummary());

		final entries:Array<LogEntry> = DebugLog.recent(6, DebugLog.viewLevel);

		for (entry in entries)
			lines.push(shorten(DebugLog.format(entry)));

		if (entries.length == 0)
			lines.push('No entries at this level');
	}

	function addProfilerLines(lines:Array<String>):Void
	{
		lines.push(currentFPS + ' FPS • ' + fixed(taskTime, 1) + ' ms');

		if (!Profiler.enabled)
		{
			lines.push('Profiler idle');
			return;
		}

		final update:Null<ProfilerSection> = Profiler.find('update');
		final draw:Null<ProfilerSection> = Profiler.find('draw');

		if (update != null && draw != null)
		{
			lines.push('Update ' + fixed(update.avgMs, 2) + ' ms (peak ' + fixed(update.peakMs, 2) + ') • Draw ' + fixed(draw.avgMs, 2) + ' ms (peak '
				+ fixed(draw.peakMs, 2) + ')');
		}

		var shown:Int = 0;

		for (section in Profiler.top(14))
		{
			if (section.name == 'update' || section.name == 'draw' || section.avgMs < 0.01)
				continue;

			if (shown >= 6)
				break;

			lines.push(section.name + ' ' + fixed(section.avgMs, 2) + ' ms • peak ' + fixed(section.peakMs, 2) + ' • x' + section.calls);
			shown++;
		}

		if (shown == 0)
			lines.push('No custom sections');
	}

	function addObjectLines(lines:Array<String>):Void
	{
		lines.push('Objects: ' + ObjectCensus.total + ' (' + ObjectCensus.alive + ' alive)' + (ObjectCensus.truncated ? ' • (!) truncated' : ''));

		var row:String = '';
		var index:Int = 0;

		for (entry in ObjectCensus.top(8))
		{
			row += (row.length > 0 ? ' • ' : '') + entry.name + ' ' + entry.count;
			index++;

			if (index % 2 == 0)
			{
				lines.push(row);
				row = '';
			}
		}

		if (row.length > 0)
			lines.push(row);

		lines.push('State: ' + stateName());
	}

	function addInputLines(lines:Array<String>):Void
	{
		lines.push('Held: ' + InputMonitor.heldLine());
		lines.push('Last: ' + InputMonitor.lastLine(6));
		lines.push('Rate: ' + InputMonitor.pressRate() + ' keys/s • total ' + InputMonitor.totalPresses);
		lines.push('Pointer: ' + InputMonitor.pointerLine() + ' • ' + InputMonitor.padLine());
	}

	function addSessionLines(lines:Array<String>):Void
	{
		for (line in SessionStats.lines())
			lines.push(line);

		lines.push('Framerate: ' + FramerateCap.label() + ' • recording ' + (FrameRecorder.recording ? 'on' : 'off'));
		lines.push('Overlay: ' + OverlayLayout.describe());
		lines.push('Font: ' + OverlayTheme.font.label + ' (' + OverlayTheme.fontPosition() + ') • theme ' + OverlayTheme.palette.label);
	}

	function addDeviceLines(lines:Array<String>):Void
	{
		final device:String = DeviceMonitor.deviceLine();

		if (device.length > 0)
			lines.push(device);

		final battery:Null<String> = DeviceMonitor.batteryLine();

		if (battery != null)
			lines.push('Battery: ' + battery);

		final thermal:Null<String> = DeviceMonitor.thermalLine();

		if (thermal != null)
			lines.push('Thermal: ' + thermal);

		final ram:Null<String> = DeviceMonitor.ramLine();

		if (ram != null)
			lines.push('RAM: ' + ram);

		lines.push(BuildInfo.describe());
	}

	function addDetailedLines(lines:Array<String>):Void
	{
		lines.push('FPS: ' + currentFPS + ' • avg ' + fixed(stats.avgFps, 1) + ' • 1% low ' + Math.round(stats.low1Fps) + ' • 0.1% low ' + Math.round(stats.low01Fps));
		lines.push('Frame: ' + fixed(taskTime, 1) + ' ms • jitter ' + fixed(stats.jitterMs, 1) + ' • max ' + fixed(stats.maxMs, 1) + ' • hitches ' + stats.hitches);

		var heap:String = 'Heap: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakHeapBytes) + ')';

		if (MemoryMonitor.reservedBytes > 0)
			heap += ' • reserved ' + MemoryMonitor.formatBytes(MemoryMonitor.reservedBytes, 0);

		if (MemoryMonitor.leakSuspected)
			heap += ' • (!) rising';

		lines.push(heap);

		if (MemoryMonitor.processBytes > 0)
			lines.push('Process: ' + MemoryMonitor.formatBytes(MemoryMonitor.processBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakProcessBytes) + ')');

		var world:String = 'State: ' + stateName();

		if (FlxG.state != null)
			world += ' • members ' + FlxG.state.length;

		if (FlxG.cameras != null)
			world += ' • cams ' + FlxG.cameras.list.length;

		if (MemoryMonitor.textureCount > 0)
			world += ' • textures ' + MemoryMonitor.textureCount + ' (~' + MemoryMonitor.formatBytes(MemoryMonitor.textureBytes, 0) + ')';

		lines.push(world);
	}

	function addFullLines(lines:Array<String>):Void
	{
		final update:Null<ProfilerSection> = Profiler.find('update');
		final draw:Null<ProfilerSection> = Profiler.find('draw');

		if (update != null && draw != null)
			lines.push('Update: ' + fixed(update.avgMs, 2) + ' ms • Draw: ' + fixed(draw.avgMs, 2) + ' ms (CPU)');

		final custom:Array<String> = [];

		for (section in Profiler.top(8))
		{
			if (section.name == 'update' || section.name == 'draw' || section.avgMs < 0.01)
				continue;

			if (custom.length < 3)
				custom.push(section.name + ' ' + fixed(section.avgMs, 2));
		}

		if (custom.length > 0)
			lines.push('Profiler: ' + custom.join(' • ') + ' ms');

		lines.push('Quality: ' + PerformanceGovernor.level.label() + (PerformanceGovernor.running ? ' (' + PerformanceGovernor.lastReason + ')' : ' (governor off)'));

		lines.push(backend.Optimizer.describe());
		lines.push(ObjectCensus.summary(3));
		lines.push(BuildInfo.describe());

		final device:String = DeviceMonitor.deviceLine();

		if (device.length > 0)
			lines.push(device);

		final battery:Null<String> = DeviceMonitor.batteryLine();

		if (battery != null)
			lines.push('Battery: ' + battery);

		final thermal:Null<String> = DeviceMonitor.thermalLine();

		if (thermal != null)
			lines.push('Thermal: ' + thermal);

		final ram:Null<String> = DeviceMonitor.ramLine();

		if (ram != null)
			lines.push('RAM: ' + ram);

		if (DebugLog.errorCount > 0 || DebugLog.warningCount > 0)
			lines.push('Log: ' + DebugLog.errorCount + ' errors • ' + DebugLog.warningCount + ' warnings');

		for (entry in DebugLog.recent(3, DebugLog.viewLevel))
			lines.push('> ' + shorten(DebugLog.format(entry)));
	}

	inline function usesBar():Bool
	{
		return mode == DebugMode.MEMORY || mode == DebugMode.CONSOLE;
	}

	function layout():Void
	{
		final palette:OverlayPalette = OverlayTheme.palette;

		final textWidth:Float = label.textWidth + 4;
		final textHeight:Float = label.textHeight + 4;

		var width:Float = label.x + textWidth + PADDING;
		var height:Float = textHeight + PADDING * 2;
		var cursor:Float = label.y + textHeight;

		if (graph.visible)
		{
			graph.x = label.x;
			graph.y = cursor + 2;

			width = Math.max(width, graph.x + graph.graphWidth + PADDING);
			cursor = graph.y + graph.graphHeight;
			height = cursor + PADDING;
		}

		final showBar:Bool = usesBar();
		final barY:Float = cursor + 3;

		if (showBar)
			height = barY + BAR_HEIGHT + PADDING + 1;

		overlayWidth = width;
		overlayHeight = height;

		graphics.clear();

		graphics.beginFill(palette.panel, OverlayLayout.panelAlpha(palette.alpha));
		graphics.drawRoundRect(0, 0, width, height, 10, 10);
		graphics.endFill();

		graphics.beginFill(palette.accent, 0.9);
		graphics.drawRoundRect(0, 5, EDGE, Math.max(4, height - 10), EDGE, EDGE);
		graphics.endFill();

		if (showBar)
		{
			final barX:Float = label.x;
			final barW:Float = width - barX - PADDING;
			final ratio:Float = Math.max(0, Math.min(1, memoryRatio));

			graphics.beginFill(0xFFFFFF, 0.12);
			graphics.drawRoundRect(barX, barY, barW, BAR_HEIGHT, BAR_HEIGHT, BAR_HEIGHT);
			graphics.endFill();

			final fill:Int = memoryRatio > 0.9 ? 0xFF4444 : (memoryRatio > 0.75 ? 0xFFD84D : palette.accent);

			graphics.beginFill(fill, 0.95);
			graphics.drawRoundRect(barX, barY, Math.max(BAR_HEIGHT, barW * ratio), BAR_HEIGHT, BAR_HEIGHT, BAR_HEIGHT);
			graphics.endFill();
		}

		positionOverlay();
		placePanels();
	}

	function placePanels():Void
	{
		if (logOverlay == null || helpPanel == null)
			return;

		final below:Bool = !OverlayLayout.isBottom();
		final right:Bool = OverlayLayout.isRight();

		var cursor:Float = below ? overlayHeight + PANEL_GAP : -PANEL_GAP;

		cursor = placePanel(logOverlay, cursor, below, right);
		placePanel(helpPanel, cursor, below, right);
	}

	function placePanel(panel:TextPanel, cursor:Float, below:Bool, right:Bool):Float
	{
		if (!panel.visible)
			return cursor;

		panel.x = right ? overlayWidth - panel.panelWidth : 0;

		if (below)
		{
			panel.y = cursor;
			return cursor + panel.panelHeight + PANEL_GAP;
		}

		panel.y = cursor - panel.panelHeight;
		return panel.y - PANEL_GAP;
	}

	function baseScale():Float
	{
		#if (mobile || SWITCH_BUILD)
		final stageHeight:Float = Lib.current.stage != null ? Lib.current.stage.stageHeight : 720;
		return Math.max(1, Math.min(3, stageHeight / 720));
		#else
		return 1;
		#end
	}

	function positionOverlay():Void
	{
		final factor:Float = baseScale() * OverlayLayout.scale;

		scaleX = factor;
		scaleY = factor;

		final owner = stage != null ? stage : Lib.current.stage;
		final stageWidth:Float = owner != null ? owner.stageWidth : 960;
		final stageHeight:Float = owner != null ? owner.stageHeight : 720;

		final width:Float = overlayWidth * factor;
		final height:Float = overlayHeight * factor;

		x = OverlayLayout.isRight() ? stageWidth - width - baseX - safeInsetX : baseX + safeInsetX;
		y = OverlayLayout.isBottom() ? stageHeight - height - baseY : baseY + topInset;
	}

	static function set_topInset(value:Float):Float
	{
		if (topInset == value)
			return value;

		topInset = value;

		if (instance != null)
			instance.positionOverlay();

		return value;
	}

	function set_mode(value:DebugMode):DebugMode
	{
		var raw:Int = value;

		if (raw < 0 || raw >= MODE_COUNT || ORDER.indexOf(raw) < 0)
			raw = DebugMode.NORMAL;

		mode = raw;

		applyMode();
		saveMode();

		if (visible)
			refresh(true);

		return mode;
	}

	inline function wantsProfiler():Bool
	{
		return mode == DebugMode.FULL || mode == DebugMode.PROFILER;
	}

	function updateGraphVisibility():Void
	{
		graph.visible = graphWanted && !OverlayLayout.compact;

		if (visible && instance == this)
			refresh(true);
	}

	function applyMode():Void
	{
		graphWanted = mode == DebugMode.DETAILED || mode == DebugMode.FULL || mode == DebugMode.GRAPH || mode == DebugMode.CONSOLE;
		graph.visible = graphWanted && !OverlayLayout.compact;

		MemoryMonitor.scanTextures = mode == DebugMode.DETAILED || mode == DebugMode.FULL || mode == DebugMode.MEMORY || mode == DebugMode.CONSOLE;

		if (wantsProfiler())
		{
			Profiler.attachFlixel();
			Profiler.enabled = visible;
		}
		else
		{
			Profiler.enabled = false;
			Profiler.detachFlixel();
		}

		profilerSuspended = false;
	}

	function loadMode():Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
			{
				final saved:Dynamic = Reflect.field(FlxG.save.data, SAVE_KEY);

				if (saved != null)
					mode = Std.int(saved);
			}
		}
		catch (e:Dynamic) {}
	}

	function saveMode():Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
				Reflect.setField(FlxG.save.data, SAVE_KEY, (mode : Int));
		}
		catch (e:Dynamic) {}
	}

	function onAddedToStage(_:Event):Void
	{
		raise();
		positionOverlay();

		final owner = stage;

		if (owner == null)
			return;

		owner.addEventListener(Event.RESIZE, onStageResize);

		InputMonitor.attach(owner);

		#if html5
		protectBrowserKeys();
		#end

		#if mobile
		owner.addEventListener(MouseEvent.MOUSE_DOWN, onPointerDown);
		owner.addEventListener(MouseEvent.MOUSE_UP, onPointerUp);
		#else
		owner.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		#end
	}

	#if html5
	function protectBrowserKeys():Void
	{
		try
		{
			if (FlxG.keys == null)
				return;

			final keys:Array<FlxKey> = [FlxKey.F1, FlxKey.F2, FlxKey.F3, FlxKey.F4, FlxKey.F5, FlxKey.F6, FlxKey.F7, FlxKey.F8, FlxKey.F9, FlxKey.F10];
			final current:Array<FlxKey> = FlxG.keys.preventDefaultKeys == null ? [] : FlxG.keys.preventDefaultKeys;

			for (key in keys)
			{
				if (current.indexOf(key) < 0)
					current.push(key);
			}

			FlxG.keys.preventDefaultKeys = current;
		}
		catch (e:Dynamic) {}
	}
	#end

	function onRemovedFromStage(_:Event):Void
	{
		removeStageListeners(stage);
		InputMonitor.detach();
	}

	function removeStageListeners(owner:Null<openfl.display.Stage>):Void
	{
		if (owner == null)
			return;

		owner.removeEventListener(Event.RESIZE, onStageResize);

		#if mobile
		owner.removeEventListener(MouseEvent.MOUSE_DOWN, onPointerDown);
		owner.removeEventListener(MouseEvent.MOUSE_UP, onPointerUp);
		#else
		owner.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		#end
	}

	function onStageResize(_:Event):Void
	{
		positionOverlay();
	}

	#if !mobile
	function onKeyDown(event:KeyboardEvent):Void
	{
		if (!hotkeysEnabled || !visible)
			return;

		if (logOverlay.visible)
		{
			switch (event.keyCode)
			{
				case KEY_PAGE_UP:
					logOverlay.scroll(logOverlay.lineCount);
					placePanels();
					return;

				case KEY_PAGE_DOWN:
					logOverlay.scroll(-logOverlay.lineCount);
					placePanels();
					return;

				case KEY_END:
					logOverlay.jumpToLatest();
					placePanels();
					return;

				default:
			}
		}

		final action:Int = OverlayHotkeys.resolve(event);

		if (action >= 0)
			runAction(action);
	}
	#end

	#if mobile
	function onPointerDown(event:MouseEvent):Void
	{
		if (!visible || !hitTestPoint(event.stageX, event.stageY, false))
			return;

		final now:Float = Timer.stamp();

		if (now - lastTap < 0.35)
		{
			lastTap = -10;
			pressStart = -1;
			cycleMode();
			return;
		}

		lastTap = now;
		pressStart = now;
	}

	function onPointerUp(_:MouseEvent):Void
	{
		pressStart = -1;
	}
	#end

	function checkLongPress(now:Float):Void
	{
		#if mobile
		if (pressStart >= 0 && now - pressStart >= 1.0)
		{
			pressStart = -1;
			lastTap = -10;
			exportReport();
		}
		#end
	}

	#if SWITCH_BUILD

	function pollGamepad(now:Float):Void
	{
		final pads = FlxG.gamepads;

		if (pads == null || !hotkeysEnabled)
			return;

		final both:Bool = pads.anyPressed(FlxGamepadInputID.LEFT_STICK_CLICK) && pads.anyPressed(FlxGamepadInputID.RIGHT_STICK_CLICK);

		if (both && !comboHeld)
		{
			comboHeld = true;
			comboStart = now;
			comboUsed = false;
			return;
		}

		if (both)
		{
			if (pads.anyJustPressed(FlxGamepadInputID.X))
			{
				comboUsed = true;
				cycleFont();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.Y))
			{
				comboUsed = true;
				cyclePalette();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.A))
			{
				comboUsed = true;
				cycleMemoryProfile();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.B))
			{
				comboUsed = true;
				resetStats();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.DPAD_UP))
			{
				comboUsed = true;
				toggleHelp();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.DPAD_DOWN))
			{
				comboUsed = true;
				toggleLog();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.DPAD_LEFT))
			{
				comboUsed = true;
				previousMode();
			}
			else if (pads.anyJustPressed(FlxGamepadInputID.DPAD_RIGHT))
			{
				comboUsed = true;
				cycleFramerate();
			}
			else if (!comboUsed && now - comboStart >= 1.0)
			{
				comboUsed = true;
				exportReport();
			}

			return;
		}

		if (comboHeld)
		{
			comboHeld = false;

			if (!comboUsed)
				cycleMode();
		}
	}
	#end

	static function targetFrameMs():Float
	{
		final fps:Int = FlxG.drawFramerate;
		return fps > 0 ? 1000 / fps : 16.667;
	}

	static function stateName():String
	{
		final state = FlxG.state;

		if (state == null)
			return 'none';

		var name:String = shortClassName(state);

		if (state.subState != null)
			name += ' + ' + shortClassName(state.subState);

		return name;
	}

	static function shortClassName(object:Dynamic):String
	{
		final full:String = Type.getClassName(Type.getClass(object));

		return full == null ? '?' : full.substr(full.lastIndexOf('.') + 1);
	}

	static function shorten(text:String):String
	{
		return text.length > MAX_LINE_LENGTH ? text.substr(0, MAX_LINE_LENGTH) + '...' : text;
	}

	static function fixed(value:Float, decimals:Int):String
	{
		var text:String = Std.string(MemoryMonitor.round(value, decimals));

		if (decimals > 0)
		{
			var dot:Int = text.indexOf('.');

			if (dot < 0)
			{
				text += '.';
				dot = text.length - 1;
			}

			while (text.length - dot - 1 < decimals)
				text += '0';
		}

		return text;
	}

	function get_memoryMegas():Float
	{
		return usedBytes() / (1024 * 1024);
	}
}
