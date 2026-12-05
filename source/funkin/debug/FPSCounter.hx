package debug;

import debug.Profiler.ProfilerSection;
import debug.tools.BuildInfo;
import debug.tools.ObjectCensus;
import debug.tools.OverlayOrder;
import flixel.FlxG;
import haxe.Timer;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

enum abstract DebugMode(Int) from Int to Int
{
	var MINIMAL = 0;
	var NORMAL = 1;
	var DETAILED = 2;
	var FULL = 3;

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
			default: 'FULL';
		}
	}
}

class FPSCounter extends Sprite
{
	public static var instance(default, null):Null<FPSCounter>;

	public static var hotkeysEnabled:Bool = true;

	public static var safeInsetX:Float = #if mobile 24 #else 0 #end;

	public static var topInset(default, set):Float = 0;

	static inline var PADDING:Int = 4;
	static inline var MAX_LINE_LENGTH:Int = 90;
	static inline var SAVE_KEY:String = 'debugOverlayMode';

	static inline var KEY_F3:Int = 114;
	static inline var KEY_F4:Int = 115;

	public var currentFPS(default, null):Int = 0;

	public var taskTime(default, null):Float = 0;

	public var memoryMegas(get, never):Float;

	public var mode(default, set):DebugMode = DebugMode.NORMAL;

	public var updateInterval:Float = #if mobile 0.5 #else 0.25 #end;

	public final stats:FrameStats = new FrameStats(240);

	final label:TextField;
	final graph:FrameGraph;
	final baseColor:Int;

	var baseX:Float;
	var baseY:Float;
	var lastStamp:Float = 0;
	var sinceRefresh:Float = 0;
	var wasHidden:Bool = true;
	var profilerSuspended:Bool = false;

	var notice:String = '';
	var noticeUntil:Float = 0;

	var lastTap:Float = -10;
	var pressStart:Float = -1;

