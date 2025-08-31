classdef XmlEncodingOptions
	properties (Access = public)
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		MissingString(1,1)		string = missing
		RootName(1,1)			string {mustBeNonzeroLengthText} = "Root"
		ArrayElementName(1,1)	string = string(missing)
		AttributeSuffix(1,1)	string = "_XmlAttribute"
		TextContentSuffix(1,1)	string = "_XmlTextContent"
		Encoding(1,1)			string = "UTF-8"
		PrettyPrint(1,1)		logical = false
	end

	methods
		function this = XmlEncodingOptions (options)
			arguments
				options.?io.serialization.XmlEncodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end
