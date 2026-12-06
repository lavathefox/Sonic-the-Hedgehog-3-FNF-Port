package debug;

import haxe.io.Path;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.PNGEncoderOptions;
import openfl.utils.ByteArray;
#if sys
import backend.Sonic3Storage;
import sys.FileSystem;
import sys.io.File;
#end
#if html5
import js.Browser;
#end

class ScreenshotTool
{
	public static var includeOverlay:Bool = false;

	public static var lastPath(default, null):Null<String> = null;

	public static function capture():Null<String>
	{
		final stage = Lib.current.stage;

		if (stage == null || stage.stageWidth <= 0 || stage.stageHeight <= 0)
			return null;

		final counter:Null<FPSCounter> = FPSCounter.instance;
		final wasVisible:Bool = counter != null && counter.visible;

		if (!includeOverlay && counter != null)
			counter.visible = false;

		var bitmap:Null<BitmapData> = null;
		var result:Null<String> = null;

		try
		{
			bitmap = new BitmapData(stage.stageWidth, stage.stageHeight, false, 0x000000);
			bitmap.draw(stage);
		}
		catch (e:Dynamic)
		{
			DebugLog.warn('Screenshot failed: ' + e, 'Screenshot');
			bitmap = null;
		}

		if (counter != null)
			counter.visible = wasVisible;

		if (bitmap == null)
			return null;

		try
		{
			result = store(bitmap);
		}
		catch (e:Dynamic)
		{
			DebugLog.warn('Screenshot could not be stored: ' + e, 'Screenshot');
		}

		bitmap.dispose();

		if (result != null)
			lastPath = result;

		return result;
	}

	static function store(bitmap:BitmapData):Null<String>
	{
		final name:String = 'screenshot_' + Date.now().toString().split(' ').join('_').split(':').join('-') + '.png';

		#if sys
		final bytes:ByteArray = bitmap.encode(bitmap.rect, new PNGEncoderOptions());
		final raw:haxe.io.Bytes = bytes;
		final folder:String = Path.join([Sonic3Storage.getRoot(), 'screenshots']);

		ensureFolder(folder);

		final path:String = Path.join([folder, name]);

		File.saveBytes(path, raw);

		return path;
		#elseif html5
		final bytes:ByteArray = bitmap.encode(bitmap.rect, new PNGEncoderOptions());
		final raw:haxe.io.Bytes = bytes;
		final blob = new js.html.Blob([cast raw.getData()], {type: 'image/png'});
		final link = Browser.document.createAnchorElement();

		link.href = js.html.URL.createObjectURL(blob);
		link.download = name;
		link.click();
		js.html.URL.revokeObjectURL(link.href);

		return name;
		#else
		return null;
		#end
	}

	#if sys
	static function ensureFolder(folder:String):Void
	{
		if (folder.length == 0 || FileSystem.exists(folder))
			return;

		final parent:String = Path.directory(folder);

		if (parent.length > 0 && parent != folder)
			ensureFolder(parent);

		FileSystem.createDirectory(folder);
	}
	#end
}
