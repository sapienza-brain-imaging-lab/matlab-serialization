function [varargout] = jsonencode (data, fileName, options, args)
	arguments
		data
		fileName(1,1)	string = string(missing)
		options(1,1)	io.serialization.JsonEncodingOptions = io.serialization.JsonEncodingOptions
		args.?io.serialization.JsonEncodingOptions
	end

	fn = fieldnames(args);
	for i=1:length(fn)
		options.(fn{i}) = args.(fn{i});
	end

	encoder = io.serialization.JsonEncoder(options);
	str = encode(encoder, data, fileName);
	if nargout || ~(strlength(fileName) > 0)
		varargout{1} = str;
	end
end
