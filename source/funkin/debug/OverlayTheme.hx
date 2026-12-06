package debug;

import flixel.FlxG;
import openfl.text.TextFormat;
import openfl.utils.AssetType;
import openfl.utils.Assets;

typedef OverlayFont =
{
	var id:String;
	var label:String;

	var file:Null<String>;

	var size:Int;
}

typedef OverlayPalette =
{
	var id:String;
	var label:String;
	var text:Int;
	var accent:Int;
	var panel:Int;
	var alpha:Float;
}

class OverlayTheme
{
	static inline var SAVE_FONT:String = 'debugOverlayFont';
	static inline var SAVE_PALETTE:String = 'debugOverlayPalette';

	static inline var SIZE_BOOST:Int = #if (mobile || SWITCH_BUILD) 2 #else 0 #end;

	public static final FONTS:Array<OverlayFont> = [
		{id: 'system', label: 'System', file: null, size: 14},
		{id: 'vcr', label: 'VCR OSD', file: 'vcr.ttf', size: 15},
		{id: 'pixel', label: 'Pixel Latin', file: 'pixel-latin.ttf', size: 14},
		{id: 'jetbrains', label: 'JetBrains Mono', file: 'overlay/JetBrainsMono-Medium.ttf', size: 13},
		{id: 'plex', label: 'IBM Plex Mono', file: 'overlay/IBMPlexMono-Medium.ttf', size: 13},
		{id: 'dm', label: 'DM Mono', file: 'overlay/DMMono-Medium.ttf', size: 13},
		{id: 'space', label: 'Space Mono', file: 'overlay/SpaceMono-Regular.ttf', size: 13},
		{id: 'sharetech', label: 'Share Tech Mono', file: 'overlay/ShareTechMono-Regular.ttf', size: 14}
	];

	public static final PALETTES:Array<OverlayPalette> = [
		{id: 'classic', label: 'Classic', text: 0xFFFFFF, accent: 0xFFFFFF, panel: 0x000000, alpha: 0.40},
		{id: 'sonic', label: 'Sonic Blue', text: 0xE8F1FF, accent: 0x2F7BFF, panel: 0x0A1330, alpha: 0.62},
		{id: 'emerald', label: 'Emerald', text: 0xD2FFE6, accent: 0x2EE6A6, panel: 0x06120E, alpha: 0.62},
		{id: 'amber', label: 'Amber', text: 0xFFEBC8, accent: 0xFFB02E, panel: 0x140D02, alpha: 0.62},
		{id: 'ice', label: 'Ice', text: 0xEAF6FF, accent: 0x8FD3FF, panel: 0x0B1620, alpha: 0.58}
	];

	public static var fontIndex(default, null):Int = 0;
	public static var paletteIndex(default, null):Int = 0;

	public static var embedded(default, null):Bool = false;

	public static var font(get, never):OverlayFont;
	public static var palette(get, never):OverlayPalette;

	static final resolved:Map<String, String> = new Map();
	static final missing:Map<String, Bool> = new Map();

	public static function load():Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
			{
				final savedFont:Dynamic = Reflect.field(FlxG.save.data, SAVE_FONT);
				final savedPalette:Dynamic = Reflect.field(FlxG.save.data, SAVE_PALETTE);

				if (savedFont != null)
					fontIndex = clamp(Std.int(savedFont), FONTS.length);

				if (savedPalette != null)
					paletteIndex = clamp(Std.int(savedPalette), PALETTES.length);
			}
		}
		catch (e:Dynamic) {}

		if (!isAvailable(fontIndex))
			fontIndex = 0;
	}

	public static function cycleFont(step:Int = 1):OverlayFont
	{
		var next:Int = fontIndex;

		for (i in 0...FONTS.length)
		{
			next = wrap(next + step, FONTS.length);

			if (isAvailable(next))
				break;
		}

		fontIndex = next;
		save(SAVE_FONT, fontIndex);
		return font;
	}

	public static function cyclePalette(step:Int = 1):OverlayPalette
	{
		paletteIndex = wrap(paletteIndex + step, PALETTES.length);
		save(SAVE_PALETTE, paletteIndex);
		return palette;
	}

	public static function format(scale:Float = 1):TextFormat
	{
		final current:OverlayFont = font;
		final name:String = resolve(current);

		embedded = current.file != null && name != '_sans';

		return new TextFormat(name, Math.round((current.size + SIZE_BOOST) * scale), palette.text);
	}

	public static function isAvailable(index:Int):Bool
	{
		final candidate:OverlayFont = FONTS[clamp(index, FONTS.length)];

		if (candidate.file == null)
			return true;

		return resolve(candidate) != '_sans';
	}

	static function resolve(candidate:OverlayFont):String
	{
		if (candidate.file == null)
			return '_sans';

		final cached:Null<String> = resolved.get(candidate.id);

		if (cached != null)
			return cached;

		if (missing.exists(candidate.id))
			return '_sans';

		var name:String = '_sans';

		try
		{
			final path:String = 'assets/fonts/' + candidate.file;

			if (Assets.exists(path, AssetType.FONT))
			{
				final loaded = Assets.getFont(path);

				if (loaded != null && loaded.fontName != null)
					name = loaded.fontName;
			}
		}
		catch (e:Dynamic)
		{
			trace('OverlayTheme: could not load ' + candidate.file + ' -> ' + e);
		}

		if (name == '_sans')
			missing.set(candidate.id, true);
		else
			resolved.set(candidate.id, name);

		return name;
	}

	static function save(key:String, value:Int):Void
	{
		try
		{
			if (FlxG.save != null && FlxG.save.data != null)
				Reflect.setField(FlxG.save.data, key, value);
		}
		catch (e:Dynamic) {}
	}

	static inline function clamp(value:Int, length:Int):Int
		return value < 0 ? 0 : (value >= length ? length - 1 : value);

	static inline function wrap(index:Int, length:Int):Int
		return ((index % length) + length) % length;

	static function get_font():OverlayFont
		return FONTS[clamp(fontIndex, FONTS.length)];

	static function get_palette():OverlayPalette
		return PALETTES[clamp(paletteIndex, PALETTES.length)];
}
