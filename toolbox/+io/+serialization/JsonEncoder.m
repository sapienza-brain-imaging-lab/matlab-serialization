classdef JsonEncoder < io.serialization.Encoder
	properties (GetAccess = public, SetAccess = ?io.serializer)
		ConvertInfAndNaN(1,1)		logical = true
	end

	methods (Access = ?io.serialization.Dictionary)
		function this = JsonEncoder
			this.Format = "json";
		end
	end

	methods (Access = protected)
		function node = createRootNodes (~, obj, ~, ~)
			node = cell(size(obj));
		end

		function node = createSubNodes (~, ~, siz)
			node = cell(siz);
		end

		function node = encodePrimitiveValue (~, node, name, value)
			node{1}.(name) = value;
		end

		function node = assignSubNodes(~, node, name, subnode)
			node{1}.(name) = subnode;
		end

		function node = array2dict(~, node, dictionaryKey)
			value = [cellfun(@(x)x.(dictionaryKey), node, UniformOutput=false);
				cellfun(@(x)rmfield(x,dictionaryKey), node, UniformOutput=false)];
			node = {struct(value{:})};
		end

		function str = serializeNodes (this, node)
			if isscalar(node)
				node = node{1};
			end
			str = jsonencode(node, ...
				'ConvertInfAndNaN', this.ConvertInfAndNaN, ...
				'PrettyPrint',		this.PrettyPrint);
		end

		function saveToFile (~, str, fileName)
			writelines(str, fileName);
		end
	end
end

