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

		function [varargout] = jsonencode (this, fileName, options)
			arguments
				this			io.serializable
				fileName(1,1)	string = string(missing)
				options.?io.serialization.JsonEncodingOptions
			end

			options = namedargs2cell(options);
			options = io.serialization.JsonEncodingOptions(options{:});
			encoder = io.serialization.JsonEncoder(options);
			str = encode(encoder, this, fileName);
			if nargout || ~(strlength(fileName) > 0)
				varargout{1} = str;
			end
		end
	end

	methods (Access = ?io.serialization.JsonEncoder, Sealed, Hidden)
		function value = encodeScalarObjectToJson (this, encoder)
			value = toJson(this, encoder);
		end
	end

	methods (Access = ?io.serialization.XmlEncoder, Sealed, Hidden)
		function encodeScalarObjectToXml (this, encoder)
			toXml(this, encoder);
		end
	end

	methods (Access = protected)
		function value = toJson (this, encoder)
			value = encodeScalarSerializableObject(encoder, this);
		end
	end

	methods (Access = protected)
		function toXml (this, encoder)
			encodeScalarSerializableObject(encoder, this);
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden, Static)
		function this = mainConstructingEntryPoint (decoder, className)
			this = feval(className + ".constructObject", decoder);
		end
	end

	methods (Access = protected, Static)
		function this = constructObject (decoder)
			this = callConstructor(decoder);
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden)
		function this = mainDecodingEntryPoint (this, decoder)
			this = this.decodeObject(decoder);
		end
	end

	methods (Access = protected)
		function this = decodeObject (this, decoder)
			this = decoder.decodeObject(this);
		end
	end
end
