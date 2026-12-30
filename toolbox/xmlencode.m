function [varargout] = xmlencode (data, fileName, options)
	%XMLENCODE   Write data as XML
	%   TEXT = XMLENCODE(DATA) writes a structure or an object as XML text.
	%
	%   XMLENCODE(DATA, FILE) writes it to a file.
	%
	%   XMLENCODE(..., NAME=VALUE) changes the options of IO.SERIALIZATION.XMLENCODINGOPTIONS.
	%
	%   See also XMLDECODE, IO.JSONENCODE, MIXIN.SERIALIZABLE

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
