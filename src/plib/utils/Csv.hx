package plib.utils;

/**
	Utility class for CSV file loading
**/
class Csv
{
	public static function parse(content:String, delimiter:String = ','):CsvTable
	{
		var records = parseRaw(content, delimiter);

		if (records.length == 0)
		{
			return new CsvTable([], []);
		}

		var headers = records.shift();
		headers = headers.map(header -> StringTools.trim(header));
		return new CsvTable(headers, records);
	}

	public static function parseRaw(content:String, delimiter:String = ','):Array<Array<String>>
	{
		var records:Array<Array<String>> = [];
		var row:Array<String> = [];
		var field = new StringBuf();

		var quoted = false;
		var closedQuote = false;
		var fieldStarted = false;

		var i = 0;

		// Skip UTF-8 BOM if present.
		if (content.charCodeAt(0) == 0xFEFF)
			i++;

		while (i < content.length)
		{
			var char = content.charAt(i);

			if (quoted)
			{
				if (char == '"')
				{
					if (content.charAt(i + 1) == '"')
					{
						field.add('"');
						i++;
					}
					else
					{
						quoted = false;
						closedQuote = true;
					}
				}
				else
				{
					field.add(char);
				}
			}
			else if (char == delimiter)
			{
				row.push(field.toString());

				field = new StringBuf();
				fieldStarted = false;
				closedQuote = false;
			}
			else if (char == '\n' || char == '\r')
			{
				row.push(field.toString());
				records.push(row);

				row = [];
				field = new StringBuf();

				fieldStarted = false;
				closedQuote = false;

				if (char == '\r' && content.charAt(i + 1) == '\n')
				{
					i++;
				}
			}
			else if (char == '"')
			{
				if (fieldStarted)
				{
					throw 'Unexpected quote at position ${i}';
				}

				quoted = true;
				fieldStarted = true;
			}
			else
			{
				field.add(char);
				fieldStarted = true;
			}

			i++;
		}

		if (quoted)
		{
			throw 'Unterminated quoted CSV field.';
		}

		if (fieldStarted || row.length > 0)
		{
			row.push(field.toString());
			records.push(row);
		}

		return records;
	}

	public static function stringify(table:CsvTable, delimiter:String = ',')
	{
		if (table.headers.length == 0)
		{
			return '';
		}

		var records = [table.headers];

		for (row in table)
		{
			records.push(row.getValues());
		}

		return stringifyRaw(records, delimiter);
	}

	public static function stringifyRaw(records:Array<Array<String>>, delimiter:String = ',')
	{
		return records.map(row ->
		{
			return row.map(value ->
			{
				return escapeField(value, delimiter);
			}).join(delimiter);
		}).join('\r\n');
	}

	private static function escapeField(value:String, delimiter:String)
	{
		if (value == "" || value.indexOf(delimiter) >= 0 || value.indexOf('"') >= 0 || value.indexOf('\n') >= 0 || value.indexOf('\r') >= 0)
		{
			return '"' + StringTools.replace(value, '"', '""') + '"';
		}

		return value;
	}
}

class CsvRow
{
	public final index:Int;

	var columns:Map<String, Int>;
	var values:Array<String>;

	public function new(index:Int, columns:Map<String, Int>, values:Array<String>)
	{
		this.index = index;
		this.columns = columns;
		this.values = values;
	}

	public function has(key:String)
	{
		return columns.exists(key);
	}

	public function isEmpty(key:String)
	{
		return StringTools.trim(getString(key)) == '';
	}

	public function getString(key:String):String
	{
		if (!columns.exists(key))
		{
			throw 'Unknown CSV column ${key}';
		}

		return values[columns.get(key)];
	}

	public function getInt(key:String):Int
	{
		var raw = StringTools.trim(getString(key));

		if (!~/^[+-]?[0-9]+$/.match(raw))
		{
			throw InvalidValue(key, "Int", raw);
		}

		var value = Std.parseInt(raw);

		if (value == null)
		{
			throw InvalidValue(key, "Int", raw);
		}

		return value;
	}

	public function getFloat(key:String):Float
	{
		var raw = StringTools.trim(getString(key));

		if (!~/^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?$/.match(raw))
			throw InvalidValue(key, "Float", raw);

		var value = Std.parseFloat(raw);

		if (!Math.isFinite(value))
			throw InvalidValue(key, "Float", raw);

		return value;
	}

	public function getBool(key:String):Bool
	{
		var raw = StringTools.trim(getString(key)).toLowerCase();

		return switch raw
		{
			case "true", "1": true;
			case "false", "0": false;
			default: throw InvalidValue(key, "Bool", raw);
		}
	}

	public function getEnum<T>(type:Enum<T>, key:String):T
	{
		var raw = StringTools.trim(getString(key));

		try
		{
			return Type.createEnum(type, raw);
		}
		catch (e:Dynamic)
		{
			throw InvalidValue(key, Type.getEnumName(type), raw);
		}
	}

	public function getArray(key:String, separator:String = "|"):Array<String>
	{
		var raw = StringTools.trim(getString(key));

		if (raw == "")
			return [];

		return raw.split(separator).map(value -> StringTools.trim(value));
	}

	public function getArrayAs<T>(key:String, convert:String->T, separator:String = "|"):Array<T>
	{
		return getArray(key, separator).map(convert);
	}

	public function getValues():Array<String>
	{
		return values.copy();
	}

	private function InvalidValue(key:String, expected:String, value:String)
	{
		return 'CSV row $index, column "$key": ' + 'Expected $expected, got "$value".';
	}
}

class CsvTable
{
	public var headers(default, null):Array<String>;
	public var length(get, never):Int;

	var columns:Map<String, Int> = [];
	var rows:Array<CsvRow> = [];

	public function new(headers:Array<String>, records:Array<Array<String>>)
	{
		this.headers = headers.copy();

		for (i in 0...headers.length)
		{
			var header = headers[i];

			if (header == "")
			{
				throw 'Empty CSV header at column ${i + 1}';
			}

			if (columns.exists(header))
			{
				throw 'Duplicate CSV header ${header}';
			}

			columns.set(header, i);
		}

		for (i in 0...records.length)
		{
			var record = records[i];

			if (record.length != headers.length)
			{
				throw 'CSV row ${i + 2}: Expects ${headers.length} cols -> got ${record.length}.';
			}

			rows.push(new CsvRow(i + 2, columns, record.copy()));
		}
	}

	public function get(index:Int):CsvRow
	{
		return rows[index];
	}

	public function hasColumn(key:String):Bool
	{
		return columns.exists(key);
	}

	public function iterator()
	{
		return rows.iterator();
	}

	public function map<T>(convert:CsvRow->T):Array<T>
	{
		return rows.map(convert);
	}

	public function filter(predicate:CsvRow->Bool)
	{
		return rows.filter(predicate);
	}

	public function toArray():Array<CsvRow>
	{
		return rows.copy();
	}

	inline function get_length():Int
	{
		return rows.length;
	}
}
