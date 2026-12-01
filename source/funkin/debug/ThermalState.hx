package debug;

enum abstract ThermalState(Int) from Int to Int
{
	var UNKNOWN = -1;
	var NONE = 0;
	var LIGHT = 1;
	var MODERATE = 2;
	var SEVERE = 3;
	var CRITICAL = 4;
	var EMERGENCY = 5;
	var SHUTDOWN = 6;

	@:op(A < B) static inline function lt(a:ThermalState, b:ThermalState):Bool
		return (a : Int) < (b : Int);

	@:op(A <= B) static inline function lte(a:ThermalState, b:ThermalState):Bool
		return (a : Int) <= (b : Int);

	@:op(A > B) static inline function gt(a:ThermalState, b:ThermalState):Bool
		return (a : Int) > (b : Int);

	@:op(A >= B) static inline function gte(a:ThermalState, b:ThermalState):Bool
		return (a : Int) >= (b : Int);

	public function label():String
	{
		return switch (this)
		{
			case 0: 'NONE';
			case 1: 'LIGHT';
			case 2: 'MODERATE';
			case 3: 'SEVERE';
			case 4: 'CRITICAL';
			case 5: 'EMERGENCY';
			case 6: 'SHUTDOWN';
			default: 'N/A';
		}
	}

	public inline function isThrottling():Bool
	{
		return this >= 2;
	}
}
