classdef DeserializationOptions
	properties (Access = public)
		Format(1,1)				string = "auto"
		Encoding(1,1)			string = "UTF-8"
	end

	methods
		function this = DeserializationOptions (options)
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