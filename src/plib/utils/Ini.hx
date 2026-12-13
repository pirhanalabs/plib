package plib.utils;

using StringTools;

class IniSection
{
	public var name(default, null):String;

	var values:Map<String, String> = [];
	var keys:Array<String> = [];

	public function new(name:String)
	{
		this.name = name;
	}

	public function has(key:String):Bool
	{
		return values.exists(key);
	}

	public function isEmpty(key:String):Bool
	{
		return StringTools.trim(getString(key)) == "";
	}

	public function getString(key:String, ?fallback:String)
	{
		if (!has(key))
		{
			if (fallback != null)
			{
				return fallback;
			}

			throw 'Unknown INI key ${key} in section ${name}';
		}

		return values.get(key);
	}

	public function getInt(key:String, ?fallback:Int)
	{
		if (!has(key) && fallback != null)
		{
			return fallback;
		}

		var raw = StringTools.trim(getString(key));

		if (!~/^[+-]?[0-9]+$/.match(raw))
			throw InvalidValue(key, "Int", raw);

		var value = Std.parseInt(raw);

		if (value == null)
			throw InvalidValue(key, "Int", raw);

		return value;
	}

	public function getFloat(key:String, ?fallback:Float):Float
	{
		if (!has(key) && fallback != null)
			return fallback;

		var raw = StringTools.trim(getString(key));

		if (!~/^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?$/.match(raw))
			throw InvalidValue(key, "Float", raw);

		var value = Std.parseFloat(raw);

		if (!Math.isFinite(value))
			throw InvalidValue(key, "Float", raw);

		return value;
	}

	public function getBool(key:String, ?fallback:Bool):Bool
	{
		if (!has(key) && fallback != null)
			return fallback;

		var raw = StringTools.trim(getString(key)).toLowerCase();

		return switch raw
		{
			case "true", "1": true;
			case "false", "0": false;
			default: throw InvalidValue(key, "Bool", raw);
		}
	}

	public function getEnum<T>(type:Enum<T>, key:String, ?fallback:T):T
	{
		if (!has(key) && fallback != null)
			return fallback;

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

		return raw.split(separator)
			.map(value -> StringTools.trim(value));
	}

	public function getArrayAs<T>(key:String, convert:String->T, separator:String = "|"):Array<T>
	{
		return getArray(key, separator).map(convert);
	}

	public function setString(key:String, value:String):Void
	{
		key = StringTools.trim(key);

		if (key == "" || key.indexOf("=") != -1 || key.indexOf("\n") != -1 || key.indexOf("\r") != -1 || key.startsWith("[") || key.startsWith("#")
			|| key.startsWith(";"))
		{
			throw 'Invalid INI key "$key".';
		}

		if (value.indexOf("\n") != -1 || value.indexOf("\r") != -1)
		{
			throw 'INI values cannot contain line breaks.';
		}

		if (!has(key))
			keys.push(key);

		values.set(key, value.trim());
	}

	public function setInt(key:String, value:Int):Void
	{
		setString(key, Std.string(value));
	}

	public function setFloat(key:String, value:Float):Void
	{
		if (!Math.isFinite(value))
			throw 'Invalid INI Float value "$value".';

		setString(key, Std.string(value));
	}

	public function setBool(key:String, value:Bool):Void
	{
		setString(key, value ? "true" : "false");
	}

	public function setEnum<T:EnumValue>(key:String, value:T):Void
	{
		if (Type.enumParameters(value).length != 0)
			throw "Parameterized enums are not supported.";

		setString(key, Type.enumConstructor(value));
	}

	public function setArray(key:String, value:Array<String>, separator:String = "|"):Void
	{
		setString(key, value.join(separator));
	}

	public function remove(key:String):Bool
	{
		if (!values.remove(key))
			return false;

		keys.remove(key);

		return true;
	}

	public function getKeys():Array<String>
	{
		return keys.copy();
	}

	public function map<T>(convert:IniSection->T):T
	{
		return convert(this);
	}

	function InvalidValue(key:String, expected:String, value:String):String
	{
		return 'INI section "$name", key "$key": ' + 'Expected $expected, got "$value".';
	}
}

class IniDocument
{
	public var global(default, null):IniSection;
	public var length(get, never):Int;

	var sections:Map<String, IniSection> = [];
	var names:Array<String> = [];

	public function new()
	{
		global = new IniSection('');
	}

	public function has(name:String)
	{
		return sections.exists(name);
	}

	public function get(name:String):IniSection
	{
		return sections.get(name);
	}

