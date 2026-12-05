package states.editors.sonic;

enum CLExpr
{
	ENil;
	ETrue;
	EFalse;
	ENum(v:Float);
	EStr(s:String);
	EName(n:String);
	EIndex(o:CLExpr, k:CLExpr);
	ECall(f:CLExpr, args:Array<CLExpr>);
	EMethod(o:CLExpr, name:String, args:Array<CLExpr>);
	EFunc(params:Array<String>, body:Array<CLStmt>);
	EBin(op:String, a:CLExpr, b:CLExpr);
	EUn(op:String, a:CLExpr);
	ETable(pos:Array<CLExpr>, keys:Array<CLExpr>, vals:Array<CLExpr>);
	EParen(e:CLExpr);
}

enum CLStmt
{
	SLocal(names:Array<String>, exprs:Array<CLExpr>);
	SAssign(targets:Array<CLExpr>, exprs:Array<CLExpr>);
	SCall(e:CLExpr);
	SIf(conds:Array<CLExpr>, blocks:Array<Array<CLStmt>>, els:Array<CLStmt>);
	SWhile(c:CLExpr, body:Array<CLStmt>);
	SRepeat(body:Array<CLStmt>, c:CLExpr);
	SNumFor(v:String, a:CLExpr, b:CLExpr, step:CLExpr, body:Array<CLStmt>);
	SGenFor(names:Array<String>, exprs:Array<CLExpr>, body:Array<CLStmt>);
	SReturn(exprs:Array<CLExpr>);
	SBreak;
	SLocalFunc(name:String, params:Array<String>, body:Array<CLStmt>);
	SFunc(target:CLExpr, params:Array<String>, body:Array<CLStmt>);
	SDo(body:Array<CLStmt>);
}

class CLTok
{
	public var kind:Int;
	public var s:String;
	public var n:Float;
	public var line:Int;

	public function new(kind:Int, s:String, n:Float, line:Int)
	{
		this.kind = kind;
		this.s = s;
		this.n = n;
		this.line = line;
	}
}

class CLScope
{
	public var vars:Map<String, Dynamic> = new Map();
	public var parent:CLScope;

	public function new(?parent:CLScope)
	{
		this.parent = parent;
	}
}

class CLFunc
{
	public var params:Array<String>;
	public var body:Array<CLStmt>;
	public var scope:CLScope;

	public function new(params:Array<String>, body:Array<CLStmt>, scope:CLScope)
	{
		this.params = params;
		this.body = body;
		this.scope = scope;
	}
}

class CLTable
{
	public var ints:Map<Int, Dynamic> = new Map();
	public var strs:Map<String, Dynamic> = new Map();
	public var skeys:Array<String> = [];
	public var len:Int = 0;

	public function new() {}

	public function get(k:Dynamic):Dynamic
	{
		if (k == null) return null;
		if (Std.isOfType(k, Float))
		{
			var f:Float = k;
			if (f == Math.floor(f) && Math.abs(f) < 1e9) return ints.get(Std.int(f));
			return strs.get('\u0001' + f);
		}
		if (Std.isOfType(k, String))
		{
			var s:String = k;
			return strs.get(s);
		}
		return strs.get('\u0002' + Std.string(k));
	}

	public function set(k:Dynamic, v:Dynamic):Void
	{
		if (k == null) throw 'table index is nil';
		if (Std.isOfType(k, Float))
		{
			var f:Float = k;
			if (f == Math.floor(f) && Math.abs(f) < 1e9)
			{
				var i:Int = Std.int(f);
				if (v == null)
				{
					ints.remove(i);
					if (i >= 1 && i <= len) len = i - 1;
				}
				else
				{
					ints.set(i, v);
					if (i == len + 1)
					{
						len = i;
						while (ints.exists(len + 1))
							len++;
					}
				}
				return;
			}
			setStr('\u0001' + f, v);
			return;
		}
		if (Std.isOfType(k, String))
		{
			var s:String = k;
			setStr(s, v);
			return;
		}
		setStr('\u0002' + Std.string(k), v);
	}

	function setStr(k:String, v:Dynamic):Void
	{
		if (v == null)
		{
			if (strs.exists(k))
			{
				strs.remove(k);
				skeys.remove(k);
			}
		}
		else
		{
			if (!strs.exists(k)) skeys.push(k);
			strs.set(k, v);
		}
	}

	public function keyList():Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		var ik:Array<Int> = [for (k in ints.keys()) k];
		ik.sort(function(a:Int, b:Int):Int return a - b);
		for (k in ik)
			out.push(k);
		for (k in skeys)
		{
			if (k.charAt(0) == '\u0001') out.push(Std.parseFloat(k.substr(1)));
			else if (k.charAt(0) == '\u0002') out.push(k.substr(1) == 'true');
			else out.push(k);
		}
		return out;
	}
}

class CLParser
{
	static final KEYWORDS:Array<String> = [
		'and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in', 'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true',
		'until', 'while'
	];

	var toks:Array<CLTok>;
	var p:Int = 0;

	function new(toks:Array<CLTok>)
	{
		this.toks = toks;
	}

	static inline function isDigit(c:String):Bool
		return c.length == 1 && c >= '0' && c <= '9';

