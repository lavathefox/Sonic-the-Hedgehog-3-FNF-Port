package backend;

class Language
{
	public static var defaultLangName:String = 'English (US)';

	#if TRANSLATIONS_ALLOWED
	private static var phrases:Map<String, String> = [];
	#end

	public static function reloadPhrases()
	{
		#if TRANSLATIONS_ALLOWED
		phrases.clear();

		var langFile:String = ClientPrefs.data.language;
		var defaultLang:String = ClientPrefs.defaultData.language;

		if (!loadLanguage(langFile) && langFile != defaultLang)
		{
			phrases.clear();
			ClientPrefs.data.language = defaultLang;
			loadLanguage(defaultLang);
		}

		var alphaPath:String = getFileTranslation('images/alphabet');

		if (alphaPath.startsWith('images/'))
			alphaPath = alphaPath.substr('images/'.length);

		var pngPos:Int = alphaPath.indexOf('.png');

		if (pngPos > -1)
			alphaPath = alphaPath.substring(0, pngPos);

		AlphaCharacter.loadAlphabetData(alphaPath);
		#else
		AlphaCharacter.loadAlphabetData();
		#end
	}

	#if TRANSLATIONS_ALLOWED
	private static function loadLanguage(langFile:String):Bool
	{
		if (langFile == 'ESPANOL')
		{
			loadSpanishPhrases();
			return true;
		}

		var loadedText:Array<String> = Mods.mergeAllTextsNamed('data/$langFile.lang');

		if (loadedText == null)
			return false;

		var hasPhrases:Bool = false;

		for (num => line in loadedText)
		{
			var phrase:String = line.trim();

			if (num < 1 && !phrase.contains(':'))
			{
				phrases.set('language_name', phrase);
				continue;
			}

			if (phrase.length < 4 || phrase.startsWith('//'))
				continue;

			var n:Int = phrase.indexOf(':');

			if (n < 0)
				continue;

			var key:String = phrase.substr(0, n).trim().toLowerCase();
			var value:String = phrase.substr(n);

			n = value.indexOf('"');

			if (n < 0)
				continue;

			phrases.set(key, value.substring(n + 1, value.lastIndexOf('"')).replace('\\n', '\n'));
			hasPhrases = true;
		}

		return hasPhrases;
	}

	private static function loadSpanishPhrases():Void
	{
		var spanish:Map<String, String> = [
			'language_name' => 'Español',
			'yes' => 'Sí',
			'no' => 'No',
			'ok' => 'Aceptar',
			'cancel' => 'Cancelar',
			'confirm' => 'Confirmar',
			'back' => 'Atrás',
			'accept' => 'Aceptar',
			'reset' => 'Restablecer',
			'default' => 'Predeterminado',
			'on' => 'Activado',
			'off' => 'Desactivado',
			'story_mode' => 'Modo Historia',
			'freeplay' => 'Partida Libre',
			'options' => 'Opciones',
			'credits' => 'Créditos',
			'donate' => 'Donar',
			'mods' => 'Mods',
			'achievements' => 'Logros',
			'gallery' => 'Galería',
			'preferences' => 'Preferencias',
			'gameplay' => 'Jugabilidad',
			'controls' => 'Controles',
			'graphics' => 'Gráficos',
			'visuals' => 'Visuales',
			'language' => 'Idioma',
			'languages' => 'Idiomas',
			'notes' => 'Notas',
			'left' => 'Izquierda',
			'down' => 'Abajo',
			'up' => 'Arriba',
			'right' => 'Derecha',
			'ui' => 'Interfaz',
			'volume' => 'Volumen',
			'debug' => 'Depuración',
			'key_1' => 'Tecla 1',
			'key_2' => 'Tecla 2',
			'reset_to_default_keys' => 'Restablecer teclas',
			'fullscreen' => 'Pantalla completa',
			'framerate' => 'Velocidad de fotogramas',
			'antialiasing' => 'Antialiasing',
			'low_quality' => 'Baja calidad',
			'shaders' => 'Shaders',
			'cache_on_gpu' => 'Caché en GPU',
			'distractions' => 'Distracciones',
			'flashing_lights' => 'Luces parpadeantes',
			'camera_zooms' => 'Zoom de cámara',
			'combo_position' => 'Posición del combo',
			'time_bar' => 'Barra de tiempo',
			'downscroll' => 'Notas hacia abajo',
			'middlescroll' => 'Notas centradas',
			'ghost_tapping' => 'Ghost Tapping',
			'miss_sound' => 'Sonido al fallar',
			'botplay' => 'Botplay',
			'practice' => 'Práctica',
			'resume' => 'Continuar',
			'restart_song' => 'Reiniciar canción',
			'exit_to_menu' => 'Salir al menú',
			'exit' => 'Salir',
			'note_colors' => 'Colores de notas',
			'adjust_delay_and_combo' => 'Ajustar retraso y combo',
			'english' => 'Inglés',
			'portuguese' => 'Portugués',
			'spanish' => 'Español'
		];

		for (key => value in spanish)
			phrases.set(key, value);
	}

	inline static private function formatKey(key:String)
	{
		final hideChars = ~/[~&\\\/;:<>#.,'"%?!]/g;
		return hideChars.replace(key.replace(' ', '_'), '').toLowerCase().trim();
	}
	#end

	inline public static function getPhrase(key:String, ?defaultPhrase:String, values:Array<Dynamic> = null):String
	{
		#if TRANSLATIONS_ALLOWED
		var str:String = phrases.get(formatKey(key));

		if (str == null)
			str = defaultPhrase;
		#else
		var str:String = defaultPhrase;
		#end

		if (str == null)
			str = key;

		if (values != null)
		{
			for (num => value in values)
				str = str.replace('{${num + 1}}', value);
		}

		return str;
	}

	inline public static function getFileTranslation(key:String)
	{
		#if TRANSLATIONS_ALLOWED
		var str:String = phrases.get(key.trim().toLowerCase());

		if (str != null)
			key = str;
		#end

		return key;
	}

	#if LUA_ALLOWED
	public static function addLuaCallbacks(lua:State)
	{
		Lua_helper.add_callback(lua, "getTranslationPhrase", function(key:String, ?defaultPhrase:String, ?values:Array<Dynamic> = null)
		{
			return getPhrase(key, defaultPhrase, values);
		});

		Lua_helper.add_callback(lua, "getFileTranslation", function(key:String)
		{
			return getFileTranslation(key);
		});
	}
	#end
}
