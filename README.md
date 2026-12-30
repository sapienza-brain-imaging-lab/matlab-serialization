# Serialization Toolbox

Save MATLAB data and objects as JSON, XML and TSV, and read them back. Classes can choose how they are written. The toolbox also has functions to work with files and paths.

- [Data](#data)
- [Objects](#objects)
- [Files inside objects](#files-inside-objects)
- [TSV tables](#tsv-tables)
- [Paths and folders](#paths-and-folders)
- [Limits](#limits)

## Requirements

MATLAB R2024b or later. No other toolbox is needed.

## Data

```matlab
data = struct(name="Test", values=[1.5, 2.5]);

text = io.jsonencode(data, PrettyPrint=true)
data = io.jsondecode(text);

text = xmlencode(data, RootName="Data")
data = xmldecode(text);
```

Give a file name to write a file. To read it, give its name in place of the text:

```matlab
io.jsonencode(data, "data.json");
data = io.jsondecode("data.json");
```

In a structure to be written as XML, the fields whose name ends with `_XmlAttribute` become attributes.

## Objects

A class that inherits from `mixin.serializable` can be written and read. For example, in a file `Person.m`:

```matlab
classdef Person < mixin.serializable
	properties
		Name(1,1)	string
		Birth(1,1)	datetime = NaT
		Scores(1,:)	double
	end
end
```

```matlab
person = Person;
person.Name = "Ada";
person.Scores = [28, 30];

text = jsonencode(person)               % {"Name":"Ada","Scores":[28,30]}
person = io.jsondecode(text, "Person");

text = xmlencode(person);
person = xmldecode(text, "Person");
```

Properties are converted to the class that they declare. Those that have their default value are not written, and private and transient properties never are.

A class can change this with a constant property that points to a function:

```matlab
	properties (Constant, Access = private)
		customizeEncoding = @customizeEncoding
	end
```

```matlab
function customizeEncoding (info)
	info.RootName = "person";                               % the name of the XML element
	info.Property("Name").SerializedName = "name";
	info.Property("Name").SerializationMode = "attribute";  % only for XML
	info.Property("Birth").Enabled = false;                 % never written
end
```

## Files inside objects

`io.file` is a file that an object refers to. Its path is saved from the folder of the JSON or XML file, so that a folder can be moved with all that it contains:

```matlab
io.mkdir("study/data");
writelines("1 2 3", "study/data/values.txt");

file = io.file("study/data/values.txt");
jsonencode(file, "study/file.json");

movefile("study", "moved");
file = io.jsondecode("moved/file.json", "io.file");
readlines(file.fullName)
```

With `io.dirtags`, a tag can take the place of a folder that is not the same on all computers. MATLAB remembers it:

```matlab
io.dirtags.set("DATA", tempdir);
io.dirtags.apply("${DATA}/values.txt")
io.dirtags.remove("DATA");
```

## TSV tables

```matlab
data = table([1; NaN], ["a"; "b"], VariableNames=["number", "text"]);
writetsv(data, "data.tsv", missingData="n/a");
data = readtsv("data.tsv", missingData="n/a");
```

Use `convertNumbers=false` to read all columns as text, for example to keep the zeros of `"01"`.

## Paths and folders

| Function | What it does |
| --- | --- |
| `io.abspath`, `io.relpath` | Convert between relative and absolute paths |
| `io.isabsolute`, `io.isremote` | Tell if a path is absolute, or points to a remote file |
| `io.checkfile` | Set the extension of a file, check that it exists, or create its folder |
| `io.dir` | Lists the files and the folders in a folder |
| `io.mkdir`, `io.remove` | Create a folder with its parents, and remove files or folders |
| `io.tablecat` | Concatenates tables with different columns |

`mixin.comparable` gives a class of values `==`, `isequal`, `ismember` and `unique`, that compare all its public properties.

## Limits

- Without a class to convert to, JSON and XML do not say everything: a row becomes a column in JSON, and a column becomes a row in XML. Dates are read as text.
- XML cannot contain matrices: they give an error.
- Empty strings are read back as missing.
- JSON has no infinite numbers: `Inf` and `NaN` become `null`, that is read as `NaN`. With `ConvertInfAndNaN=false` they are written as they are, but other programs may not read them.
- The time zone of dates is lost.
- An XML file that contains an array of objects has one more element around them, and cannot be read back with `xmldecode`. Put the array in a property of another object.

## License

This project is licensed under the BSD 3-Clause License - see the [LICENSE](toolbox/LICENSE) file for details.
