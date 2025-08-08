function [varargout] = writestruct (value, fileName, arg, options)
	arguments
		value
		fileName(1,1)		string = string(missing)
		arg.FileType(1,1)	string = "auto"
		options.?io.serialization.EncodingOptions
	end

	if strlength(fileName) > 0
		nout = nargout;
	else
		nout = max(nargout, 1);
	end
	options = namedargs2cell(options);
	if nout > 0
		[varargout{1:nout}] = io.serializer.encode(value, fileName, 'Format', arg.FileType, options{:});
	else
		io.serializer.encode(value, fileName, 'Format', arg.FileType, options{:});
	end
end