function [varargout] = serialize (value, eoptions, soptions)
	arguments
		value
		eoptions.?io.serialization.EncodingOptions
		soptions.OutputFile(1,1)	string = string(missing)
		soptions.Format(1,1)		string = "auto"
		soptions.Encoding(1,1)		string = "UTF-8"
		soptions.PrettyPrint(1,1)	logical = true
	end

	eoptions = namedargs2cell(eoptions);
	eoptions = io.serialization.EncodingOptions(eoptions{:});
	soptions = namedargs2cell(soptions);
	soptions = io.serialization.SerializationOptions(soptions{:}, 'RootName', eoptions.RootName);
	
	hasFilename = strlength(soptions.OutputFile) > 0;
	if ~(strlength(soptions.Format) > 0) || soptions.Format == "auto"
		if hasFilename
			parts = split(soptions.OutputFile, '.');
			soptions.Format = parts(end);
		else
			error('io:serialization:noformat', 'You must specify the output format of the encoding process.');
		end
	end

	serializer = io.serializer.get(soptions.Format);
	if ~serializer.SupportDictionaries
		eoptions.EnableDictionaries = false;
	end

	encoder = io.serializer(eoptions);
	node = encode(encoder, value);

	value = serialize(serializer, node, soptions);
	if nargout || ~hasFilename
		varargout{1} = value;
	end
	if nargout > 1
		varargout{2} = node;
	end
end