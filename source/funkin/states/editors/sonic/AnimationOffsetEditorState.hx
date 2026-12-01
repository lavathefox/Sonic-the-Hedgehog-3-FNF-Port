package states.editors.sonic;

class AnimationOffsetEditorState extends SonicEditorBase
{
	var spr:FlxSprite;

	override function setup()
	{
		editorName = 'Animation Offset Editor';
		fileName = 'animations.json';
		listMode = true;
		listKey = 'animations';
		nameKey = 'anim';
		fields = [
			fStr('anim', 'Animation Name', 'idle'),
			fStr('image', 'Image', 'characters/BOYFRIEND'),
			fStr('prefix', 'XML Prefix', 'BF idle dance'),
			fInt('fps', 'FPS', 24, 1, 120),
			fBool('loop', 'Loop', false),
			fFloat('offsetX', 'Offset X', 0, -9999, 9999, 1),
			fFloat('offsetY', 'Offset Y', 0, -9999, 9999, 1),
			fBool('flipX', 'Flip X', false)
		];
	}

	override function createPreview()
	{
		spr = new FlxSprite(previewX + previewW / 2 - 100, previewY + 300);
		spr.visible = false;
		add(spr);
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (spr == null) return;
		try
		{
			var atlas = Paths.getSparrowAtlas(str('image'));
			if (atlas == null)
			{
				spr.visible = false;
				return;
			}
			spr.frames = atlas;
			spr.animation.destroyAnimations();
			spr.animation.addByPrefix('preview', str('prefix'), Std.int(Math.max(1, num('fps'))), val('loop') == true);
			spr.animation.play('preview', true);
			spr.flipX = val('flipX') == true;
			spr.offset.set(num('offsetX'), num('offsetY'));
			spr.visible = true;
		}
		catch (e:Dynamic)
		{
			spr.visible = false;
		}
	}

	override function handleKeys(elapsed:Float)
	{
		var s:Float = FlxG.keys.pressed.SHIFT ? 10 : 1;
		if (FlxG.keys.justPressed.LEFT) addNum('offsetX', s);
		if (FlxG.keys.justPressed.RIGHT) addNum('offsetX', -s);
		if (FlxG.keys.justPressed.UP) addNum('offsetY', s);
		if (FlxG.keys.justPressed.DOWN) addNum('offsetY', -s);
		if (FlxG.keys.justPressed.SPACE && spr.visible && spr.animation.curAnim != null) spr.animation.play('preview', true);
	}
}
