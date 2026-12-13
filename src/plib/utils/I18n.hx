package plib.utils;

import plib.types.Signal;

class I18n
{
	public static var language:String = 'en';
	public static var fallback:String = 'en';

	public static final onLanguageChanged:Signal<String> = new Signal();

	private static final translations:Map<String, String> = [];

	public static function loadStringCSV(data:String)
	{
		var csv = Csv.parse(data);
		translations.clear();

		for (i in 1...csv.length)
		{
			var row = csv.get(i);

			var key = row.getString('key');
			var en = row.getString(fallback);

			if (language != 'en' && row.has(language))
			{
				var lg = row.getString(language);
				if (lg != '')
				{
					translations.set(key, lg);
					continue;
				}
			}

			// defaults to en lang.
			translations.set(key, en);
		}

		onLanguageChanged.dispatch(language);
	}

	public static function getString(id:String)
	{
		return translations.get(id);
	}
}
