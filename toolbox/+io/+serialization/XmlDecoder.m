classdef (Sealed) XmlDecoder < io.serialization.Decoder
	%XMLDECODER XML document decoder class
	%   XMLDECODER handles deserialization of XML documents into MATLAB objects and
	%   data structures. It provides methods for navigating XML trees and extracting
	%   values from elements, attributes, and text nodes.
	%
	%   XMLDECODER Properties:
	%      Name          - Tag name of current XML node
	%      Attributes    - Names of attributes in current node
	%      HasTextValue  - Whether node has non-empty text content
	%      Children      - Array of child nodes
	%
	%   XMLDECODER Methods:
	%      decode         - Create decoder from XML string or file
	%      getTextValue   - Get node text content
	%      getAttribute   - Get attribute value
	%      getChildren    - Get child nodes by tag name
	%      getChildValue  - Get value of child node
	%      table          - Convert nodes to summary table
	%
	%   Example:
	%      % Create decoder from XML file
	%      decoder = io.serialization.XmlDecoder.decode('data.xml');
	%      % Get value of 'price' attribute
	%      price = decoder.getAttribute('price', DataType='double');
	%      % Get text from all 'item' children
	%      items = decoder.getChildren('item');
	%      texts = items.getTextValue();
	%
	%   See also IO.SERIALIZATION.DECODER, IO.SERIALIZATION.XMLENCODINGOPTIONS
	properties (GetAccess = public, SetAccess = private, Dependent)
		Name            % Tag name of current node
		Attributes      % Names of node attributes
		HasTextValue    % True if node has text content
		Children        % Array of child nodes
	end

	properties (Access = private, Transient)
		node			matlab.io.xml.dom.Element
		children		= 0
		textValue		= 0
		attributeNames	= 0
		attributeValues
	end

	methods (Access = public, Static)
		function this = decode (text, options)
			% Create a new decoder from XML text or file
			%
			% Syntax:
			%   decoder = XmlDecoder.decode(text)
			%   decoder = XmlDecoder.decode(text, options)
			%
			% Parameters:
			%   text - XML content as string or path to XML file
			%   options - Optional XmlDecodingOptions object with settings
			%
			% Returns:
			%   decoder - A new XmlDecoder instance initialized with the XML content
			%
			% Description:
			%   Creates a new XmlDecoder instance by parsing the provided XML content.
			%   The text parameter can be either XML content as a string or a path to
			%   an XML file. The method automatically determines if the input is file
			%   path or content based on the options.
			%
			%DECODE Create XML decoder from string or file
			%   DECODER = XMLDECODER.DECODE(TEXT) creates decoder from XML text
			%   DECODER = XMLDECODER.DECODE(TEXT, OPTIONS) uses custom decoding options
			%
			%   TEXT can be either XML content as a string or a path to an XML file.
			%   OPTIONS is an optional XmlDecodingOptions object for customization.
			%
			%   See also IO.SERIALIZATION.XMLDECODINGOPTIONS
			%
			arguments
				text(1,1)		string
				options(1,1)	io.serialization.XmlDecodingOptions = io.serialization.XmlDecodingOptions
			end

			parser = matlab.io.xml.dom.Parser;
			parser.Configuration.Comments = false;
			parser.Configuration.AllowDoctype = true;
			parser.Configuration.LoadExternalDTD = false;
			options = io.serialization.Decoder.setFileOptions(options, text);
			if ismissing(options.FileName)
				document = parseString(parser, text);
			else
				document = parseFile(parser, options.FileName);
			end
			root = getDocumentElement(document);
			if strlength(options.RootName) > 0 && root.TagName ~= options.RootName
				error('Root tag of this XML document is "%s", but should be "%s".', root.TagName, options.RootName);
			end
			this = io.serialization.XmlDecoder(root, options);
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

		function value = getAttribute (this, name, arg)
			arguments
				this(:,1)				io.serialization.XmlDecoder
				name(1,:)				string {mustBeNonzeroLengthText}
				arg.DataType(1,1)		string = string(missing)
				arg.DefaultValue(1,1)
			end

			arrayfun(@(n)cacheAttributes(n), this);
			hasDefaultValue = isfield(arg, 'DefaultValue');
			if hasDefaultValue
				value = repmat(arg.DefaultValue, length(this), length(name));
			else
				value = repmat(string(missing), length(this), length(name));
			end
			if isempty(this), return; end
			for i=1:length(this)
				[ex,idx] = ismember(name, this(i).attributeNames);
				value(i,ex) = this(i).attributeValues(idx(ex));
			end
			[value, valid] = convertTextElement(value, arg.DataType);
			if ~all(valid) && ~hasDefaultValue
				j = find(~valid, 1);
				if ~isempty(j)
					[n,a] = ind2sub(size(value), j);
					error('io:xmlnode:invalidconversion', 'Cannot convert attribute "%s" of node "%s" to a %s.', name(a), this(n).Name, arg.DataType);
				end
			end
		end

		function flag = get.HasTextValue (this)
			cacheTextValue(this);
			flag = ~ismissing(this.textValue);
		end

		function value = getTextValue (this, dataType)
			%GETTEXTVALUE Get node text content
			%   VALUE = GETTEXTVALUE(DECODER) returns text content as string
			%   VALUE = GETTEXTVALUE(DECODER, DATATYPE) converts text to specified type
			%
			%   Supported DATATYPE values:
			%   'int8','uint8','int16','uint16','int32','uint32','int64','uint64',
			%   'single','double','string','logical','datetime','duration'
			%
			%   For array decoders, returns an array of values. Empty or missing text
			%   returns missing. Throws error if type conversion fails.
			%
			%   See also GETATTRIBUTEVALUE
			arguments
				this(:,1)		io.serialization.XmlDecoder
				dataType(1,1)	string = string(missing)
			end

			arrayfun(@(n)cacheTextValue(n), this);
			value = [this.textValue];
			if isempty(this), return; end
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
			%GETCHILDREN Get child nodes by tag name
			%   CHILDREN = GETCHILDREN(DECODER, NAME) gets children with tag NAME
			%   CHILDREN = GETCHILDREN(DECODER, NAME, CONSTRAINT) adds constraints
			%
			%   CONSTRAINT can be:
			%   'none'          - No constraints (default)
			%   'nonempty'      - At least one child required
			%   'scalar'        - Exactly one child required
			%   'scalarOrEmpty' - Zero or one child allowed
			%
			%   Returns array of XmlDecoder objects. Throws error if constraint fails.
			%
			%   See also GETCHILDVALUE
			%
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

		function value = getChildValue (this, name, arg)
			%GETCHILDVALUE Get value from child node
			%   VALUE = GETCHILDVALUE(DECODER, NAME) gets value from child with NAME
			%   VALUE = GETCHILDVALUE(DECODER, NAME, DATATYPE) converts to DATATYPE
			%
			%   For simple nodes, returns text content. For complex nodes, returns
			%   structure with attributes and children. Returns missing if no child found.
			%
			%   See also GETCHILDREN, GETTEXTVALUE
			%
			arguments
				this(1,:)		io.serialization.XmlDecoder
				name(1,1)		string {mustBeNonzeroLengthText}
				arg.DataType	string {mustBeScalarOrEmpty} = string.empty
			end

			child = [this.Children];
			if ~isempty(child)
				child = child(string([child.Name]) == name);
			end
			if isempty(child)
				value = [];
			else
				value = getValue(child, arg.DataType);
			end
		end

		function T = table (this)
			%TABLE Convert node array to summary table
			%   T = TABLE(DECODER) creates a table summarizing the properties of nodes
			%   in the decoder array. The table has the following columns:
			%   - Name: Tag name of each node
			%   - Children: Number of child nodes
			%   - Attributes: Number of attributes
			%   - HasTextValue: Whether node has text content
			%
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
						value.(propname{i}) = decodeValue(this.Children(idx == i), string(missing));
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
		function this = beforeDecodingObjectArray (this, ~)
		end

		function [value, found] = decodeProperty (this, property)
			value = missing;
			found = true;
			if property.SerializationMode == "text"
				if this.HasTextValue
					value = getTextValue(this, property.DataType);
				else
					found = false;
				end
			elseif property.SerializationMode == "attribute"
				cacheAttributes(this);
				if any(this.attributeNames == property.SerializedName)
					value = getAttribute(this, property.SerializedName, DataType=property.DataType);
				else
					found = false;
				end
			else
				if property.DefiningClass.CapitalizeXmlNodeNames
					propName = upper(extractBefore(property.SerializedName, 2)) + extractAfter(property.SerializedName, 1);
				else
					propName = property.SerializedName;
				end
				if strlength(property.ArrayElementName) > 0
					if property.DefiningClass.CapitalizeXmlNodeNames
						arrayName = upper(extractBefore(property.ArrayElementName, 2)) + extractAfter(property.ArrayElementName, 1);
					else
						arrayName = property.ArrayElementName;
					end
					child = getChildren(this, propName, "scalar");
					if property.Optional
						child = getChildren(child, arrayName);
						found = ~isempty(child);
					else
						child = getChildren(child, arrayName, "nonempty");
					end
				elseif property.Optional
					child = getChildren(this, propName);
					found = ~isempty(child);
				else
					child = getChildren(this, propName, "nonempty");
				end
				if found
					value = decodeValue(child, property.DataType);
				end
			end
		end

		function value = decodeValue (this, dataType)
			%DECODEVALUE Convert node content to specified type
			%   VALUE = DECODEVALUE(DECODER, DATATYPE) converts the node content to the
			%   specified DATATYPE. Supported types include:
			%   - Numeric: int8-uint64, single, double
			%   - Basic: string, logical, datetime, duration
			%   - Complex: cell, struct, table
			%   - Custom object classes
			%
			%   For numeric types, converts text to numbers. For complex types,
			%   builds structures from the node hierarchy. For custom objects,
			%   uses their deserialization logic.
			%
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
			elseif all([this.HasTextValue])
				value = getTextValue(this);
			else
				value = getNodeValues(this);
			end
		end
	end
end

function [value, valid] = convertTextElement (value, dataType)
	% Convert text values to specified data type
	%
	% Syntax:
	%   [value, valid] = convertTextElement(value, dataType)
	%
	% Parameters:
	%   value - Text value(s) to convert
	%   dataType - Target type for conversion
	%
	% Returns:
	%   value - Converted value(s)
	%   valid - Logical array indicating successful conversions
	%
	% Description:
	%   Helper function that converts text values to specified data types.
	%   Handles numeric types, basic types (logical, datetime, etc.),
	%   and validates the conversion results.
	%   Used internally by getTextValue and getAttribute.
	%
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
