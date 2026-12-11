package backend.nx;

#if SWITCH_BUILD
import backend.ClientPrefs;
import backend.Controls;
import backend.MobileControls;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;

import haxe.Timer;

import lime.ui.Gamepad as LimeGamepad;

import openfl.events.KeyboardEvent;

import states.DataSelectState;
import states.PlayState;
#end

class SwitchInput
{
	#if SWITCH_BUILD
	public static var attached(default, null):Bool = false;
	public static var defaultsInstalled(default, null):Bool = false;
	public static var mirrorStates:Array<Class<Dynamic>> = [DataSelectState];
	public static var keyEvents(default, null):Int = 0;
	public static var lastKey(default, null):Int = -1;
	public static var inputSeen(default, null):Bool = false;
	public static var silentSeconds(default, null):Float = 0;
	public static var sdlFallback(default, null):Bool = false;

	static inline var PAD_REFRESH_TICKS:Int = 30;
	static inline var MISMATCH_TICKS:Int = 180;

	static final REPEAT_ACTIONS:Array<String> = ['ui_up', 'ui_down', 'ui_left', 'ui_right'];

	static final STICK_KEYS:Map<String, FlxGamepadInputID> = [
		'ui_up' => FlxGamepadInputID.LEFT_STICK_DIGITAL_UP,
		'ui_down' => FlxGamepadInputID.LEFT_STICK_DIGITAL_DOWN,
		'ui_left' => FlxGamepadInputID.LEFT_STICK_DIGITAL_LEFT,
		'ui_right' => FlxGamepadInputID.LEFT_STICK_DIGITAL_RIGHT
	];

	static final NOTE_STICK_KEYS:Map<String, FlxGamepadInputID> = [
		'note_up' => FlxGamepadInputID.LEFT_STICK_DIGITAL_UP,
		'note_down' => FlxGamepadInputID.LEFT_STICK_DIGITAL_DOWN,
		'note_left' => FlxGamepadInputID.LEFT_STICK_DIGITAL_LEFT,
		'note_right' => FlxGamepadInputID.LEFT_STICK_DIGITAL_RIGHT
	];

	static final STOCK_NOTE_BINDS:Map<String, Array<FlxGamepadInputID>> = [
		'note_up' => [FlxGamepadInputID.DPAD_UP, FlxGamepadInputID.Y],
		'note_left' => [FlxGamepadInputID.DPAD_LEFT, FlxGamepadInputID.X],
		'note_down' => [FlxGamepadInputID.DPAD_DOWN, FlxGamepadInputID.A],
		'note_right' => [FlxGamepadInputID.DPAD_RIGHT, FlxGamepadInputID.B]
	];

	static final SWITCH_NOTE_BINDS:Map<String, Array<FlxGamepadInputID>> = [
		'note_up' => [FlxGamepadInputID.DPAD_UP, FlxGamepadInputID.X],
		'note_left' => [FlxGamepadInputID.DPAD_LEFT, FlxGamepadInputID.Y],
		'note_down' => [FlxGamepadInputID.DPAD_DOWN, FlxGamepadInputID.B],
		'note_right' => [FlxGamepadInputID.DPAD_RIGHT, FlxGamepadInputID.A]
	];

	static var heldSince:Map<String, Float> = new Map();
	static var nextPulse:Map<String, Float> = new Map();
	static var pulses:Map<String, Bool> = new Map();
	static var padLossPending:Bool = false;
	static var padLossAt:Float = 0;
	static var tick:Int = 0;
	static var stickNow:Array<Bool> = [false, false, false, false];
	static var stickPrev:Array<Bool> = [false, false, false, false];
	static var mismatchLogged:Bool = false;
	static var hidWasConnected:Bool = false;

	public static function attach():Void
	{
		if (attached || FlxG.signals == null || FlxG.gamepads == null)
			return;

		attached = true;
		var hidOk:Bool = SwitchConfig.data.inputBackend != 'sdl' && SwitchHid.init();
		installDefaults();
		tunePads();
		SwitchPads.refresh();
		FlxG.signals.preUpdate.add(update);
		FlxG.gamepads.deviceConnected.add(onConnected);
		FlxG.gamepads.deviceDisconnected.add(onDisconnected);
		if (FlxG.stage != null)
			FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		SwitchLog.breadcrumb('input attached, backend ' + backendName() + ', hid ' + (hidOk ? 'ready' : 'unavailable') + ', pads ' + connectedPads() + ', lime pads '
			+ limePads() + ', ' + describePad());
	}

