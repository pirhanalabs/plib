package plib.heaps.res;

class ResourceConfig
{
	public static function init()
	{
		hxd.res.Config.addExtension("csv", "plib.heaps.res.CsvResource");

		hxd.res.Config.addExtension("ini", "plib.heaps.res.IniResource");
	}
}
