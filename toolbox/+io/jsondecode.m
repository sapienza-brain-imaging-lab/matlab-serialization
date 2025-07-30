function obj = jsondecode (str, className, options)
	arguments
		str(1,1)						string
		className						string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		options.MissingString(1,:)		string = string.empty
		options.ReferenceFolder(1,1)	string {mustBeFolder} = pwd
	end

	if isempty(className)
		obj = jsondecode(str);
	else
		options = namedargs2cell(options);
		obj = io.serializable.jsondecode(str, className, options{:});
	end
end