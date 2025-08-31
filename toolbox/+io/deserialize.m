function [decoded, varargout] = deserialize (value, className, doptions, soptions)
	arguments
		value
		className				string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		doptions.?io.serialization.DecodingOptions
		soptions.Format(1,1)	string = "auto"
		soptions.Encoding(1,1)	string = "UTF-8"
	end

	doptions = namedargs2cell(doptions);
	doptions = io.serialization.DecodingOptions(doptions{:});
	soptions = namedargs2cell(soptions);
	soptions = io.serialization.DeserializationOptions(soptions{:});

	hasFilename = false;
	if ischar(value) || iscellstr(value) || isstring(value)
		fileName = string(value);
		if isscalar(fileName) && isfile(fileName)
			hasFilename = true;
		end
	end
	if ~(strlength(soptions.Format) > 0) || soptions.Format == "auto"
		if hasFilename
			parts = split(fileName, '.');
			soptions.Format = parts(end);
		elseif isa(value, 'io.serialization.Node')
			soptions.Format = "json";
		else
			error('io:serialization:noformat', 'You must specify the format of the value to be decoded.');
		end
	end

	serializer = io.serializer.get(soptions.Format);

	if hasFilename
		[node, value] = load(serializer, fileName, soptions);
	else
		node = deserialize(serializer, value, soptions);
	end

	decoder = io.serializer(doptions);
	decoded = decode(decoder, node, className);
	if nargout > 1
		varargout{1} = node;
	end
	if nargout > 2
		varargout{2} = value;
	end
end