	public function new(x:Float = 10, y:Float = 10, color:Int = 0xFFFFFF)
	{
		super();

		baseX = x;
		baseY = y;
		baseColor = color;

		mouseEnabled = false;
		mouseChildren = false;

		label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.multiline = true;
		label.wordWrap = false;
		label.autoSize = TextFieldAutoSize.LEFT;
		label.defaultTextFormat = new TextFormat('_sans', #if mobile 16 #else 14 #end, color);
		label.textColor = color;
		label.x = PADDING;
		label.y = PADDING;
		label.text = 'FPS: 0';
		addChild(label);

		graph = new FrameGraph(#if mobile 220 #else 180 #end, 36);
		graph.visible = false;
		addChild(graph);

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

	public function raise():Bool
	{
		return OverlayOrder.raise(this);
	}

	public function cycleMode():Void
	{
		mode = (mode + 1) % 4;
		showNotice('Debug: ' + mode.label());
	}

	public function resetStats():Void
	{
		stats.reset();
		MemoryMonitor.resetPeaks();
		sinceRefresh = 0;
		showNotice('Stats reset');
		refresh();
	}

	public function showNotice(text:String, seconds:Float = 2.5):Void
	{
		notice = text;
		noticeUntil = Timer.stamp() + seconds;

		if (visible)
			refresh();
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
				Profiler.enabled = mode == DebugMode.FULL;
			}

			refresh();
			return;
		}

		checkLongPress(now);

		if (dt <= 0 || dt > 1)
			return;

		stats.push(dt * 1000);
		Profiler.endFrame();

		sinceRefresh += dt;

		if (sinceRefresh >= updateInterval)
		{
			sinceRefresh = 0;
			refresh();
		}
	}

	function refresh():Void
	{
		final targetMs:Float = targetFrameMs();

		stats.hitchThresholdMs = targetMs * 2;
		stats.refresh();

		final lastSecond:Int = Std.int(Math.max(1, Math.round(1000 / targetMs)));
		final average:Float = stats.averageOfLast(lastSecond);

		taskTime = average;
		currentFPS = average > 0 ? Math.round(1000 / average) : 0;

		MemoryMonitor.update();

		if (mode == DebugMode.FULL)
		{
			DeviceMonitor.update();
			ObjectCensus.update();
		}

		if (Timer.stamp() > noticeUntil)
			notice = '';

		label.text = buildText();
		label.textColor = pickColor(targetMs);

		if (graph.visible)
			graph.redraw(stats, targetMs);

		layout();
	}

	function pickColor(targetMs:Float):Int
	{
		final ratio:Float = currentFPS / (1000 / targetMs);

		if (ratio < 0.6)
			return 0xFF4444;

		if (ratio < 0.9 || DeviceMonitor.thermal.isThrottling() || DeviceMonitor.lowMemory)
			return 0xFFD84D;

		return baseColor;
	}

	function buildText():String
	{
		final lines:Array<String> = [];

		if (notice.length > 0)
			lines.push('» ' + notice);

		final used:Float = MemoryMonitor.processBytes > 0 ? MemoryMonitor.processBytes : MemoryMonitor.heapBytes;

		switch (mode)
		{
			case DebugMode.MINIMAL:
				lines.push(currentFPS + ' FPS');

			case DebugMode.NORMAL:
				lines.push('FPS: ' + currentFPS + ' • Memory: ' + MemoryMonitor.formatBytes(used) + ' • Frame: ' + fixed(taskTime, 1) + ' ms');

			default:
				addDetailedLines(lines);

				if (mode == DebugMode.FULL)
					addFullLines(lines);
		}

		return lines.join('\n');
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

		for (entry in DebugLog.recent(3))
			lines.push('> ' + shorten(DebugLog.format(entry)));
	}

	function layout():Void
	{
		final textWidth:Float = label.textWidth + 4;
		final textHeight:Float = label.textHeight + 4;

		var width:Float = textWidth + PADDING * 2;
		var height:Float = textHeight + PADDING * 2;

		if (graph.visible)
		{
			graph.x = PADDING;
			graph.y = label.y + textHeight + 2;

			width = Math.max(width, graph.graphWidth + PADDING * 2);
			height = graph.y + graph.graphHeight + PADDING;
		}

		graphics.clear();
		graphics.beginFill(0x000000, 0.4);
		graphics.drawRoundRect(0, 0, width, height, 8, 8);
		graphics.endFill();
	}

	function positionOverlay():Void
	{
		x = baseX + safeInsetX;
		y = baseY + topInset;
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

	function applyScale():Void
	{
		#if mobile
		final stageHeight:Float = Lib.current.stage != null ? Lib.current.stage.stageHeight : 720;
		final factor:Float = Math.max(1, Math.min(3, stageHeight / 720));

		scaleX = factor;
		scaleY = factor;
		#end
	}

	function set_mode(value:DebugMode):DebugMode
	{
		final raw:Int = value;
		final clamped:Int = raw < 0 ? 0 : (raw > 3 ? 3 : raw);

		mode = clamped;

		applyMode();
		saveMode();

		if (visible)
			refresh();

		return mode;
	}

	function applyMode():Void
	{
		graph.visible = mode >= DebugMode.DETAILED;

		MemoryMonitor.scanTextures = mode >= DebugMode.DETAILED;

		if (mode == DebugMode.FULL)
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
		applyScale();
		positionOverlay();

		final owner = stage;

		if (owner == null)
			return;

		owner.addEventListener(Event.RESIZE, onStageResize);

		#if mobile
		owner.addEventListener(MouseEvent.MOUSE_DOWN, onPointerDown);
		owner.addEventListener(MouseEvent.MOUSE_UP, onPointerUp);
		#else
		owner.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		#end
	}

	function onRemovedFromStage(_:Event):Void
	{
		removeStageListeners(stage);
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
		applyScale();
		positionOverlay();
	}

	#if !mobile
	function onKeyDown(event:KeyboardEvent):Void
	{
		if (!hotkeysEnabled || !visible)
			return;

		switch (event.keyCode)
		{
			case KEY_F3:
				if (event.shiftKey)
					resetStats();
				else
					cycleMode();

			case KEY_F4:
				if (event.shiftKey)
				{
					MemoryMonitor.collect(true);
					showNotice('GC done: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes));
				}
				else
				{
					exportReport();
				}

			default:
		}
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
		final bytes:Float = MemoryMonitor.processBytes > 0 ? MemoryMonitor.processBytes : MemoryMonitor.heapBytes;
		return bytes / (1024 * 1024);
	}
}
