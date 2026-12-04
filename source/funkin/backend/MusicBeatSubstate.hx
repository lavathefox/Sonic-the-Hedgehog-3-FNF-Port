package backend;

import flixel.FlxSubState;

class MusicBeatSubstate extends FlxSubState
{
	static inline var MAX_SECTIONS_PER_UPDATE:Int = 1024;
	static inline var DEFAULT_SECTION_STEPS:Int = 16;

	public function new()
	{
		super();
	}

	private var curSection:Int = 0;
	private var stepsToDo:Int = 0;

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;

	private var curDecStep:Float = 0;
	private var curDecBeat:Float = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return Controls.instance;

	override function update(elapsed:Float)
	{
		if(!persistentUpdate) MusicBeatState.timePassedOnState += elapsed;
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep)
		{
			if(curStep > 0)
				stepHit();

			if(PlayState.SONG != null)
			{
				if (oldStep < curStep)
					updateSection();
				else
					rollbackSection();
			}
		}

		super.update(elapsed);
	}

	private function getSectionSteps():Int
	{
		var steps:Int = Math.round(getBeatsOnSection() * 4);
		return steps < 1 ? DEFAULT_SECTION_STEPS : steps;
	}

	private function updateSection():Void
	{
		if(stepsToDo < 1) stepsToDo = getSectionSteps();

		var processed:Int = 0;
		while(curStep >= stepsToDo && processed < MAX_SECTIONS_PER_UPDATE)
		{
			curSection++;
			stepsToDo += getSectionSteps();
			sectionHit();
			processed++;
		}
	}

	private function rollbackSection():Void
	{
		if(curStep < 0) return;

		var lastSection:Int = curSection;
		curSection = 0;
		stepsToDo = 0;
		for (i in 0...PlayState.SONG.notes.length)
		{
			if (PlayState.SONG.notes[i] != null)
			{
				stepsToDo += getSectionSteps();
				if(stepsToDo > curStep) break;

				curSection++;
			}
		}

		if(curSection > lastSection) sectionHit();
	}

	private function updateBeat():Void
	{
		curBeat = Math.floor(curStep / 4);
		curDecBeat = curDecStep/4;
	}

	private function updateCurStep():Void
	{
		var lastChange = Conductor.getBPMFromSeconds(Conductor.songPosition);

		var stepLength:Float = lastChange.stepCrochet;
		if (!(stepLength > 0)) stepLength = Conductor.stepCrochet;
		if (!(stepLength > 0)) return;

		var shit = ((Conductor.songPosition - ClientPrefs.data.noteOffset) - lastChange.songTime) / stepLength;
		curDecStep = lastChange.stepTime + shit;
		curStep = lastChange.stepTime + Math.floor(shit);
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
	}

	public function sectionHit():Void
	{
	}

	function getBeatsOnSection()
	{
		var val:Null<Float> = 4;
		if(PlayState.SONG != null && PlayState.SONG.notes[curSection] != null) val = PlayState.SONG.notes[curSection].sectionBeats;
		return val == null ? 4 : val;
	}
}
