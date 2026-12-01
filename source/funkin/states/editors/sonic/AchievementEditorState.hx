package states.editors.sonic;

class AchievementEditorState extends SonicEditorBase
{
	override function setup()
	{
		editorName = 'Achievement Editor';
		fileName = 'achievement.json';
		fields = [
			fStr('name', 'Name', 'New Achievement'),
			fStr('desc', 'Description', ''),
			fBool('hidden', 'Hidden', false),
			fInt('maxScore', 'Max Score', 0, 0, 99999),
			fInt('maxDisplay', 'Max Display', 0, 0, 99999),
			fInt('index', 'Index', -1, -1, 999),
			fStr('song', 'Song', ''),
			fStr('week_nomiss', 'Week No Miss', ''),
			fStr('unlocksAfter', 'Unlocks After', '')
		];
	}

	override function getFileName():String
	{
		return str('name').toLowerCase().replace(' ', '_') + '.json';
	}
}
