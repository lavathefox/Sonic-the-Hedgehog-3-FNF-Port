package debug;

import flixel.FlxG;
import openfl.events.KeyboardEvent;

enum abstract OverlayAction(Int) from Int to Int
{
	var CYCLE_MODE = 0;
	var PREVIOUS_MODE = 1;
	var RESET_STATS = 2;
	var EXPORT_REPORT = 3;
	var COLLECT_GARBAGE = 4;
	var DUMP_LOG = 5;
	var CYCLE_FONT = 6;
	var PREVIOUS_FONT = 7;
	var CYCLE_PALETTE = 8;
	var CYCLE_MEMORY_PROFILE = 9;
	var CYCLE_FRAMERATE = 10;
	var TOGGLE_HELP = 11;
	var SCREENSHOT = 12;
	var TOGGLE_LOG = 13;
	var CYCLE_LOG_LEVEL = 14;
	var CLEAR_LOG = 15;
	var TOGGLE_RECORDING = 16;
	var TOGGLE_FREEZE = 17;
	var CYCLE_ANCHOR = 18;
	var CYCLE_SCALE = 19;
	var CYCLE_OPACITY = 20;
	var TOGGLE_COMPACT = 21;
	var RESET_LAYOUT = 22;
	var RESTORE_FRAMERATE = 23;
	var CLEAR_INPUT = 24;

	public function label():String
	{
		return switch (this)
		{
			case 0: 'Next mode';
			case 1: 'Previous mode';
			case 2: 'Reset stats';
			case 3: 'Export report';
			case 4: 'Force GC';
			case 5: 'Dump log file';
			case 6: 'Next font';
			case 7: 'Previous font';
			case 8: 'Next theme';
			case 9: 'Memory profile';
			case 10: 'Framerate cap';
			case 11: 'Help panel';
			case 12: 'Screenshot';
			case 13: 'Log window';
			case 14: 'Log level';
			case 15: 'Clear log';
			case 16: 'Record frames';
			case 17: 'Freeze overlay';
			case 18: 'Move overlay';
			case 19: 'Overlay size';
			case 20: 'Overlay opacity';
			case 21: 'Compact mode';
			case 22: 'Reset layout';
			case 23: 'Restore framerate';
			case 24: 'Clear input';
			default: 'Action ' + this;
		}
	}
}

typedef OverlayBinding =
{
	var key:Int;
	var ctrl:Bool;
	var shift:Bool;
	var alt:Bool;
	var action:Int;
}

class OverlayHotkeys
{
	public static inline var JUMP_BASE:Int = 100;

	public static inline var KEY_F1:Int = 112;
	public static inline var KEY_F2:Int = 113;
	public static inline var KEY_F3:Int = 114;
	public static inline var KEY_F4:Int = 115;
	public static inline var KEY_F5:Int = 116;
	public static inline var KEY_F6:Int = 117;
	public static inline var KEY_F7:Int = 118;
	public static inline var KEY_F8:Int = 119;
	public static inline var KEY_F9:Int = 120;
	public static inline var KEY_F10:Int = 121;

	static inline var SAVE_KEY:String = 'debugOverlayBindings';

	public static final bindings:Array<OverlayBinding> = [];

	static var ready:Bool = false;

