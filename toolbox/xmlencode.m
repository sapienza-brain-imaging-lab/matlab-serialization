function [varargout] = xmlencode (data, fileName, options)
	% Convert the data to XML format

	arguments
		data
		fileName(1,1)	string = string(missing)
		options.?io.serialization.XmlEncodingOptions
	end


	options = namedargs2cell(options);
	options = io.serialization.XmlEncodingOptions(options{:});
	encoder = io.serialization.XmlEncoder.encode(data, options);
	str = write(encoder, fileName);
	if nargout || ~(strlength(fileName) > 0)
		varargout{1} = str;
	end
end
