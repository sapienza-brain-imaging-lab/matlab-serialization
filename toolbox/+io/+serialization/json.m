classdef json < io.serialization.Formatter
	methods (Access = public)
		function this = json
			this.Format = "json";
			this.SupportDictionaries = true;
		end
	end

	methods (Access = protected)
		function str = serializeNodes (~, node, options)
			str = jsonencode(node.value, ...
				ConvertInfAndNaN=false, ...
				PrettyPrint=options.PrettyPrint);
		end

		function node = deserializeNodes (this, str, ~)
			options = io.serialization.EncodingOptions;
			options.Format = "json";
			encoder = io.serialization.Encoder(options);
			node = encode(encoder, jsondecode(str));
		end
	end
end