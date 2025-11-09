%SERIALIZABLE Mixin class for customizable object serialization
%   This abstract mixin class provides methods for serializing and deserializing
%   MATLAB objects to/from JSON and XML formats. Classes that inherit from this
%   mixin can customize how their instances are serialized.
%
%   Example:
%      classdef MyClass < mixin.serializable
%         % ... class implementation ...
%      end
%
%      obj = MyClass();
%      jsonStr = jsonencode(obj);           % Serialize to JSON
%      xmlStr = xmlencode(obj);             % Serialize to XML
%      obj2 = jsondecode(MyClass(), jsonStr); % Deserialize from JSON
%      obj3 = xmldecode(MyClass(), xmlStr);   % Deserialize from XML
%
%   See also XMLENCODE, XMLDECODE, JSONDECODE
classdef (HandleCompatible, Abstract) serializable
	methods (Access = public, Sealed)
		function [varargout] = jsonencode (this, fileName, options)
			%JSONENCODE Encode a MATLAB object into JSON format
			%   STR = JSONENCODE(OBJ) encodes the object OBJ into a JSON string STR
			%
			%   JSONENCODE(OBJ, FILENAME) encodes the object and saves it to the specified file
			%
			%   STR = JSONENCODE(OBJ, FILENAME, OPTIONS) uses the specified options for encoding
			%
			%   Input arguments:
			%   - OBJ: Object to encode (must inherit from mixin.serializable)
			%   - FILENAME: Optional string specifying the output file
			%   - OPTIONS: Optional name-value pairs for JsonEncodingOptions
			%
			%   Output arguments:
			%   - STR: Encoded JSON string (if no filename is specified or nargout > 0)
			arguments
				this			mixin.serializable
				fileName(1,1)	string = string(missing)
				options.?io.serialization.JsonEncodingOptions
			end

			options = namedargs2cell(options);
			options = io.serialization.JsonEncodingOptions(options{:});
			encoder = io.serialization.JsonEncoder.encode(this, fileName, options);
			str = write(encoder);
			if nargout || ~(strlength(encoder.Options.FileName) > 0)
				varargout{1} = str;
			end
		end

		function this = jsondecode (this, text, options)
			%JSONDECODE Decode a JSON string into a MATLAB object
			%   OBJ = JSONDECODE(TEMPLATE, TEXT) decodes the JSON string TEXT into an object
			%   of the same class as TEMPLATE
			%
			%   OBJ = JSONDECODE(TEMPLATE, TEXT, OPTIONS) uses the specified options for decoding
			%
			%   Input arguments:
			%   - TEMPLATE: Object template of the target class (must inherit from mixin.serializable)
			%   - TEXT: JSON string to decode
			%   - OPTIONS: Optional name-value pairs for JsonDecodingOptions
			%
			%   Output arguments:
			%   - OBJ: Decoded object of the template's class
			arguments
				this		mixin.serializable
				text(1,1)	string = string(missing)
				options.?io.serialization.JsonDecodingOptions
			end

			options = namedargs2cell(options);
			options = io.serialization.JsonDecodingOptions(options{:});
			decoder = io.serialization.JsonDecoder.decode(text, options);
			this = getValue(decoder, this);
		end

		function this = xmldecode (this, text, options)
			%XMLDECODE Decode an XML string into a MATLAB object
			%   OBJ = XMLDECODE(TEMPLATE, TEXT) decodes the XML string TEXT into an object
			%   of the same class as TEMPLATE
			%
			%   OBJ = XMLDECODE(TEMPLATE, TEXT, OPTIONS) uses the specified options for decoding
			%
			%   Input arguments:
			%   - TEMPLATE: Object template of the target class (must inherit from mixin.serializable)
			%   - TEXT: XML string to decode
			%   - OPTIONS: Optional name-value pairs for XmlDecodingOptions
			%
			%   Output arguments:
			%   - OBJ: Decoded object of the template's class
			arguments
				this		mixin.serializable
				text(1,1)		string
				options.?io.serialization.XmlDecodingOptions
			end

			options = namedargs2cell(options);
			options = io.serialization.XmlDecodingOptions(options{:});
			decoder = io.serialization.XmlDecoder.decode(text, options);
			this = getValue(decoder, this);
		end
	end

	methods (Access = ?io.serialization.Encoder, Sealed, Hidden)
		function mainEncodingEntryPoint (this, encoder)
			this.encodeObject(encoder);
		end
	end

	methods (Access = protected)
		function encodeObject (this, encoder)
			%ENCODEOBJECT Protected method for custom encoding behavior
			%   This method can be overridden by subclasses to customize how
			%   their instances are encoded. The default implementation uses
			%   the standard encoding process.
			%
			%   Input arguments:
			%   - this: Object being encoded
			%   - encoder: Encoder instance (JsonEncoder or XmlEncoder)
			encoder.encodeObject(this);
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden, Static)
		function this = mainEmptyEntryPoint (className)
			this = feval(className + ".emptyObject", className);
		end
	end

	methods (Access = protected, Static)
		function this = emptyObject (className)
			%EMPTYOBJECT Create an empty instance of a class
			%   OBJ = EMPTYOBJECT(CLASSNAME) creates an empty instance of the
			%   specified class. This method can be overridden by subclasses to
			%   customize empty object creation.
			%
			%   Input arguments:
			%   - CLASSNAME: String containing the name of the class
			%
			%   Output arguments:
			%   - OBJ: Empty instance of the specified class
			this = feval(className + ".empty");
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden, Static)
		function this = mainConstructingEntryPoint (decoder)
			this = feval(decoder.ClassName + ".constructObject", decoder);
		end
	end

	methods (Access = protected, Static)
		function this = constructObject (decoder, varargin)
			%CONSTRUCTOBJECT Create a new instance during deserialization
			%   OBJ = CONSTRUCTOBJECT(DECODER) creates a new instance
			%   of the class during deserialization. This method can be overridden
			%   by subclasses to customize object construction.
			%
			%   Input arguments:
			%   - DECODER: Decoder instance (JsonDecoder or XmlDecoder)
			%
			%   Output arguments:
			%   - OBJ: Newly constructed instance
			this = callConstructor(decoder, varargin{:});
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden)
		function this = mainDecodingEntryPoint (this, decoder)
			this = this.decodeObject(decoder);
		end
	end

	methods (Access = protected)
		function this = decodeObject (this, decoder)
			%DECODEOBJECT Protected method for custom decoding behavior
			%   OBJ = DECODEOBJECT(OBJ, DECODER) decodes the object properties
			%   from the decoder. This method can be overridden by subclasses
			%   to customize how their instances are decoded.
			%
			%   Input arguments:
			%   - this: Object being decoded
			%   - decoder: Decoder instance (JsonDecoder or XmlDecoder)
			%
			%   Output arguments:
			%   - OBJ: Decoded object instance
			this = decoder.decodeObject(this);
		end
	end
end
