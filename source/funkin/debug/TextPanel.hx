package debug;

import debug.OverlayTheme.OverlayPalette;
import debug.tools.OverlayLayout;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;

class TextPanel extends Sprite
{
	public var panelWidth(default, null):Float = 0;
	public var panelHeight(default, null):Float = 0;

	static inline var PADDING:Int = 5;
	static inline var EDGE:Int = 3;

	final field:TextField;

	var rows:Array<String> = [];
	var tints:Array<Int> = [];

	public function new()
	{
		super();

		mouseEnabled = false;
		mouseChildren = false;
		visible = false;

		field = new TextField();
		field.selectable = false;
		field.mouseEnabled = false;
		field.multiline = true;
		field.wordWrap = false;
		field.autoSize = TextFieldAutoSize.LEFT;
		field.x = PADDING + EDGE;
		field.y = PADDING;
		addChild(field);

		applyStyle();
	}

	public function toggle():Bool
	{
		visible = !visible;
		return visible;
	}

	public function applyStyle():Void
	{
		final format = OverlayTheme.format(0.9);

		field.embedFonts = OverlayTheme.embedded;
		field.defaultTextFormat = format;
		field.setTextFormat(format);

		redraw();
	}

	public function setLines(lines:Array<String>, ?colors:Array<Int>):Void
	{
		rows = lines;
		tints = colors == null ? [] : colors;

		redraw();
	}

	function redraw():Void
	{
		final palette:OverlayPalette = OverlayTheme.palette;

		field.text = rows.join('\n');
		field.textColor = palette.text;

		var begin:Int = 0;

		for (i in 0...rows.length)
		{
			final end:Int = begin + rows[i].length;
			final color:Int = i < tints.length ? tints[i] : -1;

			if (color >= 0 && end > begin)
			{
				final format = OverlayTheme.format(0.9);
				format.color = color;
				field.setTextFormat(format, begin, end);
			}

			begin = end + 1;
		}

		panelWidth = field.x + field.textWidth + 4 + PADDING;
		panelHeight = field.textHeight + 4 + PADDING * 2;

		graphics.clear();

		graphics.beginFill(palette.panel, OverlayLayout.panelAlpha(palette.alpha));
		graphics.drawRoundRect(0, 0, panelWidth, panelHeight, 10, 10);
		graphics.endFill();

		graphics.beginFill(palette.accent, 0.9);
		graphics.drawRoundRect(0, 5, EDGE, Math.max(4, panelHeight - 10), EDGE, EDGE);
		graphics.endFill();
	}
}
