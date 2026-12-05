package gens;

import backend.Conductor;
import backend.Difficulty;
import backend.Mods;
import backend.Song;
import backend.WeekData;
import flixel.FlxG;
import flixel.FlxState;
import gens.GensRuntime.LiveRuntime;
import haxe.Json;
import haxe.crypto.Sha256;
import haxe.io.Path;
import save.Save;
import states.LoadingState;
import states.PlayState;
import states.Sonic3TitleStateV2;
import sys.FileSystem;
import sys.io.File;

typedef StateInfo =
{
	var exists:Bool;
	var valid:Bool;
	var label:String;
}

class GensSaveState
{
	public static inline var VERSION:Int = 5;
	public static inline var MIN_VERSION:Int = 1;

	static inline var FORMAT:String = "gens-state";
	static inline var PLAY_TIMEOUT:Int = 3600;
	static inline var MUSIC_DELAY:Int = 3;
	static inline var SCENE_SETTLE:Int = 3;
	static inline var SCENE_TIMEOUT:Int = 180;
	static inline var REWIND_EVERY:Int = 90;
	static inline var REWIND_MAX:Int = 40;

	public static var tolerant:Bool = true;
	public static var rewindEnabled:Bool = true;
	public static var busy(get, never):Bool;

	static var romFile:String = "";
	static var folderOf:Void->String = null;
	static var notify:String->Void = null;
	static var resume:Void->Void = null;

	static var pendingPlay:Dynamic = null;
	static var pendingMusic:Dynamic = null;
	static var pendingScene:Dynamic = null;
	static var pendingRuntime:Dynamic = null;
	static var previousPlay:PlayState = null;
	static var playWait:Int = 0;
	static var musicWait:Int = 0;
	static var sceneWait:Int = 0;
	static var sceneSettle:Int = 0;
	static var recovered:Bool = false;
	static var liveLoad:Bool = false;

	static var memory:Map<Int, String> = new Map();
	static var liveStore:Map<String, {token:String, live:LiveRuntime}> = new Map();
	static var serial:Int = 0;
	static var rewindBuffer:Array<Dynamic> = [];
	static var rewindTick:Int = 0;

	public static function configure(rom:String, folder:Void->String, message:String->Void, onResume:Void->Void):Void
	{
		romFile = rom;
		folderOf = folder;
		notify = message;
		resume = onResume;
	}

	public static function file(slot:Int):String
		return Path.join([folderOf(), Path.withoutExtension(romFile) + ".gs" + slot]);

	public static function exists(slot:Int):Bool
	{
		if (memory.exists(slot)) return true;
		try
		{
			return FileSystem.exists(file(slot));
		}
		catch (e:Dynamic) {}
		return false;
	}

	public static function info(slot:Int):StateInfo
	{
		var body:Dynamic = null;
		if (memory.exists(slot)) body = unpack(memory.get(slot));

		if (body == null)
		{
			if (!exists(slot)) return {exists: false, valid: false, label: ""};
			body = read(file(slot));
		}
		if (body == null) return {exists: true, valid: false, label: "corrupt"};

		return {exists: true, valid: true, label: describe(body)};
	}

	public static function save(slot:Int):Bool
	{
		if (!canCapture()) return say("CANNOT SAVE RIGHT NOW");

		var text:String = null;
		try
		{
			var body:Dynamic = capture();
			text = pack(body);
			keepLive(file(slot), body.token);
		}
		catch (e:Dynamic) {}
		if (text == null) return say("STATE " + slot + " SAVE FAILED");

		memory.set(slot, text);
		var ok = writeText(file(slot), text);
		return say(ok ? "STATE " + slot + " SAVED" : "STATE " + slot + " SAVED (MEMORY ONLY)", true);
	}

	public static function saveAs(path:String):Bool
	{
		if (!canCapture()) return say("CANNOT SAVE RIGHT NOW");

		var text:String = null;
		try
		{
			var body:Dynamic = capture();
			text = pack(body);
			keepLive(path, body.token);
		}
		catch (e:Dynamic) {}

		var name = Path.withoutDirectory(path).toUpperCase();
		var ok = text != null && writeText(path, text);
		return say(ok ? "STATE SAVED: " + name : "STATE SAVE FAILED", ok);
	}

