classdef (Sealed) XmlDecoder < io.serialization.Decoder
	properties (GetAccess = public, SetAccess = private, Dependent)
		Name
		Attributes
		HasTextValue
		Children
	end

	properties (Access = private, Transient)
		children		= 0
		textValue		= 0
		attributeNames	= 0
		attributeValues
	end

	methods (Access = public, Static)
		function this = load (fileName, options)
			arguments
				fileName(1,1)	string {mustBeFile}
				options(1,1)	io.serialization.XmlDecodingOptions = io.serialization.XmlDecodingOptions
			end

			parser = matlab.io.xml.dom.Parser;
			parser.Configuration.Comments = false;
			document = parseFile(parser, fileName);
			this = io.serialization.XmlDecoder(getDocumentElement(document), options);
		end

		function this = decode (text, options)
			arguments
				text(1,1)		string
				options(1,1)	io.serialization.XmlDecodingOptions = io.serialization.XmlDecodingOptions
			end

			parser = matlab.io.xml.dom.Parser;
			parser.Configuration.Comments = false;
			document = parseString(parser, text);
			this = io.serialization.XmlDecoder(getDocumentElement(document), options);
		end
	end

	methods (Access = private)
		function this = XmlDecoder (node, options)
			arguments
				node(1,:)		matlab.io.xml.dom.Element
				options(1,1)	io.serialization.XmlDecodingOptions = io.serialization.XmlDecodingOptions
			end

			this = this@io.serialization.Decoder("xml", options);
			if isempty(node)
				this(:) = [];
			elseif isscalar(node)
				this.node = node;
			else
				this.node = node(1);
				this = repmat(this, size(node));
				for i=2:length(node)
					this(i) = io.serialization.XmlDecoder(node(i), options);
				end
			end
		end
	end

	methods
		function name = get.Name (this)
			name = string(this.node.TagName);
		end

		function attributes = get.Attributes (this)
			cacheAttributes(this);
			attributes = this.attributeNames;
		end

		function value = getAttributeValue (this, name, dataType)
			arguments
				this(:,1)		io.serialization.XmlDecoder
				name(1,:)		string {mustBeNonzeroLengthText}
				dataType(1,1)	string = string(missing)
			end

			arrayfun(@(n)cacheAttributes(n), this);
			value = repmat(string(missing), length(this), length(name));
			for i=1:length(this)
				[ex,idx] = ismember(name, this(i).attributeNames);
				value(i,ex) = this(i).attributeValues(idx(ex));
			end
			[value, valid] = convertTextElement(value, dataType);
			j = find(~valid, 1);
			if ~isempty(j)
				[n,a] = ind2sub(size(value), j);
				error('io:xmlnode:invalidconversion', 'Cannot convert attribute "%s" of node "%s" to a %s.', name(a), this(n).Name, dataType);
			end
		end

		function flag = get.HasTextValue (this)
			cacheTextValue(this);
			flag = ~ismissing(this.textValue);
		end

		function value = getTextValue (this, dataType)
			arguments
				this(:,1)		io.serialization.XmlDecoder
				dataType(1,1)	string = string(missing)
			end

			arrayfun(@(n)cacheTextValue(n), this);
			value = [this.textValue];
			[value, valid] = convertTextElement(value, dataType);
			j = find(~valid, 1);
			if ~isempty(j)
				error('io:xmlnode:invalidconversion', 'Cannot convert text value of node "%s" to a %s.', this(j).Name, dataType);
			end
		end

		function children = get.Children (this)
			cacheChildren(this);
			children = this.children;
		end

		function children = getChildren (this, name, constraint)
			arguments
				this(1,:)		io.serialization.XmlDecoder
				name(1,1)		string {mustBeNonzeroLengthText}
				constraint(1,1)	string {mustBeMember(constraint, ["none", "nonempty", "scalar", "scalarOrEmpty"])} = "none"
			end

			if isempty(this)
				children = io.serialization.XmlDecoder.empty;
			elseif isscalar(this)
				children = findNodeChildren(this, name, constraint);
			else
				children = arrayfun(@(n)findNodeChildren(n, name, constraint), this, UniformOutput=false);
				if constraint == "scalar"
					children = cat(2, children{:});
				end
			end
		end

		function value = getValue (this, dataType)
			arguments
				this(1,:)		io.serialization.XmlDecoder
				dataType(1,1)	string = missing
			end


			if any(dataType == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
				value = getTextValue(this, "number");
				if dataType ~= "double"
					value = feval(dataType, value);
				end
			elseif any(dataType == ["string","logical","number","datetime","duration","function_handle"])
				value = getTextValue(this, dataType);
			elseif dataType == "cell"
				value = getNodeValues(this);
				if ~iscell(value)
					value = num2cell(value);
				end
			elseif any(dataType == ["struct","table"])
				value = getNodeValues(this);
				if ~isstruct(value)
					error('io:xmlnode:convertToStruct', 'Cannot convert these nodes into a structure array.');
				end
				if dataType == "table"
					value = struct2table(value);
				end
			elseif strlength(dataType) > 0
				value = decodeObjectArray(this, dataType);
			else
				value = getNodeValues(this);
			end
		end

		function T = table (this)
			Name = [this.Name]'; %#ok<PROP>
			Attributes = arrayfun(@(n)length(n.Attributes), this)'; %#ok<PROP>
			HasTextValue = [this.HasTextValue]'; %#ok<PROP>
			Children = arrayfun(@(n)length(n.Children), this)'; %#ok<PROP>
			T = table(Name, Children, Attributes, HasTextValue); %#ok<PROP>
		end

		function disp (this)
			if numel(this) > 1
				disp(table(this));
			else
				builtin('disp', this);
			end
		end
	end

	methods (Access = private)
		function cacheAttributes (this)
			if isequal(this.attributeNames, 0)
				attributeNodes = getAttributes(this.node);
				this.attributeNames = strings(1, attributeNodes.Length);
				this.attributeValues = this.attributeNames;
				for i = 1:attributeNodes.Length
					attribute = item(attributeNodes, i-1);
					this.attributeNames(i) = string(attribute.Name);
					this.attributeValues(i) = string(attribute.Value);
				end
				this.attributeValues(ismember(this.attributeValues, this.Options.MissingStrings)) = missing;
			end
		end

		function cacheTextValue (this)
			if isequal(this.textValue, 0)
				textChildren = this.node.Children(arrayfun(@(n)any(n.getNodeType == [3,4]), this.node.Children));
				if isempty(textChildren)
					this.textValue = missing;
				else
					this.textValue = join(string(strtrim({textChildren.TextContent})), '');
					if strlength(this.textValue) == 0 || any(this.textValue == this.Options.MissingStrings)
						this.textValue = missing;
					end
				end
			end
		end

		function cacheChildren (this)
			if isequal(this.children, 0)
				nodeChildren = this.node.Children(arrayfun(@(n)n.getNodeType == 1, this.node.Children));
				if isempty(nodeChildren)
					this.children = io.serialization.XmlDecoder.empty;
				else
					this.children = io.serialization.XmlDecoder(nodeChildren, this.Options);
				end
			end
		end

		function children = findNodeChildren (this, name, constraint)
			cacheChildren(this);
			children = this.children(strcmp([this.children.Name], name));
			if constraint == "nonempty" && isempty(children)
				error('io:xmlnode:nochildren', 'Expected at least one child with tag "%s", but found none.', name);
			elseif constraint == "scalar" && ~isscalar(children)
				error('io:xmlnode:noscalarchild', 'Expected exactly one child with tag "%s", but found %d.', name, length(children));
			elseif constraint == "scalarOrEmpty" && length(children) > 1
				error('io:xmlnode:noscalaroremptychild', 'Expected exactly zero or one children with tag "%s", but found %d.', name, length(children));
			end
		end

		function value = getNodeValues (this)
			if isempty(this)
				value = [];
			elseif isscalar(this)
				value = getNodeValue(this);
			else
				value = arrayfun(@(n)getNodeValue(n), this, UniformOutput=false);
				if all(cellfun(@isscalar, value))
					try %#ok<TRYNC>
						value = cat(2, value{:});
					end
				end
			end
		end

		function value = getNodeValue (this)
			cacheAttributes(this);
			cacheTextValue(this);
			cacheChildren(this);
			hasAttributes = ~isempty(this.attributeNames);
			hasChildren = ~isempty(this.children);
			if hasAttributes || hasChildren
				value = struct;
				name = this.attributeNames + this.Options.AttributeSuffix;
				for i=1:length(this.attributeNames)
					value.(name(i)) = convertValue(this.attributeValues(i), "guess");
				end
				if this.HasTextValue
					value.(this.Options.TextContentName) = getTextValue(this);
				end
				if hasChildren
					[propname, ~, idx] = unique([this.children.Name], "stable");
					for i=1:length(propname)
						value.(propname{i}) = getValue(this.Children(idx == i));
					end
				end
			elseif this.HasTextValue
				value = getTextValue(this);
			else
				value = missing;
			end
		end
	end

	methods (Access = protected)
		function this = beforeDecodingObjectArray (this)
		end

		function [value, found] = decodeProperty (this, property)
			value = missing;
			found = true;
			if property.SerializationMode == "text"
				if this.HasTextValue
					value = getTextValue(this, property.DataType);
				elseif property.Optional
					found = false;
				else
					error('io:decoder:noprop', "Property '%s' not found in object of class '%s'.", property.SerializedName, this.classInfo(end));
				end
			elseif property.SerializationMode == "attribute"
				cacheAttributes(this);
				if any(this.attributeNames == property.SerializedName)
					value = getAttributeValue(this, property.SerializedName, property.DataType);
				elseif property.Optional
					found = false;
				else
					error('io:decoder:noprop', "Property '%s' not found in object of class '%s'.", property.SerializedName, this.classInfo(end));
				end
			else
				if strlength(property.ArrayElementName) > 0
					child = getChildren(this, property.SerializedName, "scalar");
					if property.Optional
						child = getChildren(child, property.ArrayElementName);
						found = ~isempty(child);
					else
						child = getChildren(child, property.ArrayElementName, "nonempty");
					end
				elseif property.Optional
					child = getChildren(this, property.SerializedName);
					found = ~isempty(child);
				else
					child = getChildren(this, property.SerializedName, "nonempty");
				end
				if found
					value = getValue(child, property.DataType);
				end
			end
		end
	end
end

function [value, valid] = convertTextElement (value, dataType)
	if any(dataType == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
		[value, valid] = convertValue(value, "number");
		if dataType ~= "double"
			value = feval(dataType, value);
		end
	elseif any(dataType == ["string","logical","number","datetime","duration","function_handle"])
		[value, valid] = convertValue(value, dataType);
	elseif strlength(dataType) > 0
		error('io:xmlnode:texttype', 'The %s data type is not supported for node text values.', dataType);
	else
		[value, valid] = convertValue(value, "guess");
	end
end

function [value, valid] = convertValue (str, dataType)
	switch dataType
		case "string"
			value = str;
			valid = true(size(str));
		case "logical"
			value = double(str);
			value(strcmpi(str, "true")) = 1;
			value(strcmpi(str, "false")) = 0;
			valid = ismember(value, [0,1]);
			value = value == 1;
		case "number"
			value = double(str);
			valid = ~isnan(value) | strcmpi(str, "nan");
		case "datetime"
			try
				value = datetime(str);
				valid = true(size(str));
			catch ME
				valid = false(size(str));
			end
		case "duration"
			try
				value = duration(str);
				valid = true(size(str));
			catch ME
				valid = false(size(str));
			end
		case "function_handle"
			value = cell(size(str));
			valid = true(size(value));
			for i=1:numel(str)
				try
					value{i} = str2func(str(i));
				catch ME
					value{i} = missing;
					valid(i) = false;
				end
			end
		otherwise
			[value, valid] = convertValue(str, "logical");
			if ~all(valid(:))
				[value, valid] = convertValue(str, "number");
				if ~all(valid(:))
					value = str;
					valid(:) = true;
				end
			end
	end
end
