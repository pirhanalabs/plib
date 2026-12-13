package plib.heaps.res;

import hxd.fs.FileEntry;
import hxd.res.Resource;
import plib.utils.Ini;

class IniResource extends Resource
{
	var data:IniDocument;

	public function new(entry:FileEntry)
	{
		super(entry);
		watch(invalidate);
	}

	function invalidate()
	{
		data = null;
	}

	public function toIni():IniDocument
	{
		if (data == null)
			data = Ini.parse(entry.getText());
		return data;
	}
}
