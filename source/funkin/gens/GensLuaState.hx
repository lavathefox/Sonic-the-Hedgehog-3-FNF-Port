package gens;

#if LUA_ALLOWED
import llua.Lua;
import llua.LuaL;
import llua.State;
import psychlua.FunkinLua;

class GensLuaState
{
	static var CHUNK:String = '
local G = _G
local type, pairs, tostring, tonumber, next = type, pairs, tostring, tonumber, next
local concat, format, sub, find = table.concat, string.format, string.sub, string.find
local getup = debug and debug.getupvalue
local setup = debug and debug.setupvalue
local LIMIT, DEPTH = 20000, 32
local builtin = {}

local function plain(v)
	local t = type(v)
	return t == "number" or t == "string" or t == "boolean" or t == "table"
end

local function key_ok(k)
	local t = type(k)
	return t == "number" or t == "string" or t == "boolean"
end

local function dump()
	local out, ids, count, total = {}, {}, 0, 0

	local function write(s) out[#out + 1] = s end

	local function value(v, depth)
		total = total + 1
		if total > LIMIT or depth > DEPTH then error("state too large") end
		local t = type(v)
		if t == "boolean" then
			write(v and "T" or "F")
		elseif t == "number" then
			write("N" .. format("%.17g", v) .. ";")
		elseif t == "string" then
			write("S" .. #v .. ":" .. v)
		elseif ids[v] then
			write("R" .. ids[v] .. ";")
		else
			count = count + 1
			ids[v] = count
			write("{" .. count .. ";")
			for k, item in next, v do
				if key_ok(k) and plain(item) and item ~= G then
					value(k, depth + 1)
					value(item, depth + 1)
				end
			end
			write("}")
		end
	end

	local seen = {}

	local function walk(fn, path)
		if not getup or seen[fn] or #path > 8 then return end
		seen[fn] = true
		local i = 1
		while true do
			local name, v = getup(fn, i)
			if not name then break end
			if name ~= "" and name ~= "_ENV" and v ~= G then
				if type(v) == "function" then
					local deeper = {}
					for n = 1, #path do deeper[n] = path[n] end
					deeper[#deeper + 1] = name
					walk(v, deeper)
				elseif plain(v) or v == nil then
					write("U")
					value(path, 0)
					value(name, 0)
					if v == nil then write("Z") else value(v, 0) end
				end
			end
			i = i + 1
		end
	end

	for k, v in next, G do
		if type(k) == "string" and not builtin[k] then
			if plain(v) and v ~= G then
				write("G")
				value(k, 0)
				value(v, 0)
			elseif type(v) == "function" then
				walk(v, { k })
			end
		end
	end

	return concat(out)
end

local function parse(text)
	local pos, tables = 1, {}

	local function upto(mark)
		local at = find(text, mark, pos, true)
		local s = sub(text, pos, at - 1)
		pos = at + 1
		return s
	end

	local function value()
		local tag = sub(text, pos, pos)
		pos = pos + 1
		if tag == "T" then return true end
		if tag == "F" then return false end
		if tag == "Z" then return nil end
		if tag == "N" then
			local s = upto(";")
			if s == "inf" then return 1 / 0 end
			if s == "-inf" then return -1 / 0 end
			return tonumber(s) or 0
		end
		if tag == "S" then
			local n = tonumber(upto(":"))
			local s = sub(text, pos, pos + n - 1)
			pos = pos + n
			return s
		end
		if tag == "R" then return tables[tonumber(upto(";"))] end
		local t = {}
		tables[tonumber(upto(";"))] = t
		while sub(text, pos, pos) ~= "}" do
			local k = value()
			local v = value()
			if k ~= nil then t[k] = v end
		end
		pos = pos + 1
		return t
	end

	local records = {}
	while pos <= #text do
		local kind = sub(text, pos, pos)
		pos = pos + 1
		if kind == "G" then
			local name = value()
			records[#records + 1] = { name = name, v = value() }
		else
			local path = value()
			local name = value()
			records[#records + 1] = { path = path, name = name, v = value() }
		end
	end
	return records
end

local function load_state(text)
	local records = parse(text)
	local done, claimed = {}, {}

	local function merge(old, new)
		if type(new) ~= "table" then return new end
		if done[new] then return done[new] end
		local target = (type(old) == "table" and not claimed[old]) and old or new
		done[new] = target
		claimed[target] = true
		if target ~= new then
			local gone = {}
			for k, v in next, target do
				if new[k] == nil and key_ok(k) and plain(v) and v ~= G then gone[#gone + 1] = k end
			end
			for i = 1, #gone do target[gone[i]] = nil end
		end
		local keys = {}
		for k in next, new do keys[#keys + 1] = k end
		for i = 1, #keys do
			local k = keys[i]
			target[k] = merge(target[k], new[k])
		end
		return target
	end

	local function upvalue(fn, name)
		local i = 1
		while true do
			local n, v = getup(fn, i)
			if not n then return nil end
			if n == name then return i, v end
			i = i + 1
		end
	end

	local saved = {}
	for i = 1, #records do
		if not records[i].path then saved[records[i].name] = true end
	end

	local gone = {}
	for k, v in next, G do
		if type(k) == "string" and not builtin[k] and not saved[k] and plain(v) and v ~= G then gone[#gone + 1] = k end
	end
	for i = 1, #gone do G[gone[i]] = nil end

	for i = 1, #records do
		local r = records[i]
		if not r.path then
			G[r.name] = merge(G[r.name], r.v)
		elseif getup then
			local fn = G[r.path[1]]
			for n = 2, #r.path do
				if type(fn) ~= "function" then break end
				local _, v = upvalue(fn, r.path[n])
				fn = v
			end
			if type(fn) == "function" then
				local index, old = upvalue(fn, r.name)
				if index then setup(fn, index, merge(old, r.v)) end
			end
		end
	end
end

G.__gensDump = dump
G.__gensLoad = load_state
for k in next, G do builtin[k] = true end
';

	public static function install(lua:State):Void
	{
		if (LuaL.dostring(lua, CHUNK) != 0) Lua.pop(lua, 1);
	}

	public static function dump(script:FunkinLua):String
	{
		var lua = script.lua;
		Lua.getglobal(lua, "__gensDump");
		var status = Lua.pcall(lua, 0, 1, 0);
		var result:String = status == 0 ? Lua.tostring(lua, -1) : null;
		Lua.pop(lua, 1);
		return result;
	}

	public static function load(script:FunkinLua, data:String):Void
	{
		var lua = script.lua;
		Lua.getglobal(lua, "__gensLoad");
		Lua.pushstring(lua, data);
		if (Lua.pcall(lua, 1, 0, 0) != 0) Lua.pop(lua, 1);
	}
}
#end
