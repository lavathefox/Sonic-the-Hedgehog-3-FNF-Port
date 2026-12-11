package backend.nx;

#if SWITCH_BUILD
import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;

import openfl.text.TextField;
import openfl.text.TextFormat;
#end

class SwitchInputDebug
{
	#if SWITCH_BUILD
	public static var visible(default, null):Bool = false;

	static inline var SILENT_SECONDS:Float = 10;

	static var field:TextField;
	static var frame:Int = 0;
	static var manual:Bool = false;

	static final BUTTONS:Array<{id:FlxGamepadInputID, label:String}> = [
		{id: FlxGamepadInputID.A, label: 'A'},
		{id: FlxGamepadInputID.B, label: 'B'},
		{id: FlxGamepadInputID.X, label: 'X'},
		{id: FlxGamepadInputID.Y, label: 'Y'},
		{id: FlxGamepadInputID.DPAD_UP, label: 'UP'},
		{id: FlxGamepadInputID.DPAD_DOWN, label: 'DOWN'},
		{id: FlxGamepadInputID.DPAD_LEFT, label: 'LEFT'},
		{id: FlxGamepadInputID.DPAD_RIGHT, label: 'RIGHT'},
		{id: FlxGamepadInputID.LEFT_SHOULDER, label: 'L'},
		{id: FlxGamepadInputID.RIGHT_SHOULDER, label: 'R'},
		{id: FlxGamepadInputID.LEFT_TRIGGER, label: 'ZL'},
		{id: FlxGamepadInputID.RIGHT_TRIGGER, label: 'ZR'},
		{id: FlxGamepadInputID.START, label: 'PLUS'},
		{id: FlxGamepadInputID.BACK, label: 'MINUS'},
		{id: FlxGamepadInputID.LEFT_STICK_CLICK, label: 'LSTICK'},
		{id: FlxGamepadInputID.RIGHT_STICK_CLICK, label: 'RSTICK'}
	];

	public static function update():Void
	{
		if (FlxG.gamepads.anyPressed(FlxGamepadInputID.LEFT_SHOULDER)
			&& FlxG.gamepads.anyPressed(FlxGamepadInputID.RIGHT_SHOULDER)
			&& FlxG.gamepads.anyJustPressed(FlxGamepadInputID.BACK))
		{
			manual = true;
			if (visible)
				hide();
			else
				show();
		}
		else if (!manual)
		{
			var want:Bool = SwitchConfig.data.inputDebug || (!SwitchInput.inputSeen && SwitchInput.silentSeconds >= SILENT_SECONDS);
			if (want && !visible)
				show();
			else if (!want && visible)
				hide();
		}

		if (!visible)
			return;

		frame++;
		if (frame % 6 == 0)
			field.text = describe();
	}

	static function show():Void
	{
		if (field == null)
		{
			field = new TextField();
			field.defaultTextFormat = new TextFormat('_sans', 16, 0xFFFFFF);
			field.background = true;
			field.backgroundColor = 0x000000;
			field.selectable = false;
			field.mouseEnabled = false;
			field.multiline = true;
			field.width = 560;
			field.height = 320;
			field.x = 8;
			field.y = 8;
		}

		FlxG.game.addChild(field);
		visible = true;
		frame = 0;
		field.text = describe();
	}

	static function hide():Void
	{
		if (field != null && field.parent != null)
			field.parent.removeChild(field);
		visible = false;
	}

	static function isDown(pad:FlxGamepad, id:FlxGamepadInputID):Bool
	{
		var down:Bool = pad.anyPressed([id]);
		if (!down && id == FlxGamepadInputID.LEFT_TRIGGER)
			down = pad.anyPressed([FlxGamepadInputID.LEFT_TRIGGER_BUTTON]);
		if (!down && id == FlxGamepadInputID.RIGHT_TRIGGER)
			down = pad.anyPressed([FlxGamepadInputID.RIGHT_TRIGGER_BUTTON]);
		return down;
	}

	static function describe():String
	{
		var pad:FlxGamepad = FlxG.gamepads.lastActive;
		var lines:Array<String> = [];

		lines.push('pads: ' + FlxG.gamepads.numActiveGamepads + '   lime pads: ' + SwitchInput.limePads());
		lines.push('name: ' + SwitchPads.padName);
		lines.push('single joy-con: ' + SwitchPads.single + '   pro: ' + SwitchPads.pro);
		lines.push('emulator: ' + SwitchRuntime.likelyEmulator);
		lines.push('swap face: ' + SwitchConfig.data.swapFaceButtons + '   stick as dpad: ' + SwitchConfig.data.stickAsDpad);
		lines.push('key events: ' + SwitchInput.keyEvents + '   last key: ' + SwitchInput.lastKey);

		if (!SwitchInput.inputSeen)
		{
			lines.push('no input yet. Eden: Controls > Player 1');
			lines.push('connected, Pro Controller, device Keyboard');
		}

		if (pad == null)
		{
			lines.push('no controller');
			return lines.join('\n');
		}

		lines.push('stick: ' + round(pad.analog.value.LEFT_STICK_X) + ', ' + round(pad.analog.value.LEFT_STICK_Y));
		lines.push('right stick: ' + round(pad.analog.value.RIGHT_STICK_X) + ', ' + round(pad.analog.value.RIGHT_STICK_Y));
		lines.push('triggers: ' + round(pad.analog.value.LEFT_TRIGGER) + ', ' + round(pad.analog.value.RIGHT_TRIGGER));

		var held:Array<String> = [];
		for (button in BUTTONS)
			if (isDown(pad, button.id))
				held.push(button.label);
		lines.push('pressed: ' + (held.length > 0 ? held.join(' ') : '-'));
		lines.push('close: L + R + MINUS');

		return lines.join('\n');
	}

	static inline function round(value:Float):Float
		return Math.round(value * 100) / 100;
	#end
}
