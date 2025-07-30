classdef serializer < handle & matlab.mixin.Heterogeneous
	properties (GetAccess = public, SetAccess = protected)
		Format(1,1)				string
	end

	properties (GetAccess = public, SetAccess = private)
		MissingString(1,:)		string
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd
		PrettyPrint(1,1)		logical = true
	end

	methods (Access = protected)
		function this = serializer
		end
	end

	methods (Static, Access = public)
		function reset
			io.serialization.Dictionary.reset();
		end
	end

	methods (Static, Access = ?io.serialization.Dictionary)
		function customizeSerialization (classInfo)
			feval(classInfo.Name + ".customizeSerialization", classInfo);
		end
	end

	methods (Static, Access = ?io.serializable)
		function this = getEncoder (format)
			this = io.serialization.Dictionary.getEncoder(format);
		end

		function this = getDecoder (format)
			this = io.serialization.Dictionary.getDecoder(format);
		end
	end

	methods (Access = protected)
		function initialize (this, options)
			this.MissingString(:) = [];
			this.ReferenceFolder = pwd;
			this.PrettyPrint = true;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end
