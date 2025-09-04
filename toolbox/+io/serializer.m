classdef (Abstract) serializer < handle
	properties (GetAccess = public, SetAccess = immutable, Transient)
		Format(1,1)		string
	end

	properties (GetAccess = public, SetAccess = protected, Transient)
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
		function [classInfo, property] = getClass (~, className)
			classInfo = io.serialization.Class.find(className);
			property = enabledProperties(classInfo);
		end
	end
end

