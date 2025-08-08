function value = jsondecode (str, className, options)
	arguments
		str(1,1)			string
		className			string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		options.?io.serialization.DecodingOptions
	end

	options = namedargs2cell(options);
	value = io.serializer.decode(str, className, 'Format', 'json', options{:});
end
