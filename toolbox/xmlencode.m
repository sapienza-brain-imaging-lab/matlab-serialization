function [varargout] = xmlencode (data, fileName, options, args)
	% Convert the data to XML format

	arguments
		data
		fileName(1,1)	string = string(missing)
		options(1,1)	io.serialization.XmlEncodingOptions = io.serialization.XmlEncodingOptions
		args.?io.serialization.XmlEncodingOptions
	end

	fn = fieldnames(args);
	for i=1:length(fn)
		options.(fn{i}) = args.(fn{i});
	end

	encoder = io.serialization.XmlEncoder.encode(data, options);
	str = write(encoder, fileName);
	if nargout || ~(strlength(fileName) > 0)
		varargout{1} = str;
	end
end