	public static function hidActive():Bool
		return SwitchHid.ready && !sdlFallback && SwitchConfig.data.inputBackend != 'sdl';

	public static function backendName():String
	{
		if (!hidActive())
			return 'sdl';
		return SwitchConfig.data.inputBackend == 'both' ? 'hid+sdl' : 'hid';
	}

	public static function describePad():String
		return 'pad "' + SwitchPads.padName + '" single ' + SwitchPads.single + ' pro ' + SwitchPads.pro;

	public static function limePads():Int
	{
		var count:Int = 0;
		try
		{
			for (_ in LimeGamepad.devices)
				count++;
		}
		catch (e:Dynamic) {}
		return count;
	}

	public static function translate(id:FlxGamepadInputID):FlxGamepadInputID
	{
		var cfg = SwitchConfig.data;
		var ab:Bool = cfg.swapFaceButtons || cfg.swapAB;
		var xy:Bool = cfg.swapFaceButtons || cfg.swapXY;

		if (ab && id == FlxGamepadInputID.A)
			return FlxGamepadInputID.B;
		if (ab && id == FlxGamepadInputID.B)
			return FlxGamepadInputID.A;
		if (xy && id == FlxGamepadInputID.X)
			return FlxGamepadInputID.Y;
		if (xy && id == FlxGamepadInputID.Y)
			return FlxGamepadInputID.X;
		return id;
	}

	public static function check(key:FlxGamepadInputID, state:Int):Bool
		return rawCheck(translate(key), state);

	public static function rawCheck(id:FlxGamepadInputID, state:Int):Bool
	{
		var stick:Int = stickIndex(id);
		if (stick >= 0 && stickTest(stick, state))
			return true;

		var hid:Bool = hidActive();
		if (hid && SwitchHid.check(id, state))
			return true;
		if (hid && SwitchConfig.data.inputBackend != 'both')
			return false;

		if (FlxG.gamepads == null)
			return false;
		if (test(id, state))
			return true;
		if (id == FlxGamepadInputID.LEFT_TRIGGER)
			return test(FlxGamepadInputID.LEFT_TRIGGER_BUTTON, state);
		if (id == FlxGamepadInputID.RIGHT_TRIGGER)
			return test(FlxGamepadInputID.RIGHT_TRIGGER_BUTTON, state);
		return false;
	}

	public static function gamepadKeys(action:String, binds:Array<FlxGamepadInputID>):Array<FlxGamepadInputID>
	{
		var stick:Null<FlxGamepadInputID> = null;
		if (SwitchConfig.data.stickAsDpad)
			stick = STICK_KEYS.get(action);
		if (stick == null && SwitchPads.single)
			stick = NOTE_STICK_KEYS.get(action);
		if (stick == null || binds.indexOf(stick) >= 0)
			return binds;

		var list:Array<FlxGamepadInputID> = binds.copy();
		list.push(stick);
		return list;
	}

	public static function pulse(action:String):Bool
		return SwitchConfig.data.menuRepeat && pulses.get(action) == true;

	public static function connectedPads():Int
	{
		var count:Int = FlxG.gamepads == null ? 0 : FlxG.gamepads.numActiveGamepads;
		if (count < 1 && hidActive() && SwitchHid.connected)
			count = 1;
		return count;
	}

	static inline function test(id:FlxGamepadInputID, state:Int):Bool
	{
		return switch (state)
		{
			case 0: FlxG.gamepads.anyPressed(id);
			case 1: FlxG.gamepads.anyJustPressed(id);
			default: FlxG.gamepads.anyJustReleased(id);
		};
	}

	static function stickIndex(id:FlxGamepadInputID):Int
	{
		if (id == FlxGamepadInputID.LEFT_STICK_DIGITAL_UP)
			return 0;
		if (id == FlxGamepadInputID.LEFT_STICK_DIGITAL_DOWN)
			return 1;
		if (id == FlxGamepadInputID.LEFT_STICK_DIGITAL_LEFT)
			return 2;
		if (id == FlxGamepadInputID.LEFT_STICK_DIGITAL_RIGHT)
			return 3;
		return -1;
	}

	static function stickTest(index:Int, state:Int):Bool
	{
		var now:Bool = stickNow[index];
		var before:Bool = stickPrev[index];
		return switch (state)
		{
			case 0: now;
			case 1: now && !before;
			default: !now && before;
		};
	}

