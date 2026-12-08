import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.FlxSprite;

class VitaSmokeState extends FlxState
{
    override public function create():Void
    {
        super.create();

        var background = new FlxSprite().makeGraphic(960, 544, FlxColor.fromRGB(16, 24, 32));
        add(background);

        var panel = new FlxSprite(320, 172).makeGraphic(320, 200, FlxColor.fromRGB(0, 70, 150));
        add(panel);

        var title = new FlxText(0, 92, 960, "SONIC 3 FNF PORT");
        title.setFormat(null, 32, FlxColor.WHITE, "center");
        add(title);

        var status = new FlxText(0, 238, 960, "PLAYSTATION VITA - RUNTIME TEST");
        status.setFormat(null, 18, FlxColor.WHITE, "center");
        add(status);

        var resolution = new FlxText(0, 420, 960, "960 x 544  |  60 FPS TARGET");
        resolution.setFormat(null, 16, FlxColor.fromRGB(180, 210, 230), "center");
        add(resolution);
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);
    }
}