	public static function load(slot:Int):Bool
	{
		if (busy) return say("STATE LOAD IN PROGRESS");

		if (memory.exists(slot))
		{
			var body = unpack(memory.get(slot));
			if (body != null)
			{
				recovered = false;
				var ok = apply(body);
				return say(ok ? "STATE " + slot + " LOADED" + (liveLoad ? " (LIVE)" : "") : "STATE LOAD FAILED", ok);
			}
		}

		if (!exists(slot)) return say("STATE " + slot + " NOT FOUND");
		return loadFrom(file(slot), "STATE " + slot);
	}

	public static function loadFrom(path:String, label:String):Bool
	{
		if (busy) return say("STATE LOAD IN PROGRESS");
		if (!FileSystem.exists(path)) return say("STATE NOT FOUND");

		var body = read(path);
		if (body == null) return say("STATE IS CORRUPT");

		var ok = apply(body);
		return say(ok ? "STATE LOADED: " + label + (liveLoad ? " (LIVE)" : "") + (recovered ? " (BACKUP)" : "") : "STATE LOAD FAILED", ok);
	}

	public static function rewind():Bool
	{
		var pi = PlayState.instance;
		if (busy || pi == null || !Std.isOfType(FlxG.state, PlayState)) return say("NOTHING TO REWIND");

		var now:Float = Conductor.songPosition;
		while (rewindBuffer.length > 0)
		{
			var p:Dynamic = rewindBuffer.pop();
			if (fnum(p.position) > now - 800 && rewindBuffer.length > 0) continue;
			if (!sameSong(p))
			{
				rewindBuffer = [];
				break;
			}
			var ok = restoreInPlace(p, null, p.runtime, p.live);
			rewindTick = 0;
			return say(ok ? "REWIND" : "REWIND FAILED", ok);
		}
		return say("NOTHING TO REWIND");
	}

	public static function clearRewind():Void
	{
		rewindBuffer = [];
		rewindTick = 0;
	}

	public static function cancel():Void
	{
		clearPlay();
		pendingMusic = null;
		pendingScene = null;
		pendingRuntime = null;
	}

	public static function update():Void
	{
		GensMusic.track();
		dropStale();

		if (pendingPlay != null)
		{
			var pi = PlayState.instance;
			if (--playWait <= 0)
				clearPlay();
			else if (pi != null && pi != previousPlay && Std.isOfType(FlxG.state, PlayState) && !pi.startingSong)
			{
				applyPlayStats(pi, pendingPlay);
				applyLive(pi, pendingPlay);
				if (pendingScene != null) GensSnapshot.restore(pendingScene);
				GensRuntime.restore(pendingRuntime, null, sceneSkip());
				clearPlay();
			}
		}
		else if (pendingScene != null)
		{
			if (--sceneWait <= 0)
			{
				pendingScene = null;
				pendingRuntime = null;
			}
			else if (FlxG.state != null && Std.string(pendingScene.cls) == Type.getClassName(Type.getClass(FlxG.state)) && ++sceneSettle >= SCENE_SETTLE)
			{
				GensSnapshot.restore(pendingScene);
				GensRuntime.restore(pendingRuntime, null, sceneSkip());
				pendingScene = null;
				pendingRuntime = null;
			}
		}

		if (pendingMusic != null && pendingScene == null && --musicWait <= 0)
		{
			GensMusic.restore(pendingMusic);
			pendingMusic = null;
		}

		tickRewind();
	}

	static function get_busy():Bool
		return pendingPlay != null;

	static function say(text:String, ok:Bool = false):Bool
	{
		if (notify != null) notify(text);
		return ok;
	}

	static function clearPlay():Void
	{
		pendingPlay = null;
		pendingScene = null;
		pendingRuntime = null;
		previousPlay = null;
	}

