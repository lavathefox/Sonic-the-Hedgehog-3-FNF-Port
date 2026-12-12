package stability;

class ObjectPool<T>
{
	public var maxSize:Int;
	public var created(default, null):Int = 0;
	public var reused(default, null):Int = 0;
	public var available(get, never):Int;

	var items:Array<T> = [];
	var factory:Void->T;
	var reset:Null<T->Void>;

	public function new(factory:Void->T, ?reset:T->Void, maxSize:Int = 64)
	{
		this.factory = factory;
		this.reset = reset;
		this.maxSize = maxSize;
	}

	public function get():T
	{
		if (items.length > 0)
		{
			reused++;

			var item:T = items.pop();

			if (reset != null)
				reset(item);

			return item;
		}

		created++;
		return factory();
	}

	public function put(item:T):Bool
	{
		if (item == null || items.length >= maxSize || items.indexOf(item) != -1)
			return false;

		items.push(item);
		return true;
	}

	public function prewarm(count:Int):Void
	{
		while (items.length < count && items.length < maxSize)
		{
			created++;
			items.push(factory());
		}
	}

	public function clear():Void
	{
		items.resize(0);
	}

	function get_available():Int
	{
		return items.length;
	}
}
