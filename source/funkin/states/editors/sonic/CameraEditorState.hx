package states.editors.sonic;

class CameraEditorState extends SonicEditorBase
{
	var frame:FlxSprite;
	var view:FlxSprite;
	var marks:Array<FlxSprite> = [];
	var legend:FlxText;

	override function setup()
	{
		editorName = 'Camera Editor';
		fileName = 'camera.json';
		showSummary = false;
		fields = [
			fFloat('zoom', 'Default Zoom', 1, 0.1, 5, 0.05),
			fFloat('hudZoom', 'HUD Zoom', 1, 0.1, 5, 0.05),
			fFloat('speed', 'Camera Speed', 1, 0.1, 10, 0.1),
			fFloat('bumpZoom', 'Bump Zoom', 0.015, 0, 1, 0.005),
			fInt('bumpEvery', 'Bump Every Beats', 4, 1, 16),
			fFloat('shakeIntensity', 'Shake Intensity', 0.003, 0, 1, 0.001),
			fFloat('shakeDuration', 'Shake Duration', 0.2, 0, 10, 0.05),
			fInt('bfX', 'BF Cam X', 0, -2000, 2000),
			fInt('bfY', 'BF Cam Y', 0, -2000, 2000),
			fInt('dadX', 'Dad Cam X', 0, -2000, 2000),
			fInt('dadY', 'Dad Cam Y', 0, -2000, 2000),
			fInt('gfX', 'GF Cam X', 0, -2000, 2000),
			fInt('gfY', 'GF Cam Y', 0, -2000, 2000)
		];
		extraButtons.push({label: 'Export Lua', cb: exportLua});
	}

	override function createPreview()
	{
		frame = new FlxSprite(previewX + 20, previewY + 20).makeGraphic(640, 360, 0xFF000000);
		add(frame);
		view = new FlxSprite().makeGraphic(640, 360, FlxColor.WHITE);
		view.alpha = 0.25;
		add(view);
		var colors:Array<Int> = [0xFF00C8FF, 0xFFFF4060, 0xFFFFD800];
		for (c in colors)
		{
			var m:FlxSprite = new FlxSprite().makeGraphic(12, 12, c);
			marks.push(m);
			add(m);
		}
		legend = new FlxText(previewX + 20, previewY + 392, previewW - 40, 'Blue: BF   Red: Dad   Yellow: GF   White box: visible area at the default zoom', 14);
		legend.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		add(legend);
	}

	override function refreshPreview()
	{
		super.refreshPreview();
		if (frame == null) return;
		var z:Float = Math.max(0.1, num('zoom'));
		view.scale.set(1 / z, 1 / z);
		view.updateHitbox();
		view.setPosition(frame.x + 320 - view.width / 2, frame.y + 180 - view.height / 2);
		var keys:Array<Array<String>> = [['bfX', 'bfY'], ['dadX', 'dadY'], ['gfX', 'gfY']];
		for (i in 0...3)
			marks[i].setPosition(frame.x + 320 + num(keys[i][0]) * 0.25 - 6, frame.y + 180 + num(keys[i][1]) * 0.25 - 6);
	}

	function exportLua()
	{
		var l:Array<String> = [];
		l.push('local zoom = ' + str('zoom'));
		l.push('local hudZoom = ' + str('hudZoom'));
		l.push('local speed = ' + str('speed'));
		l.push('local shakeIntensity = ' + str('shakeIntensity'));
		l.push('local shakeDuration = ' + str('shakeDuration'));
		l.push('local offsets = {');
		l.push('    boyfriend = {' + str('bfX') + ', ' + str('bfY') + '},');
		l.push('    dad = {' + str('dadX') + ', ' + str('dadY') + '},');
		l.push('    gf = {' + str('gfX') + ', ' + str('gfY') + '}');
		l.push('}');
		l.push('');
		l.push('function onCreatePost()');
		l.push("    setProperty('defaultCamZoom', zoom)");
		l.push("    setProperty('camGame.zoom', zoom)");
		l.push("    setProperty('camHUD.zoom', hudZoom)");
		l.push("    setProperty('cameraSpeed', speed)");
		l.push('end');
		l.push('');
		l.push('function onMoveCamera(focus)');
		l.push('    local o = offsets[focus]');
		l.push('    if o == nil then return end');
		l.push("    setProperty('camFollow.x', getProperty('camFollow.x') + o[1])");
		l.push("    setProperty('camFollow.y', getProperty('camFollow.y') + o[2])");
		l.push('end');
		l.push('');
		l.push('function shakeCamera()');
		l.push("    cameraShake('camGame', shakeIntensity, shakeDuration)");
		l.push('end');
		saveText('camera.lua', l.join('\n'));
	}
}
