package psychlua;

#if html5
import js.Syntax;

class LuaVM
{
	public var lastError(default, null):String = "";

	var L:Dynamic;
	var fengari:Dynamic;
	var lua:Dynamic;
	var lauxlib:Dynamic;
	var lualib:Dynamic;
	var closed:Bool = false;

	public static function available():Bool
		return Syntax.code("typeof fengari !== 'undefined'");

	public function new()
	{
		if (!available()) throw "fengari-web.js was not loaded";
		fengari = Syntax.code("fengari");
		lua = fengari.lua;
		lauxlib = fengari.lauxlib;
		lualib = fengari.lualib;
		L = lauxlib.luaL_newstate();
		lualib.luaL_openlibs(L);
	}

	inline function ls(s:String):Dynamic
		return fengari.to_luastring(s);

	public function doString(code:String, chunk:String = "script"):Bool
	{
		if (closed) return false;
		lastError = "";
		var buf:Dynamic = ls(code);
		var st:Int = lauxlib.luaL_loadbuffer(L, buf, buf.length, ls("=" + chunk));
		if (st == 0) st = lua.lua_pcall(L, 0, 0, 0);
		if (st != 0)
		{
			lastError = Std.string(lua.lua_tojsstring(L, -1));
			lua.lua_pop(L, 1);
			trace('[LuaVM] ' + lastError);
			return false;
		}
		return true;
	}

	public function register(name:String, fn:Array<Dynamic>->Dynamic):Void
	{
		if (closed) return;
		lua.lua_pushcfunction(L, function(state:Dynamic):Int
		{
			var n:Int = lua.lua_gettop(state);
			var args:Array<Dynamic> = [for (i in 1...n + 1) read(i, 0)];
			var ret:Dynamic = null;
			try
			{
				ret = fn(args);
			}
			catch (e:Dynamic)
			{
				lua.lua_pushstring(state, ls(name + ": " + Std.string(e)));
				return lua.lua_error(state);
			}
			if (ret == null) return 0;
			push(ret, 0);
			return 1;
		});
		lua.lua_setglobal(L, ls(name));
	}

	public function call(name:String, ?args:Array<Dynamic>):Dynamic
	{
		if (closed) return null;
		lua.lua_getglobal(L, ls(name));
		if (lua.lua_type(L, -1) != 6)
		{
			lua.lua_pop(L, 1);
			return null;
		}
		var n:Int = 0;
		if (args != null)
			for (a in args)
			{
				push(a, 0);
				n++;
			}
		var st:Int = lua.lua_pcall(L, n, 1, 0);
		if (st != 0)
		{
			lastError = Std.string(lua.lua_tojsstring(L, -1));
			lua.lua_pop(L, 1);
			trace('[LuaVM] ' + name + ': ' + lastError);
			return null;
		}
		var r:Dynamic = read(-1, 0);
		lua.lua_pop(L, 1);
		return r;
	}

	public function setGlobal(name:String, v:Dynamic):Void
	{
		push(v, 0);
		lua.lua_setglobal(L, ls(name));
	}

	public function getGlobal(name:String):Dynamic
	{
		lua.lua_getglobal(L, ls(name));
		var r:Dynamic = read(-1, 0);
		lua.lua_pop(L, 1);
		return r;
	}

	public function close():Void
	{
		if (closed) return;
		closed = true;
		lua.lua_close(L);
	}

	function push(v:Dynamic, depth:Int):Void
	{
		if (v == null || depth > 8)
			lua.lua_pushnil(L);
		else if (Std.isOfType(v, Bool))
			lua.lua_pushboolean(L, v);
		else if (Std.isOfType(v, Int))
			lua.lua_pushinteger(L, v);
		else if (Std.isOfType(v, Float))
			lua.lua_pushnumber(L, v);
		else if (Std.isOfType(v, String))
			lua.lua_pushstring(L, ls(v));
		else if (Std.isOfType(v, Array))
		{
			var a:Array<Dynamic> = v;
			lua.lua_createtable(L, a.length, 0);
			for (i in 0...a.length)
			{
				push(a[i], depth + 1);
				lua.lua_rawseti(L, -2, i + 1);
			}
		}
		else
		{
			lua.lua_createtable(L, 0, 0);
			for (f in Reflect.fields(v))
			{
				push(Reflect.field(v, f), depth + 1);
				lua.lua_setfield(L, -2, ls(f));
			}
		}
	}

	function read(idx:Int, depth:Int):Dynamic
	{
		var t:Int = lua.lua_type(L, idx);
		switch (t)
		{
			case 1: return lua.lua_toboolean(L, idx);
			case 3: return lua.lua_tonumber(L, idx);
			case 4: return lua.lua_tojsstring(L, idx);
			case 5:
				if (depth > 8) return null;
				if (idx < 0) idx = lua.lua_gettop(L) + idx + 1;
				var arr:Array<Dynamic> = [];
				var obj:Dynamic = {};
				var count:Int = 0;
				var isArray:Bool = true;
				lua.lua_pushnil(L);
				while (lua.lua_next(L, idx) != 0)
				{
					var kt:Int = lua.lua_type(L, -2);
					var val:Dynamic = read(-1, depth + 1);
					count++;
					if (kt == 3)
					{
						var k:Float = lua.lua_tonumber(L, -2);
						arr[Std.int(k) - 1] = val;
						Reflect.setField(obj, Std.string(k), val);
					}
					else
					{
						isArray = false;
						Reflect.setField(obj, kt == 4 ? Std.string(lua.lua_tojsstring(L, -2)) : "?", val);
					}
					lua.lua_pop(L, 1);
				}
				return (isArray && count > 0 && arr.length == count) ? arr : obj;
			default: return null;
		}
	}
}
#end
