function value = xmldecode (text, className, options)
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