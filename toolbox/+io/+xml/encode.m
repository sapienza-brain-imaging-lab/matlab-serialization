function str = encode (node, options)
	arguments
		node(1,1)					treenode
		options.Encoding(1,1)		string = "UTF-8"
		options.PrettyPrint(1,1)	logical = true
	end

	if options.PrettyPrint > 0
		cr = string(newline);
	else
		cr = "";
	end
	str = "<?xml version=""1.0"" options.Encoding=""" + options.Encoding + """?>" + cr;
	compile(node, 0);

	function compile (tree, level)
		children = tree.children;
		roles = string([children.role]);
		attributes = roles ~= "node";
		subnodes = children(roles == "node");
		if isempty(subnodes)
			textChild = find(roles == "value" & [children.valid], 1);
			if ~isempty(textChild)
				attributes(textChild) = false;
				textChild = children(textChild);
			end
		else
			textChild = treenode.empty;
		end
		attributes = children(attributes);
		attributes = attributes([attributes.valid]);

		str = str + blanks(options.PrettyPrint*level) + "<" + tree.name;
		if ~isempty(attributes)
			str = str + sprintf(' %s="%s"', [attributes.name; attributes.text]);
		end
		if isempty(subnodes) && isempty(textChild)
			value = tree.text;
			if strlength(value) > 0
				str = str + ">" + encodeValue(tree, value) + "</" + tree.name + ">" + cr;
			else
				str = str + "/>" + cr;
			end
		else
			str = str + ">";
			if ~isempty(subnodes)
				str = str + cr;
				for i=1:length(subnodes)
					compile(subnodes(i), level+1);
				end
				str = str + blanks(options.PrettyPrint*level) + "</" + tree.name + ">" + cr;
			elseif ~isempty(textChild)
				str = str + encodeValue(textChild, textChild.text) + "</" + tree.name + ">" + cr;
			end
		end
	end
end

function text = encodeValue (node, text)
	if node.type == "string" && node.mode == "manual"
		text = "<![CDATA[" + text + "]]>";
	else
		text = entity(text);
	end
end

function str = entity(str)
	str = replace(str, ["<",">","""","'","&"], ["&lt;","&gt;","&quot;","&apos;","&amp;"]);
end