	static inline function isHex(c:String):Bool
		return isDigit(c) || (c.length == 1 && ((c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')));

	static inline function isNameStart(c:String):Bool
		return c.length == 1 && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_');

	static inline function isNameChar(c:String):Bool
		return isNameStart(c) || isDigit(c);

	static function longLevel(s:String, i:Int):Int
	{
		if (s.charAt(i) != '[') return -1;
		var j:Int = i + 1;
		var lvl:Int = 0;
		while (s.charAt(j) == '=')
		{
			lvl++;
			j++;
		}
		return s.charAt(j) == '[' ? lvl : -1;
	}

	public static function parse(src:String):Array<CLStmt>
	{
		var ps:CLParser = new CLParser(lex(src));
		var body:Array<CLStmt> = ps.block();
		if (ps.cur().kind != 0) ps.fail('unexpected symbol');
		return body;
	}

	public static function lex(src:String):Array<CLTok>
	{
		var out:Array<CLTok> = [];
		var i:Int = 0;
		var line:Int = 1;
		var n:Int = src.length;
		while (i < n)
		{
			var c:String = src.charAt(i);
			if (c == '\n')
			{
				line++;
				i++;
				continue;
			}
			if (c == ' ' || c == '\t' || c == '\r')
			{
				i++;
				continue;
			}
			if (c == '-' && src.charAt(i + 1) == '-')
			{
				i += 2;
				var lvl:Int = longLevel(src, i);
				if (lvl >= 0)
				{
					var close:String = ']' + StringTools.lpad('', '=', lvl) + ']';
					var e:Int = src.indexOf(close, i);
					var stop:Int = e < 0 ? n : e + close.length;
					for (j in i...stop)
						if (src.charAt(j) == '\n') line++;
					i = stop;
				}
				else
				{
					while (i < n && src.charAt(i) != '\n')
						i++;
				}
				continue;
			}
			if (c == '[')
			{
				var lv:Int = longLevel(src, i);
				if (lv >= 0)
				{
					var cl:String = ']' + StringTools.lpad('', '=', lv) + ']';
					var st:Int = i + lv + 2;
					if (src.charAt(st) == '\r') st++;
					if (src.charAt(st) == '\n')
					{
						st++;
						line++;
					}
					var en:Int = src.indexOf(cl, st);
					if (en < 0) throw 'unfinished long string';
					var text:String = src.substring(st, en);
					for (j in 0...text.length)
						if (text.charAt(j) == '\n') line++;
					out.push(new CLTok(3, text, 0, line));
					i = en + cl.length;
					continue;
				}
			}
			if (c == '"' || c == "'")
			{
				var sb:StringBuf = new StringBuf();
				i++;
				while (i < n && src.charAt(i) != c)
				{
					var ch:String = src.charAt(i);
					if (ch == '\\')
					{
						i++;
						var esc:String = src.charAt(i);
						if (esc == 'n') sb.add('\n');
						else if (esc == 't') sb.add('\t');
						else if (esc == 'r') sb.add('\r');
						else sb.add(esc);
					}
					else
					{
						if (ch == '\n') line++;
						sb.add(ch);
					}
					i++;
				}
				i++;
				out.push(new CLTok(3, sb.toString(), 0, line));
				continue;
			}
			if (isDigit(c) || (c == '.' && isDigit(src.charAt(i + 1))))
			{
				var j:Int = i;
				if (c == '0' && (src.charAt(i + 1) == 'x' || src.charAt(i + 1) == 'X'))
				{
					j = i + 2;
					while (isHex(src.charAt(j)))
						j++;
					var hv:Null<Int> = Std.parseInt(src.substring(i, j));
					out.push(new CLTok(2, '', hv == null ? 0 : hv, line));
				}
				else
				{
					while (isDigit(src.charAt(j)))
						j++;
					if (src.charAt(j) == '.')
					{
						j++;
						while (isDigit(src.charAt(j)))
							j++;
					}
					if (src.charAt(j) == 'e' || src.charAt(j) == 'E')
					{
						var k:Int = j + 1;
						if (src.charAt(k) == '+' || src.charAt(k) == '-') k++;
						if (isDigit(src.charAt(k)))
						{
							j = k;
							while (isDigit(src.charAt(j)))
								j++;
						}
					}
					out.push(new CLTok(2, '', Std.parseFloat(src.substring(i, j)), line));
				}
				i = j;
				continue;
			}
			if (isNameStart(c))
			{
				var j2:Int = i + 1;
				while (j2 < n && isNameChar(src.charAt(j2)))
					j2++;
				var w:String = src.substring(i, j2);
				out.push(new CLTok(KEYWORDS.indexOf(w) >= 0 ? 5 : 1, w, 0, line));
				i = j2;
				continue;
			}
			var three:String = src.substr(i, 3);
			var two:String = src.substr(i, 2);
			if (three == '...')
			{
				out.push(new CLTok(4, three, 0, line));
				i += 3;
				continue;
			}
			if (two == '==' || two == '~=' || two == '<=' || two == '>=' || two == '..')
			{
				out.push(new CLTok(4, two, 0, line));
				i += 2;
				continue;
			}
			if ('+-*/%^#<>=(){}[];:,.'.indexOf(c) >= 0)
			{
				out.push(new CLTok(4, c, 0, line));
				i++;
				continue;
			}
			throw 'line ' + line + ': unexpected character ' + c;
		}
		out.push(new CLTok(0, '<eof>', 0, line));
		return out;
	}

	function cur():CLTok
		return toks[p];

	function peek():CLTok
		return toks[Std.int(Math.min(p + 1, toks.length - 1))];

	function next():CLTok
	{
		var t:CLTok = toks[p];
		if (p < toks.length - 1) p++;
		return t;
	}

	function isSym(s:String):Bool
	{
		var t:CLTok = cur();
		return t.kind == 4 && t.s == s;
	}

	function acceptSym(s:String):Bool
	{
		if (isSym(s))
		{
			next();
			return true;
		}
		return false;
	}

	function acceptKw(s:String):Bool
	{
		var t:CLTok = cur();
		if (t.kind == 5 && t.s == s)
		{
			next();
			return true;
		}
		return false;
	}

	function fail(msg:String):Void
	{
		throw 'line ' + cur().line + ': ' + msg + ' near ' + cur().s;
	}

	function expectSym(s:String):Void
	{
		if (!acceptSym(s)) fail('expected ' + s);
	}

	function expectKw(s:String):Void
	{
		if (!acceptKw(s)) fail('expected ' + s);
	}

	function name():String
	{
		var t:CLTok = cur();
		if (t.kind != 1) fail('name expected');
		next();
		return t.s;
	}

	function endsBlock(t:CLTok):Bool
		return t.kind == 0 || (t.kind == 5 && (t.s == 'end' || t.s == 'else' || t.s == 'elseif' || t.s == 'until'));

	function block():Array<CLStmt>
	{
		var out:Array<CLStmt> = [];
		while (true)
		{
			var t:CLTok = cur();
			if (endsBlock(t)) break;
			if (t.kind == 4 && t.s == ';')
			{
				next();
				continue;
			}
			if (t.kind == 5 && t.s == 'return')
			{
				next();
				var exprs:Array<CLExpr> = [];
				var c:CLTok = cur();
				if (!(endsBlock(c) || (c.kind == 4 && c.s == ';'))) exprs = exprList();
				acceptSym(';');
				out.push(CLStmt.SReturn(exprs));
				break;
			}
			out.push(statement());
		}
		return out;
	}

	function statement():CLStmt
	{
		var t:CLTok = cur();
		if (t.kind == 5)
		{
			if (t.s == 'if') return ifStmt();
			if (t.s == 'while')
			{
				next();
				var wc:CLExpr = expr();
				expectKw('do');
				var wb:Array<CLStmt> = block();
				expectKw('end');
				return CLStmt.SWhile(wc, wb);
			}
			if (t.s == 'do')
			{
				next();
				var db:Array<CLStmt> = block();
				expectKw('end');
				return CLStmt.SDo(db);
			}
			if (t.s == 'for') return forStmt();
			if (t.s == 'repeat')
			{
				next();
				var rb:Array<CLStmt> = block();
				expectKw('until');
				var rc:CLExpr = expr();
				return CLStmt.SRepeat(rb, rc);
			}
			if (t.s == 'function') return funcStmt();
			if (t.s == 'local') return localStmt();
			if (t.s == 'break')
			{
				next();
				return CLStmt.SBreak;
			}
		}
		return exprStmt();
	}

	function ifStmt():CLStmt
	{
		next();
		var conds:Array<CLExpr> = [];
		var blocks:Array<Array<CLStmt>> = [];
		var els:Array<CLStmt> = null;
		conds.push(expr());
		expectKw('then');
		blocks.push(block());
		while (true)
		{
			if (acceptKw('elseif'))
			{
				conds.push(expr());
				expectKw('then');
				blocks.push(block());
			}
			else if (acceptKw('else'))
			{
				els = block();
				expectKw('end');
				break;
			}
			else
			{
				expectKw('end');
				break;
			}
		}
		return CLStmt.SIf(conds, blocks, els);
	}

	function forStmt():CLStmt
	{
		next();
		var n1:String = name();
		if (isSym('='))
		{
			next();
			var a:CLExpr = expr();
			expectSym(',');
			var b:CLExpr = expr();
			var st:CLExpr = null;
			if (acceptSym(',')) st = expr();
			expectKw('do');
			var nb:Array<CLStmt> = block();
			expectKw('end');
			return CLStmt.SNumFor(n1, a, b, st, nb);
		}
		var names:Array<String> = [n1];
		while (acceptSym(','))
			names.push(name());
		expectKw('in');
		var exprs:Array<CLExpr> = exprList();
		expectKw('do');
		var gb:Array<CLStmt> = block();
		expectKw('end');
		return CLStmt.SGenFor(names, exprs, gb);
	}

	function paramList():Array<String>
	{
		expectSym('(');
		var out:Array<String> = [];
		if (!isSym(')'))
		{
			out.push(name());
			while (acceptSym(','))
				out.push(name());
		}
		expectSym(')');
		return out;
	}

	function funcStmt():CLStmt
	{
		next();
		var target:CLExpr = CLExpr.EName(name());
		var isMethod:Bool = false;
		while (isSym('.') || isSym(':'))
		{
			var m:Bool = isSym(':');
			next();
			target = CLExpr.EIndex(target, CLExpr.EStr(name()));
			if (m)
			{
				isMethod = true;
				break;
			}
		}
		var params:Array<String> = paramList();
		if (isMethod) params.unshift('self');
		var body:Array<CLStmt> = block();
		expectKw('end');
		return CLStmt.SFunc(target, params, body);
	}

	function localStmt():CLStmt
	{
		next();
		if (acceptKw('function'))
		{
			var fname:String = name();
			var params:Array<String> = paramList();
			var body:Array<CLStmt> = block();
			expectKw('end');
			return CLStmt.SLocalFunc(fname, params, body);
		}
		var names:Array<String> = [name()];
		while (acceptSym(','))
			names.push(name());
		var exprs:Array<CLExpr> = [];
		if (acceptSym('=')) exprs = exprList();
		return CLStmt.SLocal(names, exprs);
	}

	function exprStmt():CLStmt
	{
		var e:CLExpr = suffixed();
		if (isSym('=') || isSym(','))
		{
			var targets:Array<CLExpr> = [e];
			while (acceptSym(','))
				targets.push(suffixed());
			expectSym('=');
			var exprs:Array<CLExpr> = exprList();
			return CLStmt.SAssign(targets, exprs);
		}
		switch (e)
		{
			case CLExpr.ECall(_, _), CLExpr.EMethod(_, _, _):
				return CLStmt.SCall(e);
			default:
				fail('syntax error');
		}
		return null;
	}

	function exprList():Array<CLExpr>
	{
		var out:Array<CLExpr> = [expr()];
		while (acceptSym(','))
			out.push(expr());
		return out;
	}

	function expr():CLExpr
		return sub(0);

	function binInfo(t:CLTok):Array<Int>
	{
		if (t.kind == 5)
		{
			if (t.s == 'or') return [1, 1];
			if (t.s == 'and') return [2, 2];
			return null;
		}
		if (t.kind != 4) return null;
		switch (t.s)
		{
			case '<', '>', '<=', '>=', '~=', '==':
				return [3, 3];
			case '..':
				return [5, 4];
			case '+', '-':
				return [6, 6];
			case '*', '/', '%':
				return [7, 7];
			case '^':
				return [10, 9];
			default:
				return null;
		}
	}

	function sub(limit:Int):CLExpr
	{
		var left:CLExpr;
		var t:CLTok = cur();
		if ((t.kind == 5 && t.s == 'not') || (t.kind == 4 && (t.s == '-' || t.s == '#')))
		{
			next();
			left = CLExpr.EUn(t.s, sub(8));
		}
		else
			left = simple();
		while (true)
		{
			var o:CLTok = cur();
			var info:Array<Int> = binInfo(o);
			if (info == null || info[0] <= limit) break;
			next();
			var right:CLExpr = sub(info[1]);
			left = CLExpr.EBin(o.s, left, right);
		}
		return left;
	}

	function simple():CLExpr
	{
		var t:CLTok = cur();
		if (t.kind == 2)
		{
			next();
			return CLExpr.ENum(t.n);
		}
		if (t.kind == 3)
		{
			next();
			return CLExpr.EStr(t.s);
		}
		if (t.kind == 5)
		{
			if (t.s == 'nil')
			{
				next();
				return CLExpr.ENil;
			}
			if (t.s == 'true')
			{
				next();
				return CLExpr.ETrue;
			}
			if (t.s == 'false')
			{
				next();
				return CLExpr.EFalse;
			}
			if (t.s == 'function')
			{
				next();
				var params:Array<String> = paramList();
				var body:Array<CLStmt> = block();
				expectKw('end');
				return CLExpr.EFunc(params, body);
			}
		}
		if (t.kind == 4 && t.s == '{') return tableExpr();
		return suffixed();
	}

	function suffixed():CLExpr
	{
		var t:CLTok = cur();
		var e:CLExpr = null;
		if (t.kind == 1)
		{
			next();
			e = CLExpr.EName(t.s);
		}
		else if (t.kind == 4 && t.s == '(')
		{
			next();
			var inner:CLExpr = expr();
			expectSym(')');
			e = CLExpr.EParen(inner);
		}
		else
			fail('unexpected symbol');
		while (true)
		{
			var c:CLTok = cur();
			if (c.kind == 4)
			{
				if (c.s == '.')
				{
					next();
					e = CLExpr.EIndex(e, CLExpr.EStr(name()));
					continue;
				}
				if (c.s == '[')
				{
					next();
					var k:CLExpr = expr();
					expectSym(']');
					e = CLExpr.EIndex(e, k);
					continue;
				}
				if (c.s == ':')
				{
					next();
					var m:String = name();
					e = CLExpr.EMethod(e, m, callArgs());
					continue;
				}
				if (c.s == '(' || c.s == '{')
				{
					e = CLExpr.ECall(e, callArgs());
					continue;
				}
			}
			else if (c.kind == 3)
			{
				e = CLExpr.ECall(e, callArgs());
				continue;
			}
			break;
		}
		return e;
	}

	function callArgs():Array<CLExpr>
	{
		var t:CLTok = cur();
		if (t.kind == 3)
		{
			next();
			return [CLExpr.EStr(t.s)];
		}
		if (t.kind == 4 && t.s == '{') return [tableExpr()];
		expectSym('(');
		var args:Array<CLExpr> = [];
		if (!isSym(')')) args = exprList();
		expectSym(')');
		return args;
	}

	function tableExpr():CLExpr
	{
		expectSym('{');
		var pos:Array<CLExpr> = [];
		var keys:Array<CLExpr> = [];
		var vals:Array<CLExpr> = [];
		while (!isSym('}'))
		{
			if (isSym('['))
			{
				next();
				var k:CLExpr = expr();
				expectSym(']');
				expectSym('=');
				keys.push(k);
				vals.push(expr());
			}
			else if (cur().kind == 1 && peek().kind == 4 && peek().s == '=')
			{
				var n:String = name();
				next();
				keys.push(CLExpr.EStr(n));
				vals.push(expr());
			}
			else
				pos.push(expr());
			if (!acceptSym(',') && !acceptSym(';')) break;
		}
		expectSym('}');
		return CLExpr.ETable(pos, keys, vals);
	}
}

class CLEngine
{
	public var root:CLScope = new CLScope();
	public var errors:Int = 0;
	public var lastError:String = '';

	var api:String->Array<Dynamic>->Dynamic;
	var steps:Int = 0;
	var maxSteps:Int = 5000000;
	var depth:Int = 0;
	var retVals:Array<Dynamic> = [];
	var lib:Map<String, Dynamic> = new Map();
	var stringLib:CLTable = new CLTable();

	public function new(apiFn:String->Array<Dynamic>->Dynamic)
	{
		api = apiFn;
		buildLib();
	}

	public function load(src:String):Void
	{
		var body:Array<CLStmt> = CLParser.parse(src);
		depth = 0;
		for (s in body)
		{
			steps = 0;
			maxSteps = 3000000;
			try
			{
				if (exec(s, root) != 0) break;
			}
			catch (e:Dynamic)
			{
				errors++;
				lastError = Std.string(e);
			}
		}
	}

	public function callTolerant(name:String, budget:Int):Void
	{
		var f:Dynamic = root.vars.get(name);
		if (!Std.isOfType(f, CLFunc)) return;
		var fn:CLFunc = cast f;
		var sc:CLScope = new CLScope(fn.scope);
		depth = 0;
		for (s in fn.body)
		{
			steps = 0;
			maxSteps = budget;
			try
			{
				if (exec(s, sc) != 0) break;
			}
			catch (e:Dynamic)
			{
				errors++;
				lastError = Std.string(e);
				depth = 0;
			}
		}
	}

	public function call(name:String, args:Array<Dynamic>, budget:Int):Bool
	{
		var f:Dynamic = root.vars.get(name);
		if (!Std.isOfType(f, CLFunc)) return false;
		steps = 0;
		maxSteps = budget;
		depth = 0;
		try
		{
			callValue(f, args);
		}
		catch (e:Dynamic)
		{
			errors++;
			lastError = Std.string(e);
			return false;
		}
		return true;
	}

	function execBlock(stmts:Array<CLStmt>, scope:CLScope):Int
	{
		for (s in stmts)
		{
			var r:Int = exec(s, scope);
			if (r != 0) return r;
		}
		return 0;
	}

	function exec(s:CLStmt, sc:CLScope):Int
	{
		if (++steps > maxSteps) throw 'step limit reached';
		switch (s)
		{
			case CLStmt.SLocal(names, exprs):
				var vals:Array<Dynamic> = evalList(exprs, sc);
				for (i in 0...names.length)
					sc.vars.set(names[i], i < vals.length ? vals[i] : null);
				return 0;
			case CLStmt.SAssign(targets, exprs):
				var avals:Array<Dynamic> = evalList(exprs, sc);
				for (i in 0...targets.length)
					assignTo(targets[i], i < avals.length ? avals[i] : null, sc);
				return 0;
			case CLStmt.SCall(e):
				evalMulti(e, sc);
				return 0;
			case CLStmt.SIf(conds, blocks, els):
				for (i in 0...conds.length)
					if (truthy(eval(conds[i], sc))) return execBlock(blocks[i], new CLScope(sc));
				if (els != null) return execBlock(els, new CLScope(sc));
				return 0;
			case CLStmt.SWhile(c, body):
				while (truthy(eval(c, sc)))
				{
					var wr:Int = execBlock(body, new CLScope(sc));
					if (wr == 1) break;
					if (wr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SRepeat(body, c):
				while (true)
				{
					var inner:CLScope = new CLScope(sc);
					var rr:Int = execBlock(body, inner);
					if (rr == 1) break;
					if (rr == 2) return 2;
					if (truthy(eval(c, inner))) break;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SNumFor(v, a, b, st, body):
				var start:Float = toNum(eval(a, sc));
				var stop:Float = toNum(eval(b, sc));
				var stepv:Float = st == null ? 1.0 : toNum(eval(st, sc));
				if (stepv == 0) throw "'for' step is zero";
				var i:Float = start;
				while (stepv > 0 ? i <= stop : i >= stop)
				{
					var fsc:CLScope = new CLScope(sc);
					fsc.vars.set(v, i);
					var fr:Int = execBlock(body, fsc);
					if (fr == 1) break;
					if (fr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
					i += stepv;
				}
				return 0;
			case CLStmt.SGenFor(names, exprs, body):
				var init:Array<Dynamic> = evalList(exprs, sc);
				var f:Dynamic = init.length > 0 ? init[0] : null;
				var state:Dynamic = init.length > 1 ? init[1] : null;
				var ctl:Dynamic = init.length > 2 ? init[2] : null;
				while (true)
				{
					var rs:Array<Dynamic> = callValue(f, [state, ctl]);
					var v1:Dynamic = rs.length > 0 ? rs[0] : null;
					if (v1 == null) break;
					ctl = v1;
					var gsc:CLScope = new CLScope(sc);
					for (i in 0...names.length)
						gsc.vars.set(names[i], i < rs.length ? rs[i] : null);
					var gr:Int = execBlock(body, gsc);
					if (gr == 1) break;
					if (gr == 2) return 2;
					if (++steps > maxSteps) throw 'step limit reached';
				}
				return 0;
			case CLStmt.SReturn(exprs):
				retVals = evalList(exprs, sc);
				return 2;
			case CLStmt.SBreak:
				return 1;
			case CLStmt.SLocalFunc(name, params, body):
				sc.vars.set(name, new CLFunc(params, body, sc));
				return 0;
			case CLStmt.SFunc(target, params, body):
				assignTo(target, new CLFunc(params, body, sc), sc);
				return 0;
			case CLStmt.SDo(body):
				return execBlock(body, new CLScope(sc));
		}
		return 0;
	}

	function findScope(n:String, sc:CLScope):CLScope
	{
		var s:CLScope = sc;
		while (s != null)
		{
			if (s.vars.exists(n)) return s;
			s = s.parent;
		}
		return null;
	}

	function assignTo(t:CLExpr, v:Dynamic, sc:CLScope):Void
	{
		switch (t)
		{
			case CLExpr.EName(n):
				var s:CLScope = findScope(n, sc);
				if (s != null) s.vars.set(n, v);
				else root.vars.set(n, v);
			case CLExpr.EIndex(o, k):
				var obj:Dynamic = eval(o, sc);
				var key:Dynamic = eval(k, sc);
				if (!Std.isOfType(obj, CLTable)) throw 'attempt to index a ' + typeName(obj) + ' value';
				var tb:CLTable = cast obj;
				tb.set(key, v);
			default:
				throw 'cannot assign to expression';
		}
	}

	function eval(e:CLExpr, sc:CLScope):Dynamic
	{
		if (++steps > maxSteps) throw 'step limit reached';
		switch (e)
		{
			case CLExpr.ENil:
				return null;
			case CLExpr.ETrue:
				return true;
			case CLExpr.EFalse:
				return false;
			case CLExpr.ENum(v):
				return v;
			case CLExpr.EStr(s):
				return s;
			case CLExpr.EName(n):
				var fs:CLScope = findScope(n, sc);
				if (fs != null) return fs.vars.get(n);
				return lib.get(n);
			case CLExpr.EParen(x):
				return eval(x, sc);
			case CLExpr.EIndex(o, k):
				return index(eval(o, sc), eval(k, sc));
			case CLExpr.ECall(_, _), CLExpr.EMethod(_, _, _):
				var r:Array<Dynamic> = evalMulti(e, sc);
				return r.length > 0 ? r[0] : null;
			case CLExpr.EFunc(params, body):
				return new CLFunc(params, body, sc);
			case CLExpr.ETable(pos, keys, vals):
				var t:CLTable = new CLTable();
				for (i in 0...pos.length)
					t.set(i + 1, eval(pos[i], sc));
				for (i in 0...keys.length)
					t.set(eval(keys[i], sc), eval(vals[i], sc));
				return t;
			case CLExpr.EBin(op, a, b):
				return binop(op, a, b, sc);
			case CLExpr.EUn(op, a):
				var uv:Dynamic = eval(a, sc);
				if (op == 'not') return !truthy(uv);
				if (op == '-') return -toNum(uv);
				return lengthOf(uv);
		}
		return null;
	}

	function evalMulti(e:CLExpr, sc:CLScope):Array<Dynamic>
	{
		switch (e)
		{
			case CLExpr.ECall(f, args):
				var argv:Array<Dynamic> = evalList(args, sc);
				switch (f)
				{
					case CLExpr.EName(n):
						if (findScope(n, sc) == null && !lib.exists(n)) return toList(api(n, argv));
						return callValue(eval(f, sc), argv);
					default:
						return callValue(eval(f, sc), argv);
				}
			case CLExpr.EMethod(o, name, args):
				var obj:Dynamic = eval(o, sc);
				var margs:Array<Dynamic> = evalList(args, sc);
				margs.unshift(obj);
				if (Std.isOfType(obj, String)) return callValue(stringLib.get(name), margs);
				if (!Std.isOfType(obj, CLTable)) throw 'attempt to index a ' + typeName(obj) + ' value';
				var tb:CLTable = cast obj;
				return callValue(tb.get(name), margs);
			default:
				return [eval(e, sc)];
		}
		return [];
	}

	function evalList(exprs:Array<CLExpr>, sc:CLScope):Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		var n:Int = exprs.length;
		for (i in 0...n)
		{
			if (i == n - 1)
			{
				var m:Array<Dynamic> = evalMulti(exprs[i], sc);
				for (v in m)
					out.push(v);
			}
			else
				out.push(eval(exprs[i], sc));
		}
		return out;
	}

	function callValue(f:Dynamic, args:Array<Dynamic>):Array<Dynamic>
	{
		if (Std.isOfType(f, CLFunc))
		{
			var fn:CLFunc = cast f;
			var sc:CLScope = new CLScope(fn.scope);
			for (i in 0...fn.params.length)
				sc.vars.set(fn.params[i], i < args.length ? args[i] : null);
			if (depth > 150) throw 'stack overflow';
			depth++;
			var r:Int = 0;
			try
			{
				r = execBlock(fn.body, sc);
			}
			catch (e:Dynamic)
			{
				depth--;
				throw e;
			}
			depth--;
			if (r == 2)
			{
				var rv:Array<Dynamic> = retVals;
				retVals = [];
				return rv;
			}
			return [];
		}
		if (Reflect.isFunction(f))
		{
			var nf:Array<Dynamic>->Dynamic = f;
			return toList(nf(args));
		}
		throw 'attempt to call a ' + typeName(f) + ' value';
	}

	function toList(r:Dynamic):Array<Dynamic>
	{
		if (r == null) return [];
		if (Std.isOfType(r, Array))
		{
			var l:Array<Dynamic> = r;
			return l;
		}
		return [r];
	}

	function first(r:Array<Dynamic>):Dynamic
		return r.length > 0 ? r[0] : null;

	function index(o:Dynamic, k:Dynamic):Dynamic
	{
		if (Std.isOfType(o, CLTable))
		{
			var t:CLTable = cast o;
			return t.get(k);
		}
		if (Std.isOfType(o, String)) return stringLib.get(k);
		throw 'attempt to index a ' + typeName(o) + ' value';
	}

	function lengthOf(v:Dynamic):Dynamic
	{
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			return s.length;
		}
		if (Std.isOfType(v, CLTable))
		{
			var t:CLTable = cast v;
			return t.len;
		}
		throw 'attempt to get length of a ' + typeName(v) + ' value';
	}

	function binop(op:String, a:CLExpr, b:CLExpr, sc:CLScope):Dynamic
	{
		if (op == 'and')
		{
			var l1:Dynamic = eval(a, sc);
			return truthy(l1) ? eval(b, sc) : l1;
		}
		if (op == 'or')
		{
			var l2:Dynamic = eval(a, sc);
			return truthy(l2) ? l2 : eval(b, sc);
		}
		var x:Dynamic = eval(a, sc);
		var y:Dynamic = eval(b, sc);
		switch (op)
		{
			case '+':
				return toNum(x) + toNum(y);
			case '-':
				return toNum(x) - toNum(y);
			case '*':
				return toNum(x) * toNum(y);
			case '/':
				return toNum(x) / toNum(y);
			case '%':
				var d:Float = toNum(y);
				var n:Float = toNum(x);
				return n - ffloor(n / d) * d;
			case '^':
				return Math.pow(toNum(x), toNum(y));
			case '..':
				return concat(x, y);
			case '==':
				return eq(x, y);
			case '~=':
				return !eq(x, y);
			case '<':
				return lt(x, y);
			case '>':
				return lt(y, x);
			case '<=':
				return le(x, y);
			case '>=':
				return le(y, x);
		}
		throw 'bad operator ' + op;
	}

	function concat(x:Dynamic, y:Dynamic):String
	{
		if (x == null || y == null || !(Std.isOfType(x, String) || Std.isOfType(x, Float)) || !(Std.isOfType(y, String) || Std.isOfType(y, Float)))
			throw 'attempt to concatenate a ' + typeName(x == null || !(Std.isOfType(x, String) || Std.isOfType(x, Float)) ? x : y) + ' value';
		return tostr(x) + tostr(y);
	}

	function ffloor(f:Float):Float
	{
		if (f != f || Math.abs(f) > 1e9) return f;
		return Math.floor(f);
	}

	function fceil(f:Float):Float
	{
		if (f != f || Math.abs(f) > 1e9) return f;
		return Math.ceil(f);
	}

	function truthy(v:Dynamic):Bool
	{
		if (v == null) return false;
		if (Std.isOfType(v, Bool)) return v == true;
		return true;
	}

	function eq(a:Dynamic, b:Dynamic):Bool
	{
		if (a == null || b == null) return a == null && b == null;
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa == fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa == sb;
		}
		if (Std.isOfType(a, Bool) && Std.isOfType(b, Bool)) return (a == true) == (b == true);
		return a == b;
	}

	function lt(a:Dynamic, b:Dynamic):Bool
	{
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa < fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa < sb;
		}
		throw 'attempt to compare ' + typeName(a) + ' with ' + typeName(b);
	}

	function le(a:Dynamic, b:Dynamic):Bool
	{
		if (Std.isOfType(a, Float) && Std.isOfType(b, Float))
		{
			var fa:Float = a;
			var fb:Float = b;
			return fa <= fb;
		}
		if (Std.isOfType(a, String) && Std.isOfType(b, String))
		{
			var sa:String = a;
			var sb:String = b;
			return sa <= sb;
		}
		throw 'attempt to compare ' + typeName(a) + ' with ' + typeName(b);
	}

	function toNum(v:Dynamic):Float
	{
		if (Std.isOfType(v, Float))
		{
			var f:Float = v;
			return f;
		}
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			var p:Float = Std.parseFloat(s);
			if (!Math.isNaN(p)) return p;
		}
		throw 'attempt to perform arithmetic on a ' + typeName(v) + ' value';
	}

	function tostr(v:Dynamic):String
	{
		if (v == null) return 'nil';
		if (Std.isOfType(v, Bool)) return v == true ? 'true' : 'false';
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			return s;
		}
		if (Std.isOfType(v, Float)) return Std.string(v);
		if (Std.isOfType(v, CLTable)) return 'table';
		return 'function';
	}

	function typeName(v:Dynamic):String
	{
		if (v == null) return 'nil';
		if (Std.isOfType(v, Bool)) return 'boolean';
		if (Std.isOfType(v, Float)) return 'number';
		if (Std.isOfType(v, String)) return 'string';
		if (Std.isOfType(v, CLTable)) return 'table';
		return 'function';
	}

	function reg(t:CLTable, name:String, f:Array<Dynamic>->Dynamic):Void
	{
		t.set(name, f);
	}

	function fixed(f:Float, p:Int):String
	{
		var m:Float = Math.pow(10, p);
		var s:String = Std.string(Math.round(f * m) / m);
		if (p > 0)
		{
			var dot:Int = s.indexOf('.');
			if (dot < 0)
			{
				s += '.';
				dot = s.length - 1;
			}
			while (s.length - dot - 1 < p)
				s += '0';
		}
		return s;
	}

	function strFormat(a:Array<Dynamic>):Dynamic
	{
		var f:String = tostr(a[0]);
		var out:StringBuf = new StringBuf();
		var ai:Int = 1;
		var i:Int = 0;
		while (i < f.length)
		{
			var c:String = f.charAt(i);
			if (c != '%')
			{
				out.add(c);
				i++;
				continue;
			}
			i++;
			if (f.charAt(i) == '%')
			{
				out.add('%');
				i++;
				continue;
			}
			var spec:String = '';
			while (i < f.length && '0123456789.-+ #'.indexOf(f.charAt(i)) >= 0)
			{
				spec += f.charAt(i);
				i++;
			}
			var conv:String = f.charAt(i);
			i++;
			var v:Dynamic = a[ai];
			ai++;
			var prec:Int = -1;
			var dot:Int = spec.indexOf('.');
			if (dot >= 0)
			{
				var pv:Null<Int> = Std.parseInt(spec.substr(dot + 1));
				prec = pv == null ? 0 : pv;
			}
			if (conv == 'd' || conv == 'i') out.add(Std.string(Std.int(toNum(v))));
			else if (conv == 'f') out.add(fixed(toNum(v), prec < 0 ? 6 : prec));
			else out.add(tostr(v));
		}
		return out.toString();
	}

	function buildLib():Void
	{
		var m:CLTable = new CLTable();
		reg(m, 'floor', function(a:Array<Dynamic>):Dynamic return ffloor(toNum(a[0])));
		reg(m, 'ceil', function(a:Array<Dynamic>):Dynamic return fceil(toNum(a[0])));
		reg(m, 'sqrt', function(a:Array<Dynamic>):Dynamic return Math.sqrt(toNum(a[0])));
		reg(m, 'abs', function(a:Array<Dynamic>):Dynamic return Math.abs(toNum(a[0])));
		reg(m, 'sin', function(a:Array<Dynamic>):Dynamic return Math.sin(toNum(a[0])));
		reg(m, 'cos', function(a:Array<Dynamic>):Dynamic return Math.cos(toNum(a[0])));
		reg(m, 'tan', function(a:Array<Dynamic>):Dynamic return Math.tan(toNum(a[0])));
		reg(m, 'rad', function(a:Array<Dynamic>):Dynamic return toNum(a[0]) * Math.PI / 180);
		reg(m, 'deg', function(a:Array<Dynamic>):Dynamic return toNum(a[0]) * 180 / Math.PI);
		reg(m, 'atan2', function(a:Array<Dynamic>):Dynamic return Math.atan2(toNum(a[0]), toNum(a[1])));
		reg(m, 'atan', function(a:Array<Dynamic>):Dynamic return a.length > 1 ? Math.atan2(toNum(a[0]), toNum(a[1])) : Math.atan(toNum(a[0])));
		reg(m, 'pow', function(a:Array<Dynamic>):Dynamic return Math.pow(toNum(a[0]), toNum(a[1])));
		reg(m, 'log', function(a:Array<Dynamic>):Dynamic return Math.log(toNum(a[0])));
		reg(m, 'exp', function(a:Array<Dynamic>):Dynamic return Math.exp(toNum(a[0])));
		reg(m, 'max', function(a:Array<Dynamic>):Dynamic
		{
			var r:Float = toNum(a[0]);
			for (i in 1...a.length)
			{
				var v:Float = toNum(a[i]);
				if (v > r) r = v;
			}
			return r;
		});
		reg(m, 'min', function(a:Array<Dynamic>):Dynamic
		{
			var r:Float = toNum(a[0]);
			for (i in 1...a.length)
			{
				var v:Float = toNum(a[i]);
				if (v < r) r = v;
			}
			return r;
		});
		reg(m, 'fmod', function(a:Array<Dynamic>):Dynamic
		{
			var x:Float = toNum(a[0]);
			var y:Float = toNum(a[1]);
			var q:Float = x / y;
			return x - (q < 0 ? fceil(q) : ffloor(q)) * y;
		});
		reg(m, 'random', function(a:Array<Dynamic>):Dynamic
		{
			if (a.length == 0) return Math.random();
			var lo:Float = a.length > 1 ? toNum(a[0]) : 1;
			var hi:Float = a.length > 1 ? toNum(a[1]) : toNum(a[0]);
			return lo + ffloor(Math.random() * (hi - lo + 1));
		});
		m.set('pi', Math.PI);
		m.set('huge', Math.POSITIVE_INFINITY);
		lib.set('math', m);

		reg(stringLib, 'len', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).length);
		reg(stringLib, 'lower', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).toLowerCase());
		reg(stringLib, 'upper', function(a:Array<Dynamic>):Dynamic return tostr(a[0]).toUpperCase());
		reg(stringLib, 'rep', function(a:Array<Dynamic>):Dynamic
		{
			var s:String = tostr(a[0]);
			var n:Int = Std.int(toNum(a[1]));
			var sb:StringBuf = new StringBuf();
			for (i in 0...n)
				sb.add(s);
			return sb.toString();
		});
		reg(stringLib, 'sub', function(a:Array<Dynamic>):Dynamic
		{
			var s:String = tostr(a[0]);
			var l:Int = s.length;
			var i:Int = a.length > 1 ? Std.int(toNum(a[1])) : 1;
			var j:Int = a.length > 2 ? Std.int(toNum(a[2])) : -1;
			if (i < 0) i = l + i + 1;
			if (i < 1) i = 1;
			if (j < 0) j = l + j + 1;
			if (j > l) j = l;
			if (i > j) return '';
			return s.substring(i - 1, j);
		});
		reg(stringLib, 'format', strFormat);
		lib.set('string', stringLib);

