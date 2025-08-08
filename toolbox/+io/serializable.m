classdef (HandleCompatible, Abstract) serializable
	methods (Access = public, Sealed)
		function [varargout] = writestruct (this, fileName, arg, options)
			arguments
				this(1,:)						io.serializable
				fileName(1,1)					string = string(missing)
				arg.FileType(1,1)				string {mustBeMember(arg.FileType, ["auto","xml","json"])} = "auto"
				options.?io.serializer
			end

			if strlength(fileName) > 0
				format = matlab.io.internal.struct.write.detectFileType(fileName, arg.FileType);
				nout = nargout;
			else
				format = arg.FileType;
				if format == "auto"
					format = "xml";
				end
				nout = max(nargout, 1);
			end
			options = namedargs2cell(options);
			if nout > 0
				[varargout{1:nout}] = io.serializer.encode(this, fileName, 'Format', format, options{:});
			else
				io.serializer.encode(this, fileName, 'Format', format, options{:});
			end
		end

		function str = jsonencode (this, options)
			arguments
				this							io.serializable
				options.ConvertInfAndNaN(1,1)	logical = false
				options.PrettyPrint(1,1)		logical = true
			end

			str = io.serializer.encode(this, Format="json", PrettyPrint=options.PrettyPrint);
		end
	end

	methods (Access = ?io.serializer, Sealed)
		function encodeSerializableObjectArray (this)
			beforeEncoding(this);
			encodeObjectArray(this);
			afterEncoding(this);
		end
	end

	methods (Access = protected)
		function beforeEncoding (~)
		end

		function encodeObjectArray (this)
			for i=1:numel(this)
				encodeObject(this(i));
			end
		end

		function encodeObject (this)

		end

		function afterEncoding (~)
		end
	end
end
