package plib.heaps.res;

import hxd.res.Resource;
import plib.utils.Csv;

class CsvResource extends Resource
{
	var data:CsvTable;

	public function invalidate()
	{
		data = null;
	}

	public function toCsv(delimiter:String):CsvTable
	{
		if (data == null)
			data = Csv.parse(entry.getText(), delimiter);
		return data;
	}
}
