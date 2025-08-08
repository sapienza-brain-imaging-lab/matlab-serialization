classdef DecodingOptions
	properties (Access = public)
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		Encoding(1,1)			string = "UTF-8"
		MissingStrings(1,:)		string
	end

	methods
		function this = DecodingOptions (options)
			arguments
				options.?io.serialization.DecodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end