	static function pollSticks():Void
	{
		for (i in 0...4)
			stickPrev[i] = stickNow[i];

		var x:Float = 0;
		var y:Float = 0;
		var hid:Bool = hidActive();

		if (hid)
		{
			x = SwitchHid.navX;
			y = -SwitchHid.navY;
		}

		if ((!hid || SwitchConfig.data.inputBackend == 'both') && FlxG.gamepads != null)
		{
			var pads:Array<FlxGamepad> = [FlxG.gamepads.firstActive, FlxG.gamepads.lastActive];
			for (pad in pads)
			{
				if (pad == null || pad.analog == null)
					continue;
				var px:Float = pad.analog.value.LEFT_STICK_X;
				var py:Float = pad.analog.value.LEFT_STICK_Y;
				if (Math.abs(px) > Math.abs(x))
					x = px;
				if (Math.abs(py) > Math.abs(y))
					y = py;
			}
		}

		var limit:Float = SwitchConfig.data.stickDeadzone;
		stickNow[0] = y < -limit;
		stickNow[1] = y > limit;
		stickNow[2] = x < -limit;
		stickNow[3] = x > limit;
	}

	static function flixelInput():Bool
	{
		if (FlxG.gamepads == null || FlxG.gamepads.numActiveGamepads < 1)
			return false;
		return FlxG.gamepads.anyPressed(FlxGamepadInputID.ANY);
	}

	static function padInput():Bool
	{
		if (hidActive() && SwitchHid.anyInput)
			return true;
		if (FlxG.gamepads == null || FlxG.gamepads.numActiveGamepads < 1)
			return false;
		if (stickNow[0] || stickNow[1] || stickNow[2] || stickNow[3])
			return true;
		return flixelInput();
	}

	static function trackActivity():Void
	{
		if (inputSeen)
			return;

		if (keyEvents > 0 || padInput())
		{
			inputSeen = true;
			SwitchLog.info('first input detected, backend ' + backendName() + ', keys ' + keyEvents + ', pads ' + connectedPads() + ', lime pads ' + limePads());
			return;
		}

		silentSeconds += FlxG.elapsed;

		if (!mismatchLogged && tick > MISMATCH_TICKS && connectedPads() == 0 && limePads() > 0)
		{
			mismatchLogged = true;
			SwitchLog.warn('lime reports ' + limePads() + ' pads but flixel has none');
		}
	}

	static function checkFallback():Void
	{
		if (sdlFallback || !SwitchHid.ready || SwitchHid.everInput || SwitchConfig.data.inputBackend != 'auto')
			return;

		if (flixelInput())
		{
			sdlFallback = true;
			SwitchPads.refresh();
			SwitchLog.warn('hid reported nothing while the sdl pad has input, falling back to sdl');
		}
	}

	static function trackHid(now:Float):Void
	{
		if (!SwitchHid.ready)
			return;

		var present:Bool = SwitchHid.connected;

		if (present && !hidWasConnected)
		{
			padLossPending = false;
			SwitchPads.refresh();
			SwitchLog.info('hid controller present: ' + SwitchHid.styleName() + ', ' + describePad());
		}
		else if (!present && hidWasConnected && hidActive())
		{
			padLossPending = true;
			padLossAt = now;
			SwitchPads.refresh();
			SwitchLog.info('hid controller gone');
		}

		hidWasConnected = present;
	}

	static function onKeyDown(e:KeyboardEvent):Void
	{
		keyEvents++;
		lastKey = Std.int(e.keyCode);
	}

	static function sameKeys(a:Array<FlxGamepadInputID>, b:Array<FlxGamepadInputID>):Bool
	{
		if (a.length != b.length)
			return false;
		for (i in 0...a.length)
			if (a[i] != b[i])
				return false;
		return true;
	}

	static function installDefaults():Void
	{
		if (defaultsInstalled)
			return;
		defaultsInstalled = true;

		var binds:Map<String, Array<FlxGamepadInputID>> = ClientPrefs.gamepadBinds;
		for (action => preset in SWITCH_NOTE_BINDS)
		{
			var current:Array<FlxGamepadInputID> = binds.get(action);
			var stock:Array<FlxGamepadInputID> = STOCK_NOTE_BINDS.get(action);
			if (current == null || (stock != null && sameKeys(current, stock)))
				binds.set(action, preset.copy());
			if (ClientPrefs.defaultButtons != null)
				ClientPrefs.defaultButtons.set(action, preset.copy());
		}
	}

