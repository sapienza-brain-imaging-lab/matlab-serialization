function obj = readstruct (filename, className, options)
	arguments
		filename(1,1)						string {mustBeNonzeroLengthText}
		className							string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
		options.FileType(1,1)				string {mustBeMember(options.FileType, ["auto","xml","json"])}
		options.StructNodeName(1,1)			string
		options.StructSelector(1,1)			string
		options.DateLocale(1,1)				string
		options.WebOptions(1,1)				weboptions
		options.ParsingMode(1,1)			string
		options.AllowComments(1,1)			logical
		options.AllowInfAndNaN(1,1)			logical
		options.AllowTrailingCommas(1,1)	logical
		options.RegisteredNamespaces(1,:)	string
		options.MissingString(1,:)			string = string.empty
		options.ReferenceFolder(1,1)		string {mustBeFolder} = pwd
	end

	options = namedargs2cell(options);
	if isempty(className)
		obj = readstruct(filename, options{:});
	else
		obj = io.serializable.readstruct(filename, className, options{:});
	end
end
