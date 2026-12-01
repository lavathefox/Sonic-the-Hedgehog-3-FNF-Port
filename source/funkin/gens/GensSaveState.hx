package gens;

import backend.Conductor;
import backend.Difficulty;
import backend.Mods;
import backend.Song;
import backend.WeekData;
import flixel.FlxG;
import flixel.FlxState;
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
	public static inline var VERSION:Int = 2;
	public static inline var MIN_VERSION:Int = 1;

	static inline var FORMAT:String = "gens-state";
	static inline var PLAY_TIMEOUT:Int = 3600;
	static inline var MUSIC_DELAY:Int = 3;

	public static var tolerant:Bool = true;
	public static var busy(get, never):Bool;

	static var romFile:String = "";
	static var folderOf:Void->String = null;
	static var notify:String->Void = null;
	static var resume:Void->Void = null;

	static var pendingPlay:Dynamic = null;
	static var pendingMusic:Dynamic = null;
	static var previousPlay:PlayState = null;
	static var playWait:Int = 0;
	static var musicWait:Int = 0;
	static var recovered:Bool = false;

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
		try
		{
			return FileSystem.exists(file(slot));
		}
		catch (e:Dynamic) {}
		return false;
	}

	public static function info(slot:Int):StateInfo
	{
		if (!exists(slot)) return {exists: false, valid: false, label: ""};

		var body = read(file(slot));
		if (body == null) return {exists: true, valid: false, label: "corrupt"};

		return {exists: true, valid: true, label: describe(body)};
	}

	public static function save(slot:Int):Bool
	{
		if (!canCapture()) return say("CANNOT SAVE RIGHT NOW");
		var ok = write(file(slot));
		return say(ok ? "STATE " + slot + " SAVED" : "STATE " + slot + " SAVE FAILED", ok);
	}

	public static function saveAs(path:String):Bool
	{
		if (!canCapture()) return say("CANNOT SAVE RIGHT NOW");
		var name = Path.withoutDirectory(path).toUpperCase();
		var ok = write(path);
		return say(ok ? "STATE SAVED: " + name : "STATE SAVE FAILED", ok);
	}

	public static function load(slot:Int):Bool
	{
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
		return say(ok ? "STATE LOADED: " + label + (recovered ? " (BACKUP)" : "") : "STATE LOAD FAILED", ok);
	}

	public static function cancel():Void
	{
		clearPlay();
		pendingMusic = null;
	}

	public static function update():Void
	{
		if (pendingPlay != null)
		{
			var pi = PlayState.instance;
			if (--playWait <= 0)
				clearPlay();
			else if (pi != null && pi != previousPlay && Std.isOfType(FlxG.state, PlayState) && !pi.startingSong)
			{
				applyPlayStats(pi, pendingPlay);
				clearPlay();
			}
		}

		if (pendingMusic != null && --musicWait <= 0)
		{
			restoreMusic(pendingMusic);
			pendingMusic = null;
		}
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
		previousPlay = null;
	}

	static function canCapture():Bool
		return FlxG.state != null && !Std.isOfType(FlxG.state, LoadingState) && pendingPlay == null && pendingMusic == null;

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

		var music:Dynamic = null;
		if (FlxG.sound.music != null && FlxG.sound.music.playing)
			music = {time: FlxG.sound.music.time, volume: FlxG.sound.music.volume};

		return {
			version: VERSION,
			rom: romFile,
			time: Date.now().toString(),
			stateClass: cls,
			slot: Save.currentSlot,
			progress: Json.parse(Json.stringify(Save.data)),
			music: music,
			play: capturePlay()
		};
	}

	static function capturePlay():Dynamic
	{
		var pi = PlayState.instance;
		if (!Std.isOfType(FlxG.state, PlayState) || pi == null || pi.isDead || pi.endingSong || PlayState.SONG == null) return null;

		var ratings:Array<Int> = [];
		for (r in pi.ratingsData) ratings.push(r.hits);

		var pos:Float = Conductor.songPosition;
		if (pos < 0) pos = 0;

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
			score: pi.songScore,
			hits: pi.songHits,
			misses: pi.songMisses,
			combo: pi.combo,
			health: pi.health,
			played: pi.totalPlayed,
			notesHit: pi.totalNotesHit,
			ratings: ratings
		};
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

	static function write(path:String):Bool
	{
		try
		{
			var text = pack(capture());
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
		if (!restoreProgress(body)) return false;

		if (body.play != null && restorePlay(body.play))
		{
			resume();
			pendingMusic = null;
			return true;
		}

		var next = createState(body.stateClass);
		resume();
		pendingMusic = body.music;
		musicWait = MUSIC_DELAY;
		FlxG.switchState(next);
		return true;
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

	static function restoreMusic(m:Dynamic):Void
	{
		try
		{
			var music = FlxG.sound.music;
			if (music == null || m.time == null) return;
			if (m.time < music.length) music.time = m.time;
		}
		catch (e:Dynamic) {}
	}
}