	public function getOrCreate(name:String):IniSection
	{
		if (has(name))
		{
			return get(name);
		}
		return create(name);
	}

	public function create(name:String)
	{
		name = StringTools.trim(name);

		if (name == "" || name.indexOf("[") != -1 || name.indexOf("]") != -1 || name.indexOf("\n") != -1 || name.indexOf("\r") != -1)
		{
			throw 'Invalid INI section name ${name}';
		}

		if (has(name))
		{
			throw '${name} already exists.';
		}

		var section = new IniSection(name);
		sections.set(name, section);
		names.push(name);
		return section;
	}

	public function remove(name:String)
	{
		if (!sections.remove(name))
		{
			return false;
		}

		names.remove(name);
		return true;
	}

	public function getNames():Array<String>
	{
		return names.copy();
	}

	public function toArray():Array<IniSection>
	{
		return names.map(name -> sections.get(name));
	}

	public function iterator()
	{
		return toArray().iterator();
	}

	public function map<T>(convert:IniSection->T)
	{
		return toArray().map(convert);
	}

	public function filter(predicate:IniSection->Bool)
	{
		return toArray().filter(predicate);
	}

	inline function get_length():Int
	{
		return names.length;
	}
}

class Ini
{
	public static function parse(content:String):IniDocument
	{
		var document = new IniDocument();
		var section = document.global;

		// Remove BOM.
		if (content.charCodeAt(0) == 0xFEFF)
			content = content.substr(1);

		var lines = ~/\r\n|\n|\r/g.split(content);

		for (i in 0...lines.length)
		{
			var line = lines[i].trim();
			var lineNumber = i + 1;

			if (line == "")
				continue;

			// Ignore comments.
			if (line.startsWith(";") || line.startsWith("#"))
				continue;

			if (line.startsWith("["))
			{
				if (!line.endsWith("]"))
					throw 'Malformed INI section at line $lineNumber.';

				var name = line.substring(1, line.length - 1).trim();

				section = document.create(name);

				continue;
			}

			var separator = line.indexOf("=");

			if (separator == -1)
				throw 'Malformed INI property at line $lineNumber.';

			var key = line.substring(0, separator).trim();
			var value = line.substring(separator + 1).trim();

			if (key == "")
				throw 'Empty INI key at line $lineNumber.';

			if (section.has(key))
			{
				throw 'Duplicate INI key "$key" ' + 'in section "${section.name}" ' + 'at line $lineNumber.';
			}

			section.setString(key, value);
		}

		return document;
	}

	public static function parseAs<T>(content:String, convert:IniDocument->T):T
	{
		return convert(parse(content));
	}

	public static function stringify(document:IniDocument):String
	{
		var blocks:Array<String> = [];

		var globalLines = stringifySection(document.global);

		if (globalLines.length > 0)
			blocks.push(globalLines.join("\n"));

		for (section in document)
		{
			var lines:Array<String> = ['[${section.name}]'];

			for (line in stringifySection(section))
				lines.push(line);

			blocks.push(lines.join("\n"));
		}

		return blocks.join("\n\n");
	}

	static function stringifySection(section:IniSection):Array<String>
	{
		return section.getKeys().map(key ->
		{
			var value = section.getString(key);

			return '$key = $value';
		});
	}

	public static function fromObject<T>(object:T):IniDocument
	{
		var document = new IniDocument();
		writeObject(document, object, "");
		return document;
	}

	static function writeObject(document:IniDocument, object:Dynamic, path:String)
	{
		var section = path == "" ? document.global : document.getOrCreate(path);

		for (key in Reflect.fields(object))
		{
			var value = Reflect.field(object, key);

			switch (Type.typeof(value))
			{
				case TNull:
					continue;
				case TObject:
					var childPath = path == "" ? key : '${path}.${key}';
					writeObject(document, value, childPath);
				default:
					writeValue(section, key, value);
			}
		}
	}

	static function writeValue(section:IniSection, key:String, value:Dynamic)
	{
		switch (Type.typeof(value))
		{
			case TClass(String):
				section.setString(key, value);
			case TInt:
				section.setInt(key, value);
			case TFloat:
				section.setFloat(key, value);
			case TBool:
				section.setBool(key, value);
			case TClass(Array):
				var array:Array<Dynamic> = cast value;
				section.setArray(key, array.map(element -> Std.string(element)));
			case TEnum(_):
				section.setEnum(key, value);
			default:
				throw 'Unsupported INI value ${value}';
		}
	}

	public static function stringifyObject<T>(object:T):String
	{
		return stringify(fromObject(object));
	}
}
