function [varargout] = readstruct (value, className, arg, options)
	arguments
		value
		className			string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		arg.FileType(1,1)	string {mustBeMember(arg.FileType, ["auto","xml","json"])} = "auto"
		options.?io.serialization.DecodingOptions
	end

	options = namedargs2cell(options);
	[varargout{1:nargout}] = io.serializer.decode(value, className, 'Format', arg.FileType, options{:});
end