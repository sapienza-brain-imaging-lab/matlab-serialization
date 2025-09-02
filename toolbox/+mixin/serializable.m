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
