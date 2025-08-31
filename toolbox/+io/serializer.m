classdef (Abstract) serializer < handle
	properties (GetAccess = public, SetAccess = immutable, Transient)
		Format(1,1)		string
		Options
	end

	methods (Static, Access = public)
		function reset
			io.serialization.Class.reset();
		end
	end

	methods
		function this = serializer (format, options)
			this.Format = format;
			this.Options = options;
		end
	end

	methods (Access = protected, Sealed)
		function classInfo = getClass (~, className)
			classInfo = io.serialization.Class.find(className);
		end

		function properties = listProperties (~, classInfo)
			properties = cat(1, classInfo.PropertyList);
			properties(~[properties.Enabled]) = [];
			if isempty(properties), return; end

			[~,j] = unique([properties.SerializedName], 'stable', 'last');
			properties = properties(j);
		end
	end
end

