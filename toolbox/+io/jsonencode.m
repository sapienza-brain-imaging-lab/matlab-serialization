function [varargout] = jsonencode (data, fileName, options)
	% Convert the data to JSON format

	arguments
		data
		fileName(1,1)	string = string(missing)
		options.?io.serialization.JsonEncodingOptions
	end


	options = namedargs2cell(options);
	options = io.serialization.JsonEncodingOptions(options{:});
	encoder = io.serialization.JsonEncoder.encode(data, fileName, options);
	str = write(encoder);
	if nargout || ~(strlength(encoder.Options.FileName) > 0)
		varargout{1} = str;
	end
end
