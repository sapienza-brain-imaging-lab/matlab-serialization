function value = jsondecode (str, className, eoptions, soptions)
	arguments
		str(1,1)			string
		className			string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		eoptions.?io.serialization.DecodingOptions
		soptions.Encoding(1,1)	string = "UTF-8"
	end

	eoptions = namedargs2cell(eoptions);
	soptions = namedargs2cell(soptions);
	value = io.deserialize(str, className, 'Format', 'json', eoptions{:}, soptions{:});
end
