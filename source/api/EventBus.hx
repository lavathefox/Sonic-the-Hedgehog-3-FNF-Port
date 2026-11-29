package api;

typedef EventListener =
{
	var handler:Dynamic->Void;
	var once:Bool;
}

class EventBus
{
	static var listeners:Map<String, Array<EventListener>> = new Map();

	public static function on(event:String, handler:Dynamic->Void):Void
	{
		add(event, handler, false);
	}

	public static function once(event:String, handler:Dynamic->Void):Void
	{
		add(event, handler, true);
	}

	public static function off(event:String, handler:Dynamic->Void):Bool
	{
		var list:Array<EventListener> = listeners.get(event);
		if (list == null || handler == null)
			return false;

		for (l in list)
		{
			if (Reflect.compareMethods(l.handler, handler))
			{
				list.remove(l);
				if (list.length == 0)
					listeners.remove(event);
				return true;
			}
		}
		return false;
	}

	public static function emit(event:String, ?data:Dynamic):Int
	{
		var list:Array<EventListener> = listeners.get(event);
		if (list == null)
			return 0;

		var ran:Int = 0;
		for (l in list.copy())
		{
			if (l.once)
				list.remove(l);
			try
			{
				l.handler(data);
				ran++;
			}
			catch (e:Dynamic)
			{
				LogAPI.error('EventBus: listener for "' + event + '" failed -> ' + e);
			}
		}

		if (list.length == 0)
			listeners.remove(event);
		return ran;
	}

	public static function listenerCount(event:String):Int
	{
		var list:Array<EventListener> = listeners.get(event);
		return list == null ? 0 : list.length;
	}

	public static function events():Array<String>
	{
		var names:Array<String> = [for (name in listeners.keys()) name];
		names.sort(function(a:String, b:String):Int return a < b ? -1 : (a > b ? 1 : 0));
		return names;
	}

	public static function clear(?event:String):Void
	{
		if (event == null)
			listeners.clear();
		else
			listeners.remove(event);
	}

	static function add(event:String, handler:Dynamic->Void, once:Bool):Void
	{
		if (event == null || event.length == 0 || handler == null)
			return;

		var list:Array<EventListener> = listeners.get(event);
		if (list == null)
		{
			list = [];
			listeners.set(event, list);
		}
		list.push({handler: handler, once: once});
	}
}
