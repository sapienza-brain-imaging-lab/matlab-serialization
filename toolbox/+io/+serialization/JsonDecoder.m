classdef JsonDecoder < io.serialization.Decoder
	methods (Access = ?io.serialization.Dictionary)
		function this = JsonDecoder
			this.Format = "json";
		end
	end

	methods (Access = protected)
		function str = loadFromFile (~, fileName)
			str = fileread(fileName);
		end

		function node = deserializeNodes (~, str)
			node = jsondecode(str);
		end

		function value = decodeProperty (~, node, property)
			if ~property.Optional || isfield(node, property.SerializedName)
				value = node.(property.SerializedName);
				if ischar(value) || iscellstr(value) %#ok<ISCLSTR>
					value = string(value);
				end
			else
				value = missing;
			end
		end

		function node = dict2array(~, node, dictionaryKey)
			try
				key = node{1}.(dictionaryKey);
				singleton = ischar(key);
			catch
				singleton = false;
			end
			if ~singleton
				key = fieldnames(node{1});
				node = struct2cell(node{1});
				for i=1:length(node)
					node{i}.(dictionaryKey) = key{i};
				end
			end
		end
	end
end

