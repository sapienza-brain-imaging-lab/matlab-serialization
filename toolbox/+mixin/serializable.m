classdef (HandleCompatible, Abstract) serializable
	methods (Access = public, Sealed)
		function [varargout] = jsonencode (this, fileName, options)
			arguments
				this			mixin.serializable
				fileName(1,1)	string = string(missing)
				options.?io.serialization.JsonEncodingOptions
			end

			options = namedargs2cell(options);
			options = io.serialization.JsonEncodingOptions(options{:});
			encoder = io.serialization.JsonEncoder.encode(this, options);
			str = write(encoder, fileName);
			if nargout || ~(strlength(fileName) > 0)
				varargout{1} = str;
			end
		end

		function this = jsondecode (this, text, options)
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
			encoder.encodeObject(this);
		end
	end

	methods (Access = ?io.serialization.Decoder, Sealed, Hidden, Static)
		function this = mainConstructingEntryPoint (decoder, className)
			if isempty(decoder)
				this = feval(className + ".emptyObject", className);
			else
				this = feval(className + ".constructObject", decoder);
			end
		end
	end

	methods (Access = protected, Static)
		function this = emptyObject (className)
			this = feval(className + ".empty");
		end

		function this = constructObject (decoder, varargin)
			this = decoder.callConstructor(varargin{:});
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
