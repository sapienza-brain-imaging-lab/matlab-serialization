classdef SerializationOptions
	properties (Access = public)
		OutputFile(1,1)			string = string(missing)
		Format(1,1)				string = "auto"
		Encoding(1,1)			string = "UTF-8"
		PrettyPrint(1,1)		logical = true
		RootName(1,1)			string {mustBeNonzeroLengthText} = "Root"
	end

	methods
		function this = SerializationOptions (options)
			arguments
				options.?io.serialization.SerializationOptions
			end

			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end