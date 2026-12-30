function value = xmldecode (text, className, options)
	%XMLDECODE   Read data from XML
	%   VALUE = XMLDECODE(TEXT) reads a structure from XML text, or from the XML file with this name.
	%
	%   VALUE = XMLDECODE(TEXT, CLASS) reads an object of this class.
	%
	%   XMLDECODE(..., NAME=VALUE) changes the options of IO.SERIALIZATION.XMLDECODINGOPTIONS.
	%
	%   See also XMLENCODE, IO.JSONDECODE, MIXIN.SERIALIZABLE

	arguments
		text(1,1)		string
		className(1,1)	string = string(missing)
		options.?io.serialization.XmlDecodingOptions
	end

	options = namedargs2cell(options);
	options = io.serialization.XmlDecodingOptions(options{:});
	decoder = io.serialization.XmlDecoder.decode(text, options);
	value = getValue(decoder, className);
end