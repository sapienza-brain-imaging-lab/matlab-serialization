function [varargout] = xmlencode (data, fileName, options)
	% Convert the data to XML format

	arguments
		data
		fileName(1,1)	string = string(missing)
		options.?io.serialization.XmlEncodingOptions
	end


	options = namedargs2cell(options);
	options = io.serialization.XmlEncodingOptions(options{:});
	encoder = io.serialization.XmlEncoder.encode(data, fileName, options);
	str = write(encoder);
	if nargout || ~(strlength(encoder.Options.FileName) > 0)
		varargout{1} = str;
	end
end
