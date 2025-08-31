classdef JsonEncodingOptions
	properties (Access = public)
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		MissingString(1,1)		string = missing
		EncodeAsArray(1,1)		logical = false
		Encoding(1,1)			string = "UTF-8"
		PrettyPrint(1,1)		logical = false
		ConvertInfAndNaN(1,1)	logical = true
	end

	methods
		function this = JsonEncodingOptions (options)
			arguments
				options.?io.serialization.JsonEncodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end
