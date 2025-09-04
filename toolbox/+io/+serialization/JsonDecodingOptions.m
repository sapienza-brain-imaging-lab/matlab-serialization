classdef JsonDecodingOptions
	properties (Access = public)
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		MissingStrings(1,:)		string
		Encoding(1,1)			string = "UTF-8"
	end

	properties (GetAccess = public, SetAccess = ?io.serialization.Decoder)
		FileName(1,1)			string = missing
		Reloading(1,1)			logical = false
	end

	methods
		function this = JsonDecodingOptions (options)
			arguments
				options.?io.serialization.JsonDecodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end