		var tb:CLTable = new CLTable();
		reg(tb, 'insert', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			if (a.length >= 3)
			{
				var pos:Int = Std.int(toNum(a[1]));
				var i:Int = t.len;
				while (i >= pos)
				{
					t.set(i + 1, t.get(i));
					i--;
				}
				t.set(pos, a[2]);
			}
			else
				t.set(t.len + 1, a[1]);
			return null;
		});
		reg(tb, 'remove', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var n:Int = t.len;
			if (n == 0) return null;
			var pos:Int = a.length > 1 ? Std.int(toNum(a[1])) : n;
			var v:Dynamic = t.get(pos);
			var i:Int = pos;
			while (i < n)
			{
				t.set(i, t.get(i + 1));
				i++;
			}
			t.set(n, null);
			return v;
		});
		reg(tb, 'sort', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var cmp:Dynamic = a.length > 1 ? a[1] : null;
			var arr:Array<Dynamic> = [for (i in 1...t.len + 1) t.get(i)];
			arr.sort(function(x:Dynamic, y:Dynamic):Int
			{
				if (cmp != null)
				{
					if (truthy(first(callValue(cmp, [x, y])))) return -1;
					if (truthy(first(callValue(cmp, [y, x])))) return 1;
					return 0;
				}
				if (lt(x, y)) return -1;
				if (lt(y, x)) return 1;
				return 0;
			});
			for (i in 0...arr.length)
				t.set(i + 1, arr[i]);
			return null;
		});
		reg(tb, 'concat', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var sep:String = a.length > 1 ? tostr(a[1]) : '';
			return [for (i in 1...t.len + 1) tostr(t.get(i))].join(sep);
		});
		lib.set('table', tb);

		var ipairIter:Array<Dynamic>->Dynamic = function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var i:Float = toNum(a[1]) + 1;
			var v:Dynamic = t.get(i);
			if (v == null) return [null];
			return [i, v];
		};
		reg2('ipairs', function(a:Array<Dynamic>):Dynamic
		{
			if (!Std.isOfType(a[0], CLTable)) throw "bad argument #1 to 'ipairs' (table expected)";
			return [ipairIter, a[0], 0];
		});
		reg2('pairs', function(a:Array<Dynamic>):Dynamic
		{
			if (!Std.isOfType(a[0], CLTable)) throw "bad argument #1 to 'pairs' (table expected)";
			var t:CLTable = cast a[0];
			var ks:Array<Dynamic> = t.keyList();
			var idx:Int = 0;
			var it:Array<Dynamic>->Dynamic = function(b:Array<Dynamic>):Dynamic
			{
				while (idx < ks.length)
				{
					var k:Dynamic = ks[idx];
					idx++;
					var v:Dynamic = t.get(k);
					if (v != null) return [k, v];
				}
				return [null];
			};
			return [it, t, null];
		});
		reg2('type', function(a:Array<Dynamic>):Dynamic return typeName(a[0]));
		reg2('tostring', function(a:Array<Dynamic>):Dynamic return tostr(a[0]));
		reg2('tonumber', function(a:Array<Dynamic>):Dynamic
		{
			if (Std.isOfType(a[0], Float)) return a[0];
			if (Std.isOfType(a[0], String))
			{
				var p:Float = Std.parseFloat(a[0]);
				if (!Math.isNaN(p)) return p;
			}
			return null;
		});
		reg2('print', function(a:Array<Dynamic>):Dynamic return null);
		reg2('setmetatable', function(a:Array<Dynamic>):Dynamic return a[0]);
		reg2('unpack', function(a:Array<Dynamic>):Dynamic
		{
			var t:CLTable = cast a[0];
			var out:Array<Dynamic> = [for (i in 1...t.len + 1) t.get(i)];
			return out;
		});
	}

	function reg2(name:String, f:Array<Dynamic>->Dynamic):Void
	{
		lib.set(name, f);
	}
}
