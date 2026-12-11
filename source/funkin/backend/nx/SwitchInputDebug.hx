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
		if (SwitchInput.rawCheck(FlxGamepadInputID.LEFT_SHOULDER, 0)
			&& SwitchInput.rawCheck(FlxGamepadInputID.RIGHT_SHOULDER, 0)
			&& SwitchInput.rawCheck(FlxGamepadInputID.BACK, 1))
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
			field.width = 600;
			field.height = 380;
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

	static function describe():String
	{
		var pad:FlxGamepad = FlxG.gamepads == null ? null : FlxG.gamepads.lastActive;
		var hid:Bool = SwitchInput.hidActive();
		var lines:Array<String> = [];

		lines.push('backend: ' + SwitchInput.backendName() + '   config: ' + SwitchConfig.data.inputBackend + '   fallback: ' + SwitchInput.sdlFallback);
		lines.push('hid: ' + (SwitchHid.ready ? SwitchHid.styleName() : 'unavailable') + '   raw: 0x' + SwitchHid.hex() + '   handheld: ' + SwitchHid.handheld);
		lines.push('sdl pads: ' + (FlxG.gamepads == null ? 0 : FlxG.gamepads.numActiveGamepads) + '   lime pads: ' + SwitchInput.limePads());
		lines.push('name: ' + SwitchPads.padName);
		lines.push('single joy-con: ' + SwitchPads.single + '   pro: ' + SwitchPads.pro);
		lines.push('emulator: ' + SwitchRuntime.likelyEmulator);
		lines.push('swap face: ' + SwitchConfig.data.swapFaceButtons + '   ab: ' + SwitchConfig.data.swapAB + '   xy: ' + SwitchConfig.data.swapXY);
		lines.push('stick as dpad: ' + SwitchConfig.data.stickAsDpad + '   key events: ' + SwitchInput.keyEvents + '   last key: ' + SwitchInput.lastKey);

		if (!SwitchInput.inputSeen)
		{
			lines.push('no input yet. Eden: Configure, Controls, Player 1');
			lines.push('Connected, Pro Controller, Device Keyboard, map every');
			lines.push('button, then press Apply and OK.');
		}

		if (SwitchInput.connectedPads() < 1)
		{
			lines.push('no controller');
			return lines.join('\n');
		}

		if (hid)
		{
			lines.push('stick: ' + round(SwitchHid.leftX) + ', ' + round(SwitchHid.leftY));
			lines.push('right stick: ' + round(SwitchHid.rightX) + ', ' + round(SwitchHid.rightY));
		}
		else if (pad != null)
		{
			lines.push('stick: ' + round(pad.analog.value.LEFT_STICK_X) + ', ' + round(pad.analog.value.LEFT_STICK_Y));
			lines.push('right stick: ' + round(pad.analog.value.RIGHT_STICK_X) + ', ' + round(pad.analog.value.RIGHT_STICK_Y));
			lines.push('triggers: ' + round(pad.analog.value.LEFT_TRIGGER) + ', ' + round(pad.analog.value.RIGHT_TRIGGER));
		}

		var held:Array<String> = [];
		for (button in BUTTONS)
			if (SwitchInput.rawCheck(button.id, 0))
				held.push(button.label);
		lines.push('pressed: ' + (held.length > 0 ? held.join(' ') : '-'));
		lines.push('close: L + R + MINUS');

		return lines.join('\n');
	}

	static inline function round(value:Float):Float
		return Math.round(value * 100) / 100;
	#end
}