	static function canCapture():Bool
		return FlxG.state != null && !Std.isOfType(FlxG.state, LoadingState) && pendingPlay == null && pendingMusic == null && pendingScene == null;

	static function fnum(v:Dynamic, def:Float = 0):Float
	{
		if (v == null) return def;
		var f:Float = Std.parseFloat(Std.string(v));
		return (Math.isNaN(f) || !Math.isFinite(f)) ? def : f;
	}

	static function prop(o:Dynamic, name:String):Dynamic
	{
		if (o == null) return null;
		try
		{
			return Reflect.getProperty(o, name);
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function put(o:Dynamic, name:String, v:Dynamic):Void
	{
		if (o == null) return;
		try
		{
			Reflect.setProperty(o, name, v);
		}
		catch (e:Dynamic) {}
	}

	static function call(o:Dynamic, name:String, args:Array<Dynamic>):Dynamic
	{
		if (o == null) return null;
		try
		{
			var fn = Reflect.field(o, name);
			if (fn != null) return Reflect.callMethod(o, fn, args);
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function noteKey(t:Float, d:Int, mp:Bool, sus:Bool):String
		return t + ":" + d + ":" + (mp ? 1 : 0) + (sus ? "s" : "h");

	static function describe(body:Dynamic):String
	{
		var stamp:String = body.time == null ? "" : Std.string(body.time);
		var when:String = stamp.length >= 16 ? stamp.substr(5, 11) : stamp;
		var play:Dynamic = body.play;
		var what:String = play != null && play.song != null ? Std.string(play.song) : "";
		if (what == "") return when;
		return when == "" ? what : what + " - " + when;
	}

	static function capture():Dynamic
	{
		var cls:String = FlxG.state != null ? Type.getClassName(Type.getClass(FlxG.state)) : null;

		return {
			version: VERSION,
			rom: romFile,
			time: Date.now().toString(),
			stateClass: cls,
			slot: Save.currentSlot,
			progress: Json.parse(Json.stringify(Save.data)),
			music: GensMusic.capture(),
			play: capturePlay(),
			scene: GensSnapshot.capture(sceneSkip()),
			token: Date.now().getTime() + ":" + (++serial) + ":" + Std.random(0x7fffffff),
			runtime: GensRuntime.capture(sceneSkip())
		};
	}

	static function sceneSkip():Array<Dynamic>
	{
		var pi = PlayState.instance;
		if (pi == null || !Std.isOfType(FlxG.state, PlayState)) return [];
		return [prop(pi, "notes"), prop(pi, "grpNoteSplashes")];
	}

	static function capturePlay():Dynamic
	{
		var pi = PlayState.instance;
		if (!Std.isOfType(FlxG.state, PlayState) || pi == null || pi.isDead || pi.endingSong || PlayState.SONG == null) return null;

		var ratings:Array<Int> = [];
		for (r in pi.ratingsData) ratings.push(r.hits);

		var pos:Float = Conductor.songPosition;
		if (pos < 0) pos = 0;

		var music = FlxG.sound.music;

		return {
			song: Song.loadedSongName,
			diffPath: Difficulty.getFilePath(),
			diffList: Difficulty.list.copy(),
			mod: Mods.currentModDirectory,
			story: PlayState.isStoryMode,
			week: PlayState.storyWeek,
			playlist: PlayState.storyPlaylist.copy(),
			difficulty: PlayState.storyDifficulty,
			campaignScore: PlayState.campaignScore,
			campaignMisses: PlayState.campaignMisses,
			deaths: PlayState.deathCounter,
			position: pos,
			musicTime: music != null ? music.time : pos,
			score: pi.songScore,
			hits: pi.songHits,
			misses: pi.songMisses,
			combo: pi.combo,
			health: pi.health,
			played: pi.totalPlayed,
			notesHit: pi.totalNotesHit,
			ratings: ratings,
			bpm: prop(Conductor, "bpm"),
			speed: prop(pi, "songSpeed"),
			steps: {step: prop(pi, "curStep"), beat: prop(pi, "curBeat"), section: prop(pi, "curSection"), decStep: prop(pi, "curDecStep"), decBeat: prop(pi, "curDecBeat")},
			notes: captureNotes(pi),
			events: captureEvents(pi),
			cam: captureCamera(pi),
			zooming: prop(pi, "camZooming") == true,
			chars: {bf: captureChar(prop(pi, "boyfriend")), dad: captureChar(prop(pi, "dad")), gf: captureChar(prop(pi, "gf"))}
		};
	}

	static function captureNotes(pi:Dynamic):Array<Dynamic>
	{
		var all:Array<Dynamic> = [];

		var group:Dynamic = prop(pi, "notes");
		if (group != null)
		{
			var mem:Array<Dynamic> = group.members;
			if (mem != null)
				for (n in mem)
					if (n != null) all.push(n);
		}

		var un:Array<Dynamic> = prop(pi, "unspawnNotes");
		if (un != null)
			for (n in un)
				if (n != null) all.push(n);

		var out:Array<Dynamic> = [];
		for (n in all)
		{
			if (n.exists == false || n.wasGoodHit == true || n.tooLate == true) continue;

			var sus:Bool = n.isSustainNote == true;
			var par:Dynamic = sus ? n.parent : null;
			if (sus && par == null) continue;

			out.push({
				t: fnum(n.strumTime),
				d: Std.int(n.noteData),
				mp: n.mustPress == true,
				sus: sus,
				len: fnum(n.sustainLength),
				type: n.noteType == null ? "" : Std.string(n.noteType),
				gf: n.gfNote == true,
				na: n.noAnimation == true,
				pk: sus ? noteKey(fnum(par.strumTime), Std.int(par.noteData), par.mustPress == true, false) : ""
			});
		}

		out.sort(function(a:Dynamic, b:Dynamic):Int
		{
			if (a.t < b.t) return -1;
			if (a.t > b.t) return 1;
			if (a.sus == b.sus) return 0;
			return a.sus ? 1 : -1;
		});
		return out;
	}

	static function captureEvents(pi:Dynamic):Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		var ev:Array<Dynamic> = prop(pi, "eventNotes");
		if (ev != null)
			for (e in ev)
				out.push({t: fnum(e.strumTime), e: Std.string(e.event), v1: Std.string(e.value1), v2: Std.string(e.value2)});
		return out;
	}

	static function captureCamera(pi:Dynamic):Dynamic
	{
		var follow:Dynamic = prop(pi, "camFollow");
		var game:Dynamic = prop(pi, "camGame");
		var hud:Dynamic = prop(pi, "camHUD");
		return {
			fx: follow != null ? fnum(follow.x) : 0,
			fy: follow != null ? fnum(follow.y) : 0,
			sx: game != null ? fnum(game.scroll.x) : 0,
			sy: game != null ? fnum(game.scroll.y) : 0,
			zoom: game != null ? fnum(game.zoom, 1) : 1,
			hud: hud != null ? fnum(hud.zoom, 1) : 1,
			def: fnum(prop(pi, "defaultCamZoom"), 1),
			forced: prop(pi, "isCameraOnForcedPos") == true
		};
	}

	static function captureChar(c:Dynamic):Dynamic
	{
		if (c == null) return null;
		var name:String = null;
		var frame:Int = 0;
		try
		{
			var cur = c.animation.curAnim;
			if (cur != null)
			{
				name = cur.name;
				frame = cur.curFrame;
			}
		}
		catch (e:Dynamic) {}
		return {x: fnum(c.x), y: fnum(c.y), anim: name, frame: frame, hold: fnum(prop(c, "holdTimer"))};
	}

	static function pack(body:Dynamic):String
	{
		var payload = Json.stringify(body);
		return Json.stringify({format: FORMAT, version: VERSION, checksum: Sha256.encode(payload), payload: payload});
	}

	static function unpack(text:String):Dynamic
	{
		try
		{
			var env:Dynamic = Json.parse(text);
			if (env == null || !Std.isOfType(env.payload, String) || !Std.isOfType(env.checksum, String)) return null;

			var payload:String = env.payload;
			if (!tolerant && Sha256.encode(payload) != env.checksum) return null;

			var body:Dynamic = Json.parse(payload);
			if (body == null) return null;

			var version:Int = body.version == null ? 0 : Std.int(body.version);
			if (version < MIN_VERSION || version > VERSION) return null;
			return body;
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function readFile(path:String):Dynamic
	{
		try
		{
			if (!FileSystem.exists(path) || FileSystem.isDirectory(path)) return null;
			return unpack(File.getContent(path));
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function read(path:String):Dynamic
	{
		recovered = false;

		var body = readFile(path);
		if (body != null) return body;

		body = readFile(path + ".bak");
		recovered = body != null;
		return body;
	}

	static function writeText(path:String, text:String):Bool
	{
		try
		{
			var dir = Path.directory(path);
			if (dir != "" && !FileSystem.exists(dir)) FileSystem.createDirectory(dir);

			var tmp = path + ".tmp";
			File.saveContent(tmp, text);

			if (readFile(tmp) == null)
			{
				FileSystem.deleteFile(tmp);
				return false;
			}

			var backup = path + ".bak";
			if (FileSystem.exists(path))
			{
				if (FileSystem.exists(backup)) FileSystem.deleteFile(backup);
				FileSystem.rename(path, backup);
			}

			FileSystem.rename(tmp, path);
			return true;
		}
		catch (e:Dynamic) {}
		return false;
	}

	static function apply(body:Dynamic):Bool
	{
		liveLoad = false;
		pendingScene = null;
		pendingRuntime = null;
		var live = findLive(body.token);
		if (!restoreProgress(body)) return false;

		if (body.play != null)
		{
			if (sameSong(body.play) && restoreInPlace(body.play, body.scene, body.runtime, live))
			{
				liveLoad = true;
				resume();
				pendingMusic = null;
				return true;
			}

			if (restorePlay(body.play))
			{
				pendingScene = body.scene;
				pendingRuntime = body.runtime;
				resume();
				pendingMusic = null;
				return true;
			}
		}
		else if (body.scene != null && FlxG.state != null && !Std.isOfType(FlxG.state, PlayState) && !Std.isOfType(FlxG.state, LoadingState))
		{
			if (GensSnapshot.restore(body.scene) > 1)
			{
				GensRuntime.restore(body.runtime, live, sceneSkip());
				GensMusic.restore(body.music);
				liveLoad = true;
				resume();
				pendingMusic = null;
				return true;
			}
		}

		var next = createState(body.stateClass);
		resume();
		pendingMusic = body.music;
		musicWait = MUSIC_DELAY;
		pendingScene = body.scene;
		pendingRuntime = body.runtime;
		sceneSettle = 0;
		sceneWait = SCENE_TIMEOUT;
		FlxG.switchState(next);
		return true;
	}

	static function sameSong(p:Dynamic):Bool
	{
		var pi = PlayState.instance;
		if (p == null || p.notes == null) return false;
		if (!Std.isOfType(FlxG.state, PlayState) || pi == null || pi.startingSong || pi.isDead || PlayState.SONG == null) return false;

		return Song.loadedSongName == Std.string(p.song)
			&& Difficulty.getFilePath() == Std.string(p.diffPath)
			&& Mods.currentModDirectory == Std.string(p.mod);
	}

	static function restoreInPlace(p:Dynamic, ?scene:Dynamic, ?runtime:Dynamic, ?live:LiveRuntime):Bool
	{
		var pi:Dynamic = PlayState.instance;
		if (pi == null) return false;

		try
		{
			applyTempo(pi, p);
			if (!restoreNotes(pi, p.notes)) return false;
			restoreEvents(pi, p.events);
			if (scene != null) GensSnapshot.restore(scene);

			var pos:Float = fnum(p.position);
			var music = FlxG.sound.music;
			if (music != null)
			{
				music.time = fnum(p.musicTime, pos);
				if (!music.playing) music.play();
			}

			for (name in ["vocals", "opponentVocals"])
			{
				var v:Dynamic = prop(pi, name);
				if (v == null || music == null) continue;
				try
				{
					v.time = music.time;
					if (!v.playing) v.play();
				}
				catch (e:Dynamic) {}
			}

			Conductor.songPosition = pos;
			applyPlayStats(PlayState.instance, p);
			applyLive(pi, p);
			GensRuntime.restore(runtime, live, sceneSkip());
			return true;
		}
		catch (e:Dynamic) {}
		return false;
	}

	static function applyTempo(pi:Dynamic, p:Dynamic):Void
	{
		try
		{
			if (p.bpm != null)
			{
				var bpm:Float = fnum(p.bpm);
				if (bpm > 0 && fnum(prop(Conductor, "bpm")) != bpm)
				{
					if (Reflect.field(Conductor, "changeBPM") != null)
						call(Conductor, "changeBPM", [bpm]);
					else
						put(Conductor, "bpm", bpm);
				}
			}

			if (p.speed != null) put(pi, "songSpeed", fnum(p.speed, 1));
		}
		catch (e:Dynamic) {}
	}

	static function restoreNotes(pi:Dynamic, list:Array<Dynamic>):Bool
	{
		var noteCls:Class<Dynamic> = Type.resolveClass("objects.Note");
		if (noteCls == null || list == null) return false;

		var fresh:Array<Dynamic> = [];
		try
		{
			var created:Map<String, Dynamic> = new Map();
			var chain:Map<String, Dynamic> = new Map();
			var last:Dynamic = null;

			for (r in list)
			{
				var sus:Bool = r.sus == true;
				var mp:Bool = r.mp == true;
				var t:Float = fnum(r.t);
				var d:Int = Std.int(r.d);
				var prev:Dynamic = last;
				var parent:Dynamic = null;
				var pk:String = Std.string(r.pk);

				if (sus)
				{
					parent = created.get(pk);
					if (parent == null) continue;
					prev = chain.exists(pk) ? chain.get(pk) : parent;
				}

				var n:Dynamic = Type.createInstance(noteCls, [t, d, prev, sus]);
				n.mustPress = mp;
				n.sustainLength = fnum(r.len);
				n.gfNote = r.gf == true;
				n.noAnimation = r.na == true;
				n.noteType = Std.string(r.type);
				n.scrollFactor.set();

				if (sus)
				{
					n.parent = parent;
					parent.tail.push(n);
					chain.set(pk, n);
				}
				else
					created.set(noteKey(t, d, mp, false), n);

				fresh.push(n);
				last = n;
			}
		}
		catch (e:Dynamic)
		{
			for (n in fresh)
				try
				{
					n.destroy();
				}
				catch (e2:Dynamic) {}
			return false;
		}

		var group:Dynamic = prop(pi, "notes");
		if (group != null)
		{
			var mem:Array<Dynamic> = group.members;
			if (mem != null)
				for (n in mem.copy())
					if (n != null)
					{
						n.kill();
						group.remove(n, true);
						n.destroy();
					}
			group.clear();
		}

		var un:Array<Dynamic> = prop(pi, "unspawnNotes");
		if (un == null) return false;
		for (n in un.copy())
			if (n != null)
				try
				{
					n.kill();
					n.destroy();
				}
				catch (e:Dynamic) {}
		un.splice(0, un.length);
		for (n in fresh) un.push(n);

		if (prop(pi, "unspawnNotesIndex") != null) put(pi, "unspawnNotesIndex", 0);
		return true;
	}

	static function restoreEvents(pi:Dynamic, list:Array<Dynamic>):Void
	{
		if (list == null) return;
		var ev:Array<Dynamic> = prop(pi, "eventNotes");
		if (ev == null) return;

		ev.splice(0, ev.length);
		for (e in list)
			ev.push({strumTime: fnum(e.t), event: Std.string(e.e), value1: Std.string(e.v1), value2: Std.string(e.v2)});
	}

	static function applyLive(pi:Dynamic, p:Dynamic):Void
	{
		if (pi == null || p == null) return;

		try
		{
			var c:Dynamic = p.cam;
			if (c != null)
			{
				var follow:Dynamic = prop(pi, "camFollow");
				if (follow != null)
				{
					follow.x = fnum(c.fx);
					follow.y = fnum(c.fy);
				}

				var game:Dynamic = prop(pi, "camGame");
				if (game != null)
				{
					game.scroll.x = fnum(c.sx);
					game.scroll.y = fnum(c.sy);
					game.zoom = fnum(c.zoom, 1);
				}

				var hud:Dynamic = prop(pi, "camHUD");
				if (hud != null) hud.zoom = fnum(c.hud, 1);

				put(pi, "defaultCamZoom", fnum(c.def, 1));
				put(pi, "isCameraOnForcedPos", c.forced == true);
			}
		}
		catch (e:Dynamic) {}

		if (p.zooming != null) put(pi, "camZooming", p.zooming == true);

		var st:Dynamic = p.steps;
		if (st != null)
		{
			if (st.step != null) put(pi, "curStep", Std.int(fnum(st.step)));
			if (st.beat != null) put(pi, "curBeat", Std.int(fnum(st.beat)));
			if (st.section != null) put(pi, "curSection", Std.int(fnum(st.section)));
			if (st.decStep != null) put(pi, "curDecStep", fnum(st.decStep));
			if (st.decBeat != null) put(pi, "curDecBeat", fnum(st.decBeat));
		}

		var chars:Dynamic = p.chars;
		if (chars != null)
		{
			applyChar(prop(pi, "boyfriend"), chars.bf);
			applyChar(prop(pi, "dad"), chars.dad);
			applyChar(prop(pi, "gf"), chars.gf);
		}

		for (name in ["playerStrums", "opponentStrums"])
		{
			var g:Dynamic = prop(pi, name);
			if (g == null) continue;
			try
			{
				var mem:Array<Dynamic> = g.members;
				if (mem != null)
					for (s in mem)
						if (s != null)
						{
							call(s, "playAnim", ["static", true]);
							put(s, "resetAnim", 0);
						}
			}
			catch (e:Dynamic) {}
		}
	}

	static function applyChar(c:Dynamic, s:Dynamic):Void
	{
		if (c == null || s == null) return;
		try
		{
			c.x = fnum(s.x);
			c.y = fnum(s.y);
			put(c, "holdTimer", fnum(s.hold));
			if (s.anim != null)
			{
				call(c, "playAnim", [Std.string(s.anim), true]);
				var cur = c.animation.curAnim;
				if (cur != null) cur.curFrame = Std.int(s.frame);
			}
		}
		catch (e:Dynamic) {}
	}

	static function tickRewind():Void
	{
		if (!rewindEnabled || busy || pendingMusic != null) return;

		var pi = PlayState.instance;
		if (!Std.isOfType(FlxG.state, PlayState) || pi == null || pi.startingSong || pi.paused || pi.isDead || pi.endingSong)
		{
			rewindTick = 0;
			return;
		}

		if (++rewindTick < REWIND_EVERY) return;
		rewindTick = 0;

		var play:Dynamic = capturePlay();
		if (play == null) return;

		play.runtime = GensRuntime.captureScripts();
		play.live = GensRuntime.captureLive(sceneSkip());

		if (rewindBuffer.length > 0 && Std.string(rewindBuffer[0].song) != Std.string(play.song)) rewindBuffer = [];

		rewindBuffer.push(play);
		if (rewindBuffer.length > REWIND_MAX) rewindBuffer.shift();
	}

	static function restoreProgress(body:Dynamic):Bool
	{
		var backup:Dynamic = Json.parse(Json.stringify(Save.data));
		var backupSlot:Int = Save.currentSlot;

		try
		{
			var want:Int = body.slot == null ? -1 : Std.int(body.slot);
			if (want >= 0 && want != Save.currentSlot) Save.changeSlot(want, true);

			fillProgress(body.progress);
			Main.flushProgress();
			return true;
		}
		catch (e:Dynamic) {}

		try
		{
			if (backupSlot >= 0 && backupSlot != Save.currentSlot) Save.changeSlot(backupSlot, false);
			fillProgress(backup);
		}
		catch (e:Dynamic) {}
		return false;
	}

	static function fillProgress(progress:Dynamic):Void
	{
		Save.clear();
		if (progress == null) return;
		for (key in Reflect.fields(progress))
			Save.set(key, Reflect.field(progress, key));
	}

	static function createState(name:Dynamic):FlxState
	{
		var className:String = name == null ? "" : Std.string(name);
		var unsafe = className == "" || className.indexOf("PlayState") >= 0 || className.indexOf("Charting") >= 0 || className.indexOf("Loading") >= 0;

		if (!unsafe)
		{
			try
			{
				var cls:Class<Dynamic> = Type.resolveClass(className);
				if (cls != null)
				{
					var made:Dynamic = Type.createInstance(cls, []);
					if (Std.isOfType(made, FlxState)) return cast made;
				}
			}
			catch (e:Dynamic) {}
		}

		return new Sonic3TitleStateV2();
	}

	static function restorePlay(p:Dynamic):Bool
	{
		try
		{
			var song:String = Std.string(p.song);
			Mods.currentModDirectory = Std.string(p.mod);
			PlayState.isStoryMode = p.story == true;
			PlayState.storyWeek = Std.int(p.week);
			PlayState.storyPlaylist = p.playlist;
			PlayState.storyDifficulty = Std.int(p.difficulty);
			PlayState.campaignScore = Std.int(p.campaignScore);
			PlayState.campaignMisses = Std.int(p.campaignMisses);
			PlayState.deathCounter = Std.int(p.deaths);
			PlayState.changedDifficulty = false;
			PlayState.chartingMode = false;
			PlayState.seenCutscene = true;
			if (p.diffList != null) Difficulty.list = p.diffList;
			if (PlayState.isStoryMode) WeekData.reloadWeekFiles(true);
			Song.loadFromJson(song + Std.string(p.diffPath), song);

			var pos:Float = p.position;
			PlayState.startOnTime = pos > 0 ? pos : 0;

			previousPlay = PlayState.instance;
			pendingPlay = p;
			playWait = PLAY_TIMEOUT;
			clearRewind();

			if (FlxG.sound.music != null) FlxG.sound.music.stop();
			LoadingState.prepareToSong();
			LoadingState.loadAndSwitchState(new PlayState(), false, false);
			return true;
		}
		catch (e:Dynamic)
		{
			clearPlay();
		}
		return false;
	}

	static function applyPlayStats(pi:PlayState, p:Dynamic):Void
	{
		try
		{
			pi.songScore = Std.int(p.score);
			pi.songHits = Std.int(p.hits);
			pi.songMisses = Std.int(p.misses);
			pi.combo = Std.int(p.combo);
			pi.totalPlayed = Std.int(p.played);
			pi.totalNotesHit = p.notesHit;

			var ratings:Array<Dynamic> = p.ratings;
			if (ratings != null)
				for (i in 0...ratings.length)
					if (i < pi.ratingsData.length) pi.ratingsData[i].hits = Std.int(ratings[i]);

			pi.health = p.health;
			pi.RecalculateRating(false, false);
		}
		catch (e:Dynamic) {}
	}

	static function keepLive(key:String, token:String):Void
		liveStore.set(key, {token: token, live: GensRuntime.captureLive(sceneSkip())});

	static function findLive(token:Dynamic):LiveRuntime
	{
		if (token == null) return null;
		for (entry in liveStore)
			if (entry.token == token) return entry.live;
		return null;
	}

	static function dropStale():Void
	{
		for (key in [for (k in liveStore.keys()) k])
			if (liveStore.get(key).live.owner != FlxG.state) liveStore.remove(key);

		if (rewindBuffer.length > 0 && rewindBuffer[0].live.owner != FlxG.state) clearRewind();
	}
}
