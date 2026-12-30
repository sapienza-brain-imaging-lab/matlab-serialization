function [varargout] = jsonencode (data, fileName, options)
	%IO.JSONENCODE   Write data as JSON
	%   TEXT = IO.JSONENCODE(DATA) writes a structure or an object as JSON text.
	%
	%   IO.JSONENCODE(DATA, FILE) writes it to a file.
	%
	%   IO.JSONENCODE(..., NAME=VALUE) changes the options of IO.SERIALIZATION.JSONENCODINGOPTIONS.
	%
	%   See also IO.JSONDECODE, XMLENCODE, MIXIN.SERIALIZABLE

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
