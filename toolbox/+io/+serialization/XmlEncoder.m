classdef XmlEncoder < io.serialization.Encoder
	properties (GetAccess = public, SetAccess = ?io.serialization.Encoder)
		StructNodeName(1,1)		string = "struct"
		Encoding(1,1)			string = "UTF-8"
	end

	methods (Access = public)
		function this = XmlEncoder
			this.Format = "xml";
		end
	end

	methods (Access = protected)
		function node = encodeProperty (this, node, property, value)
			if property.XmlSerializationMode == "element"
				node = encodeProperty@io.serialization.Encoder(this, node, property, value);
			else
				if ischar(value) || isstring(value) || iscellstr(value)
					value = string(value);
					if ~isempty(this.MissingString)
						value(~(strlength(value) > 0)) = this.MissingString(1);
					end
				end
				if ~isempty(value) && (isnumeric(value) || isstring(value))
					if property.XmlSerializationMode == "attribute"
						node = addAttribute(node, property.SerializedName, value(1));
					elseif property.XmlSerializationMode == "text"
						node = setValue(node, value(1));
					end
				end
			end
		end

		function node = createRootNodes (this, obj, classInfo, ~)
			if ~isscalar(obj)
				error('The root node of an XML tree must be a scalar object.');
			end
			if strlength(classInfo.StructNodeName) > 0
				node = treenode(classInfo.StructNodeName);
			else
				node = treenode(this.StructNodeName);
			end
		end

		function node = createSubNodes (~, name, siz)
			node = repmat(treenode(name), siz);
		end

		function node = encodePrimitiveValue (~, node, name, value)
			if islogical(value)
				value = string(value);
			end
			for i=1:numel(value)
				node = addChild(node, name, value(i));
			end
		end

		function node = assignSubNodes(~, node, ~, subnode)
			node.children = [node.children, subnode];
		end

		function str = serializeNodes (this, node)
			str = encode(node, ...
				'Encoding',		this.Encoding, ...
				'PrettyPrint',	this.PrettyPrint);
		end

		function saveToFile (this, str, fileName)
			writelines(str, fileName, 'Encoding', this.Encoding);
		end
	end
end