	public static function load():Void
	{
		ready = true;
		defaults();

		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
			{
				final saved:Dynamic = Reflect.field(FlxG.save.data, SAVE_KEY);

				if (saved != null && Std.isOfType(saved, Array))
				{
					final parsed:Array<OverlayBinding> = [];
					final rows:Array<Dynamic> = cast saved;

					for (row in rows)
					{
						final binding:Null<OverlayBinding> = parse(Std.string(row));

						if (binding == null)
						{
							parsed.resize(0);
							break;
						}

						parsed.push(binding);
					}

					if (parsed.length > 0)
					{
						bindings.resize(0);

						for (binding in parsed)
							bindings.push(binding);
					}
				}
			}
		}
		catch (e:Dynamic) {}
	}

	public static function defaults():Void
	{
		bindings.resize(0);

		addDefault(KEY_F1, OverlayAction.TOGGLE_HELP);
		addDefault(KEY_F1, OverlayAction.RESET_LAYOUT, false, true);

		addDefault(KEY_F2, OverlayAction.SCREENSHOT);

		addDefault(KEY_F3, OverlayAction.CYCLE_MODE);
		addDefault(KEY_F3, OverlayAction.RESET_STATS, false, true);
		addDefault(KEY_F3, OverlayAction.PREVIOUS_MODE, true);

		addDefault(KEY_F4, OverlayAction.EXPORT_REPORT);
		addDefault(KEY_F4, OverlayAction.COLLECT_GARBAGE, false, true);
		addDefault(KEY_F4, OverlayAction.DUMP_LOG, true);

		addDefault(KEY_F5, OverlayAction.TOGGLE_LOG);
		addDefault(KEY_F5, OverlayAction.CYCLE_LOG_LEVEL, false, true);
		addDefault(KEY_F5, OverlayAction.CLEAR_LOG, true);

		addDefault(KEY_F6, OverlayAction.CYCLE_FONT);
		addDefault(KEY_F6, OverlayAction.CYCLE_PALETTE, false, true);
		addDefault(KEY_F6, OverlayAction.PREVIOUS_FONT, true);

		addDefault(KEY_F7, OverlayAction.CYCLE_MEMORY_PROFILE);
		addDefault(KEY_F7, OverlayAction.CYCLE_FRAMERATE, false, true);
		addDefault(KEY_F7, OverlayAction.RESTORE_FRAMERATE, true);

		addDefault(KEY_F8, OverlayAction.TOGGLE_RECORDING);
		addDefault(KEY_F8, OverlayAction.TOGGLE_FREEZE, false, true);
		addDefault(KEY_F8, OverlayAction.CLEAR_INPUT, true);

		addDefault(KEY_F9, OverlayAction.CYCLE_ANCHOR);
		addDefault(KEY_F9, OverlayAction.CYCLE_SCALE, false, true);

		addDefault(KEY_F10, OverlayAction.CYCLE_OPACITY);
		addDefault(KEY_F10, OverlayAction.TOGGLE_COMPACT, false, true);

		for (n in 0...10)
			addDefault(n == 9 ? 48 : 49 + n, JUMP_BASE + n, false, false, true);
	}

	public static function resolve(event:KeyboardEvent):Int
	{
		if (!ready)
			load();

		for (binding in bindings)
		{
			if (binding.key == event.keyCode && binding.ctrl == event.ctrlKey && binding.shift == event.shiftKey && binding.alt == event.altKey)
				return binding.action;
		}

		return -1;
	}

	public static function bind(action:Int, key:Int, ctrl:Bool = false, shift:Bool = false, alt:Bool = false):Void
	{
		if (!ready)
			load();

		var index:Int = bindings.length;

		while (index-- > 0)
		{
			final existing:OverlayBinding = bindings[index];

			if (existing.action == action || (existing.key == key && existing.ctrl == ctrl && existing.shift == shift && existing.alt == alt))
				bindings.splice(index, 1);
		}

		bindings.push({key: key, ctrl: ctrl, shift: shift, alt: alt, action: action});
		persist();
	}

	public static function unbind(action:Int):Void
	{
		if (!ready)
			load();

		var index:Int = bindings.length;

		while (index-- > 0)
		{
			if (bindings[index].action == action)
				bindings.splice(index, 1);
		}

		persist();
	}

	public static function resetDefaults():Void
	{
		ready = true;
		defaults();

		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
				Reflect.deleteField(FlxG.save.data, SAVE_KEY);
		}
		catch (e:Dynamic) {}
	}

	public static function describe():Array<String>
	{
		if (!ready)
			load();

		final rows:Array<String> = [];
		var jump:Bool = false;

		for (binding in bindings)
		{
			if (binding.action >= JUMP_BASE)
			{
				jump = true;
				continue;
			}

			final action:OverlayAction = binding.action;

			rows.push(pad(combo(binding), 10) + action.label());
		}

		if (jump)
			rows.push(pad('Alt+1..0', 10) + 'Jump to mode');

		return rows;
	}

	public static function combo(binding:OverlayBinding):String
	{
		return (binding.ctrl ? 'Ctrl+' : '') + (binding.shift ? 'Shift+' : '') + (binding.alt ? 'Alt+' : '') + keyName(binding.key);
	}

	public static function keyName(code:Int):String
	{
		if (code >= 112 && code <= 123)
			return 'F' + (code - 111);

		if (code >= 48 && code <= 57)
			return String.fromCharCode(code);

		if (code >= 65 && code <= 90)
			return String.fromCharCode(code);

		return 'Key' + code;
	}

	static function addDefault(key:Int, action:Int, ctrl:Bool = false, shift:Bool = false, alt:Bool = false):Void
	{
		bindings.push({key: key, ctrl: ctrl, shift: shift, alt: alt, action: action});
	}

	static function persist():Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
			{
				final rows:Array<String> = [];

				for (binding in bindings)
					rows.push(binding.key + ',' + ((binding.ctrl ? 1 : 0) | (binding.shift ? 2 : 0) | (binding.alt ? 4 : 0)) + ',' + binding.action);

				Reflect.setField(FlxG.save.data, SAVE_KEY, rows);
			}
		}
		catch (e:Dynamic) {}
	}

	static function parse(row:String):Null<OverlayBinding>
	{
		final parts:Array<String> = row.split(',');

		if (parts.length != 3)
			return null;

		final key:Null<Int> = Std.parseInt(parts[0]);
		final flags:Null<Int> = Std.parseInt(parts[1]);
		final action:Null<Int> = Std.parseInt(parts[2]);

		if (key == null || flags == null || action == null)
			return null;

		return {
			key: key,
			ctrl: (flags & 1) != 0,
			shift: (flags & 2) != 0,
			alt: (flags & 4) != 0,
			action: action
		};
	}

	static function pad(text:String, width:Int):String
	{
		var out:String = text;

		while (out.length < width)
			out += ' ';

		return out;
	}
}
