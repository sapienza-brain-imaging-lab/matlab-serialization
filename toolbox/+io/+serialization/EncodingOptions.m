classdef EncodingOptions
	properties (Access = public)
		Format(1,1)				string = "auto"
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		Encoding(1,1)			string = "UTF-8"
		MissingString(1,1)		string = missing
		RootName(1,1)			string {mustBeNonzeroLengthText} = "Root"
		AttributeField(1,1)		string = missing
		ValueField(1,1)			string = missing
		PrettyPrint(1,1)		logical = true
		EnableDictionaries(1,1)	logical = true
	end

	methods
		function this = EncodingOptions (options)
			arguments
				options.?io.serialization.EncodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end
