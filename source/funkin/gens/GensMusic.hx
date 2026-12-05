package gens;

import backend.Paths;
import flixel.FlxG;
import openfl.media.Sound;
import openfl.utils.Assets;

@:access(flixel.sound.FlxSound)
class GensMusic
{
	static var sound:Sound = null;
	static var key:String = null;

	public static function track():Void
	{
		var music = FlxG.sound.music;
		if (music == null || music._sound == sound) return;
		sound = music._sound;
		key = lookup(sound);
	}

	public static function capture():Dynamic
	{
		var music = FlxG.sound.music;
		if (music == null || !music.playing) return null;
		track();
		return {key: key, time: music.time, volume: music.volume, looped: music.looped, loopTime: music.loopTime};
	}

	public static function restore(m:Dynamic):Void
	{
		if (m == null || m.time == null) return;
		try
		{
			track();
			if (m.key != null && (m.key != key || FlxG.sound.music == null))
			{
				var next = Paths.soundFromKey(m.key);
				if (next != null)
				{
					FlxG.sound.playMusic(next, m.volume, m.looped != false);
					if (FlxG.sound.music.fadeTween != null) FlxG.sound.music.fadeTween.cancel();
					sound = next;
					key = m.key;
				}
			}

			var music = FlxG.sound.music;
			if (music == null) return;
			if (!music.playing) music.play();
			if (m.volume != null) music.volume = m.volume;
			if (m.looped != null) music.looped = m.looped;
			if (m.loopTime != null) music.loopTime = m.loopTime;
			if (m.time < music.length) music.time = m.time;
		}
		catch (e:Dynamic) {}
	}

	static function lookup(wanted:Sound):String
	{
		if (wanted == null) return null;

		for (name => value in Paths.currentTrackedSounds)
			if (value == wanted) return name;

		var cached:Dynamic = Reflect.field(Assets.cache, "sound");
		if (cached != null)
		{
			var map:Map<String, Sound> = cast cached;
			for (name => value in map)
				if (value == wanted) return name;
		}
		return null;
	}
}
