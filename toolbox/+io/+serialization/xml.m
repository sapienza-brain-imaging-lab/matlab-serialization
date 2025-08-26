classdef xml < io.serialization.Formatter
	methods (Access = public)
		function this = xml
			this.Format = "xml";
			this.SupportDictionaries = false;
		end
	end

	methods (Access = protected)
		function str = serializeNodes (~, node, options)
			if length(node) > 1
				root = io.serialization.EncodedNode(options.RootName);
				copy(node, root);
				node = root;
			end

			if options.PrettyPrint > 0
				cr = string(newline);
			else
				cr = "";
			end
			str = "<?xml version=""1.0"" encoding=""" + options.Encoding + """?>" + cr;
			compile(node, 0);

			function compile (tree, level)
				children = tree.children;
				roles = string([children.serializationMode]);
				attributes = roles ~= "node";
				subnodes = children(roles == "node");
				if isempty(subnodes)
					textChild = find(roles == "value" & [children.valid], 1);
					if ~isempty(textChild)
						attributes(textChild) = false;
						textChild = children(textChild);
					end
				else
					textChild = io.serialization.EncodedNode.empty;
				end
				attributes = children(attributes);
				attributes = attributes([attributes.valid]);

				str = str + blanks(options.PrettyPrint*level) + "<" + tree.name;
				if ~isempty(attributes)
					txt = encodeEntity([attributes.text]);
					str = str + sprintf(' %s="%s"', [attributes.name; txt]);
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

		function node = deserializeNodes (~, xmlString, ~)
			xmlString = char(xmlString);

			%- Initialize nodes
			node			= io.serialization.EncodedNode.empty;

			%- Remove prolog and white space characters from the XML string
			%xmlString		= normalize(xmlString);
			spaceChar		= isspace(xmlString);
			openChar		= find(xmlString == '<');
			closeChar		= find(xmlString == '>');
			closePi			= strfind(xmlString, '?>');
			closeComment	= strfind(xmlString, '-->');
			closeCdata		= strfind(xmlString, ']]>');

			%- Initialize the XML tree
			frag			= struct('start', prolog(), 'end', '');

			%- Parse the XML string
			compile(frag);

			function frag = compile (frag)
				while true
					tagStart = nextOpenChar(frag.start);
					if isempty(tagStart)
						return
					elseif tagStart > frag.start
						if all(spaceChar(frag.start:tagStart-1))
							%- Only white spaces: ignore
							frag.start = tagStart;
						else
							%- Character data
							setNodeValue(node(end), "auto", strtrim(decodeEntity(xmlString(frag.start:tagStart-1))));
							frag.start = tagStart;
						end
					elseif length(xmlString) > frag.start && xmlString(frag.start+1) == '?'
						%- Processing instruction
						close = closePi(find(closePi >= frag.start, 1));
						if isempty(close)
							warning('xml:parsewarning', '[XML] Tag <? opened but not closed.')
						else
							% Ignore the contents
							frag.start = close+2;
						end
					elseif length(xmlString) > frag.start + 4 && strcmp(xmlString(frag.start+1:frag.start+3), '!--')
						%- Comment
						close = closeComment(find(closeComment >= frag.start, 1));
						if isempty(close)
							warning('xml:parsewarning', '[XML] Tag <!-- opened but not closed.')
						else
							% Ignore the contents
							frag.start = close+3;
						end
					elseif length(xmlString) > frag.start + 9 && strcmp(xmlString(frag.start+1:frag.start+8), '![CDATA[')
						%- Literal data
						close = closeCdata(find(closeCdata >= frag.start, 1));
						if isempty(close)
							warning('xml:parsewarning', '[XML] Tag <![CDATA[ opened but not closed.')
						else
							setNodeValue(node(end), "string", xmlString(frag.start+9:close-1));
							frag.start = close+3;
						end
					else
						%- A tag element (empty (<.../>) or not)
						if ~isempty(frag.end)
							endmk = ['/' frag.end '>'];
						else
							endmk = '/>';
						end
						if strcmp(xmlString(frag.start+1:frag.start+length(frag.end)+2),endmk) || ...
								strcmp(strip(xmlString(frag.start+1:frag.start+length(frag.end)+2)),endmk)
							frag.start = frag.start + length(frag.end)+3;
							return
						else
							frag = tag_element(frag);
						end
					end
				end
			end

			function setNodeValue (node, type, value)
				if isempty(node.children)
					if type ~= "auto"
						node.type = type;
					end
					node.value = value;
				else
					valueNode = addChild(node, "value");
					if type ~= "auto"
						valueNode.type = type;
					end
					valueNode.value = value;
					valueNode.serializationMode = "value";
				end
			end

			function frag = tag_element (frag)
				close = nextCloseChar(frag.start);
				if isempty(close)
					error('xml:parseerror', '[XML] Tag < opened but not closed.');
				end

				empty = strcmp(xmlString(close-1:close),'/>');
				if empty
					close = close - 1;
				end
				startTag = xmlString(frag.start+1:close-1);
				nextSpace = find(isspace(startTag), 1);
				if isempty(nextSpace)
					name = startTag;
					attribs = '';
				else
					name = startTag(1:nextSpace-1);
					attribs = startTag(nextSpace+1:end);
				end
				if isempty(node)
					node = io.serialization.EncodedNode(name);
				else
					node(end+1) = addChild(node(end), name);
				end
				node(end).serializationMode = "node";
				if ~isempty(attribs)
					parseAttributes(node(end), attribs);
				end
				if empty
					frag.start = close+2;
				else
					contents = struct('start', close+1, 'end', name);
					contents = compile(contents);
					frag.start = contents.start;
				end
				if length(node) > 1
					node(end) = [];
				end
			end

			function b = prolog
				%- Initialize beginning index of elements tree
				b = 1;

				%- Initial tag
				if isempty(openChar)
					error('xml:noxml', '[XML] No tag found.')
				end
				start = openChar(1);

				%- Header (<?xml version="1.0" ... ?>)
				if strcmpi(xmlString(start:start+2),'<?x')
					if ~isempty(closePi)
						b = closePi(1) + 2;
					else
						warning('xml:parsewarning', '[XML] Header tag incomplete.')
					end
				end

				%- Doctype (<!DOCTYPE type ... [ declarations ]>)
				start = nextStr('<!DOCTYPE',b);  % length('<!DOCTYPE') = 9
				if ~isempty(start)
					close = nextCloseChar(start+9);
					if ~isempty(close)
						b = close + 1;
						dp = nextChar('[',start+9);
						if (~isempty(dp) && dp < b)
							k = nextStr(']>',start+9);
							if ~isempty(k)
								b = k + 2;
							else
								warning('xml:parsewarning', '[XML] Tag [ in DOCTYPE opened but not closed.')
							end
						end
					else
						warning('xml:parsewarning', '[XML] Tag DOCTYPE opened but not closed.')
					end
				end
			end

			function k = nextOpenChar (i)
				k = openChar(find(openChar >= i, 1));
			end

			function k = nextCloseChar (i)
				k = closeChar(find(closeChar >= i, 1));
			end

			function k = nextChar (p, i)
				k = find(xmlString(i:end) == p, 1) + i-1;
			end

			function k = nextStr (p, i)
				k = strfind(xmlString(i:end),p) + i-1;
				if length(k) > 1
					k = k(1);
				end
			end
		end
	end
end

function text = encodeValue (node, text)
	if node.type == "string" && node.mode == "manual"
		text = "<![CDATA[" + text + "]]>";
	else
		text = encodeEntity(text);
	end
end

function k = nextCharIn (s, p, i)
	k = find(s(i:end) == p, 1) + i-1;
end

function parseAttributes (node, str)
	%- Initialize attributs
	%- Look for 'key="value"' substrings
	while true
		eq = nextCharIn(str,'=',1);
		if isempty(str) || isempty(eq), return; end
		id = sort([nextCharIn(str,'"',1), nextCharIn(str,'''',1)]); id=id(1);
		nextid = sort([nextCharIn(str,'"',id+1),nextCharIn(str,'''',id+1)]); nextid=nextid(1);
		key = strtrim(str(1:(eq-1)));
		val = decodeEntity(str((id+1):(nextid-1)));
		str = str((nextid+1):end);
		attr = addChild(node, key, val);
		attr.serializationMode = "attribute";
	end
end

function str = normalize(str) %#ok<DEFNU>
	% Find white characters (space, newline, carriage return, tabs, ...)
	i = find(isspace(str));
	str(i) = ' ';
	% replace several white characters by only one
	if ~isempty(i)
		j = i - [i(2:end) i(end)];
		str(i(j == -1)) = [];
	end
end

function str = strip(str)
	str(isspace(str)) = '';
end

function str = encodeEntity(str)
	str = replace(str, ["<",">","""","'","&"], ["&lt;","&gt;","&quot;","&apos;","&amp;"]);
end

function str = decodeEntity (str)
	str = replace(str, ["&lt;","&gt;","&quot;","&apos;","&amp;"], ["<",">","""","'","&"]);
end
