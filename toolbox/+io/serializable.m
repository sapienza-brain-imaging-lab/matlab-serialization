classdef (HandleCompatible, Abstract) serializable
	methods (Access = public, Sealed)
		function [varargout] = writestruct (this, fileName, arg)
			arguments
				this(1,:)					io.serializable
				fileName(1,1)				string = string(missing)
				arg.FileType(1,1)			string {mustBeMember(arg.FileType, ["auto","xml","json"])} = "auto"
				arg.PrettyPrint(1,1)		logical = true
				arg.StructNodeName(1,1)		string = "struct"
				arg.AttributeSuffix(1,1)	string = "Attribute"
				arg.PreserveInfAndNan(1,1)	logical = true
			end

			hasFilename = strlength(fileName) > 0;
			if hasFilename
				format = matlab.io.internal.struct.write.detectFileType(fileName, arg.FileType);
			else
				format = arg.FileType;
				if format == "auto"
					format = "xml";
				end
			end
			nout = max(nargout, 1);

			[out{1:nout}] = io.serialize(this, ...
				RootName = arg.StructNodeName, ...
				AttributeField = arg.AttributeSuffix, ...
				OutputFile = fileName, ...
				Format = format, ...
				PrettyPrint = arg.PrettyPrint);

			if nargout > 0 || ~hasFilename
				varargout = out;
			end
		end

		function str = jsonencode (this, arg)
			arguments
				this							io.serializable
				arg.ConvertInfAndNaN(1,1)	logical = false
				arg.PrettyPrint(1,1)		logical = true
			end

			str = io.serialize(this, ...
				Format = "json", ...
				PrettyPrint = arg.PrettyPrint);
		end
	end

	methods (Access = ?io.serialization.ObjectEncoder, Sealed, Hidden)
		function encodeScalarSerializableObject (this, encoder)
			encodeObject(this, encoder);
		end
	end

	methods (Access = protected)
		function encodeObject (~, encoder)
			encodeScalarObject(encoder);
		end
	end

	methods (Access = ?io.serialization.ObjectDecoder, Sealed, Hidden, Static)
		function this = decodeScalarSerializableObject (decoder, className)
			this = feval(className + ".constructObject", decoder);
			this = decodeObject(this, decoder);
		end
	end

	methods (Access = protected, Static)
		function this = constructObject (decoder)
			this = constructScalarObject(decoder);
		end
	end

	methods (Access = protected)
		function this = decodeObject (this, decoder)
			this = decodeScalarSerializableObject(decoder, this);
		end
	end
end
