classdef json < io.serializer
	methods (Access = public)
		function this = json
			this.Format = "json";
			this.SupportDictionaries = true;
		end
	end

	methods (Access = protected)
		function str = serializeNodes (~, node, options)
			str = jsonencode(decode(io.decoder, node), ...
				ConvertInfAndNaN=false, ...
				PrettyPrint=options.PrettyPrint);
		end

		function node = deserializeNodes (~, str, ~)
			node = encode(io.encoder, jsondecode(str));
		end
	end
end