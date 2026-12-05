package states.editors.sonic;


class CamBtn extends FlxSpriteGroup
{
	public var bg:FlxSprite;
	public var caption:FlxText;
	public var onClick:Void->Void;
	public var enabled:Bool = true;
	public var toggled(default, set):Bool = false;
	public var baseColor:Int;

	var bw:Int;
	var bh:Int;
	var hover:Bool = false;
	var held:Bool = false;

	public function new(x:Float = 0, y:Float = 0, label:String = '', ?onClick:Void->Void, w:Int = 80, h:Int = 28, color:Int = 0xFF3A3A58)
	{
		super(x, y);
		bw = w;
		bh = h;
		baseColor = color;

		bg = new FlxSprite().makeGraphic(w, h, FlxColor.WHITE);
		bg.color = color;
		add(bg);

		var size:Int = Std.int(Math.max(10, Math.min(16, h * 0.5)));
		caption = new FlxText(0, 0, w, label, size);
		caption.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, CENTER);
		caption.y = (h - caption.height) / 2;
		add(caption);

		this.onClick = onClick;
	}

	public function setLabel(text:String)
	{
		if (caption.text != text) caption.text = text;
	}

	function set_toggled(v:Bool):Bool
	{
		toggled = v;
		return v;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (!exists || !visible) return;

		var mx:Float = FlxG.mouse.x;
		var my:Float = FlxG.mouse.y;
		hover = enabled && mx >= bg.x && mx < bg.x + bw && my >= bg.y && my < bg.y + bh;

		if (hover && FlxG.mouse.justPressed)
		{
			held = true;
			if (onClick != null) onClick();
		}
		if (!FlxG.mouse.pressed) held = false;

		var c:FlxColor = toggled ? 0xFF2E7DB8 : baseColor;
		if (!enabled) c = 0xFF2A2A34;
		else if (held) c = FlxColor.interpolate(c, FlxColor.WHITE, 0.45);
		else if (hover) c = FlxColor.interpolate(c, FlxColor.WHITE, 0.22);
		bg.color = c;
		caption.alpha = enabled ? 1 : 0.4;
	}
}
