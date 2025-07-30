classdef XmlDecoder < io.serialization.Decoder
	methods (Access = public)
		function this = XmlDecoder
			this.Format = "xml";
		end
	end

	methods (Access = protected)
		function str = loadFromFile (~, fileName)
			str = fileread(fileName);
		end

		function node = deserializeNodes (~, str)
			node = io.xml.decode(str);
		end

		function value = decodeProperty (~, node, property)
			if property.XmlSerializationMode == "attribute"
				if property.Numeric
					value = attributeValue(node, property.SerializedName);
				else
					value = attributeText(node, property.SerializedName);
				end
			elseif property.XmlSerializationMode == "text"
				if property.Numeric
					value = node.value;
				else
					value = node.text;
				end
			else
				value = childValues(node, property.SerializedName);
				try %#ok<TRYNC>
					value = [value{:}];
				end
			end
		end
	end
end