	static function tunePads():Void
	{
		tune(FlxG.gamepads.firstActive);
		tune(FlxG.gamepads.lastActive);
	}

	static function tune(pad:FlxGamepad):Void
	{
		if (pad == null)
			return;
		try
		{
			Reflect.setField(pad, 'deadZone', SwitchConfig.data.stickDeadzone);
		}
		catch (e:Dynamic) {}
	}

	static function onConnected(pad:FlxGamepad):Void
	{
		tune(pad);
		padLossPending = false;
		SwitchPads.refresh();
		SwitchLog.info('controller connected, active pads ' + FlxG.gamepads.numActiveGamepads + ', lime pads ' + limePads() + ', ' + describePad());
	}

	static function onDisconnected(pad:FlxGamepad):Void
	{
		if (hidActive())
			return;
		padLossPending = true;
		padLossAt = Timer.stamp();
		SwitchPads.refresh();
		SwitchLog.info('controller disconnected');
	}

	static function update():Void
	{
		var controls:Controls = Controls.instance;
		if (controls == null)
			return;

		var now:Float = Timer.stamp();

		SwitchHid.update();
		checkFallback();
		trackHid(now);

		tick++;
		if (tick % PAD_REFRESH_TICKS == 0)
			SwitchPads.refresh();

		pollSticks();
		trackActivity();
		SwitchInputDebug.update();
		updatePulses(controls, now);
		mirrorMobile(controls);

		if (padLossPending)
			resolvePadLoss(now);
	}

	static function updatePulses(controls:Controls, now:Float):Void
	{
		var cfg = SwitchConfig.data;

		for (action in REPEAT_ACTIONS)
		{
			pulses.set(action, false);

			if (!cfg.menuRepeat || !controls.pressed(action))
			{
				heldSince.remove(action);
				continue;
			}

			if (!heldSince.exists(action))
			{
				heldSince.set(action, now);
				nextPulse.set(action, now + cfg.menuRepeatDelay);
				continue;
			}

			if (now >= nextPulse.get(action))
			{
				nextPulse.set(action, now + cfg.menuRepeatRate);
				pulses.set(action, true);
			}
		}
	}

	static function mirrors(state:Dynamic):Bool
	{
		if (state == null)
			return false;
		for (type in mirrorStates)
			if (Std.isOfType(state, type))
				return true;
		return false;
	}

	static function mirrorMobile(controls:Controls):Void
	{
		var on:Bool = SwitchConfig.data.mirrorMobileCodes && mirrors(FlxG.state);

		MobileControls.upPressed = on && controls.pressed('ui_up');
		MobileControls.downPressed = on && controls.pressed('ui_down');
		MobileControls.leftPressed = on && controls.pressed('ui_left');
		MobileControls.rightPressed = on && controls.pressed('ui_right');
		MobileControls.aPressed = on && controls.pressed('accept');
		MobileControls.bPressed = on && controls.pressed('back');

		MobileControls.upJustPressed = on && controls.justPressedRaw('ui_up');
		MobileControls.downJustPressed = on && controls.justPressedRaw('ui_down');
		MobileControls.leftJustPressed = on && controls.justPressedRaw('ui_left');
		MobileControls.rightJustPressed = on && controls.justPressedRaw('ui_right');
		MobileControls.aJustPressed = on && controls.justPressedRaw('accept');
		MobileControls.bJustPressed = on && controls.justPressedRaw('back');
	}

	static function resolvePadLoss(now:Float):Void
	{
		if (connectedPads() > 0)
		{
			padLossPending = false;
			return;
		}

		var cfg = SwitchConfig.data;
		var grace:Float = SwitchRuntime.likelyEmulator ? cfg.padLossGraceEmulator : cfg.padLossGrace;
		if (now - padLossAt < grace)
			return;

		padLossPending = false;

		if (!cfg.pauseOnDisconnect)
			return;

		SwitchLog.warn('all controllers disconnected');
		pauseGameplay();
	}

	static function pauseGameplay():Void
	{
		if (!Std.isOfType(FlxG.state, PlayState))
			return;

		var play:Dynamic = PlayState.instance;
		if (play == null || Reflect.field(play, 'paused') == true)
			return;

		var open:Dynamic = Reflect.field(play, 'openPauseMenu');
		if (open != null)
			Reflect.callMethod(play, open, []);
	}
	#end
}
