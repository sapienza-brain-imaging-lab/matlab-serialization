function value = jsondecode (text, className, options)
	arguments
		text(1,1)			string
		className(1,1)		string = string(missing)
		options.?io.serialization.JsonDecodingOptions
	end

	options = namedargs2cell(options);
	options = io.serialization.JsonDecodingOptions(options{:});
	decoder = io.serialization.JsonDecoder.decode(text, options);
	value = getValue(decoder, className);
end
