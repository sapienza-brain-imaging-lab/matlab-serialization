classdef (Sealed) XmlEncoder < io.serialization.Encoder
	properties (Access = private, Dependent)
		document		matlab.io.xml.dom.Document
	end

	properties (GetAccess = private, Transient)
		root			matlab.io.xml.dom.Node
		textContentSet	= false
		nodeContentSet	= false
	end

	methods (Access = public, Static)
		function encoder = encode (data, options)
			arguments
				data
				options(1,1) io.serialization.XmlEncodingOptions = io.serialization.XmlEncodingOptions
			end

			rootName = options.RootName;
			arrayElementName = options.ArrayElementName;
			hasArrayElementName = strlength(arrayElementName) > 0;
			[data, type, numElem] = parseDataType(data, options.MissingString);
			if type == "unsupported"
				error('io:xmlencode:cannotserialize', 'Cannot serialize objects of type "%s".', class(data));
			elseif type == "object"
				classTree = io.serialization.Class.find(class(data));
				classRootName = rootNodeName(classTree);
				if ~ismissing(classRootName)
					if numElem < 2
						rootName = classRootName;
					else
						arrayElementName = classRootName;
						hasArrayElementName = true;
					end
				end
			end
			if numElem > 1 && ~hasArrayElementName
				error('io:xmlencode:array', 'Cannot serialize an array as the root of the XML tree if the ArrayElementName option is not specified.');
			end

			document = matlab.io.xml.dom.Document;
			if numElem == 1
				root = document;
			else
				root = createElement(document, rootName);
				appendChild(document, root);
				rootName = arrayElementName;
			end
			encoder = io.serialization.XmlEncoder(root, options);
			addChild(encoder, rootName, data);
		end
	end

	methods (Access = private)
		function this = XmlEncoder (root, options)
			this = this@io.serialization.Encoder("xml", options);
			this.root = root;
		end
	end

	methods
		function doc = get.document (this)
			doc = getOwnerDocument(this.root);
			if doc ~= this.root && getDocumentElement(doc) ~= this.root
				doc = matlab.io.xml.dom.Document;
				rootCopy = importNode(doc, this.root, true);
				appendChild(doc, rootCopy);
			end
		end
	end

	methods (Access = public)
		function [varargout] = write (this, fileName)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				fileName(1,1)	string = string(missing)
			end

			writer = matlab.io.xml.dom.DOMWriter();
			writer.Configuration.FormatPrettyPrint = this.Options.PrettyPrint;
			doc = this.document;
			hasFilename = strlength(fileName) > 0;
			if hasFilename
				writeToFile(writer, doc, fileName, this.Options.Encoding);
			end
			if nargout || ~hasFilename
				varargout{1} = writeToString(writer, doc);
			end
		end

		function setText (this, value, optional)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				value
				optional(1,1)	logical = false
			end

			[value, type, numElem, isMissing] = checkDataType(this, value);
			if optional && isMissing, return; end
			if type == "primitive" && numElem == 1
				setTextContent(this.root, value);
			else
				error('io:xmlencoder:textcontent', 'Items marked to be encoded as text nodes should contain a scalar primitive value.')
			end
		end

		function setAttribute (this, name, value, optional)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				name(1,1)		string {mustBeValidVariableName}
				value(1,1)		string
				optional(1,1)	logical = false
			end

			[value, type, numElem, isMissing] = checkDataType(this, value);
			if optional && isMissing, return; end
			if type == "primitive" && numElem == 1
				addXmlAttribute(this, name, value);
			else
				error('io:xmlencoder:attributecontent', 'Items marked to be encoded as attributes should contain a scalar primitive value.')
			end
		end

		function addChild (this, name, value, optional)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				name(1,1)		string {mustBeValidVariableName}
				value
				optional(1,1)	logical = false
			end

			[value, type, numElem, isMissing] = checkDataType(this, value);
			if numElem == 0 || (optional && isMissing), return; end

			if type == "primitive"
				for i=1:numel(value)
					addXmlElement(this, name, value(i));
				end
			elseif type == "structure"
				S = examineStructFields(this, value);
				for i=1:numel(value)
					child = createChildNode(this, name);
					encodeScalarStruct(child, value(i), S);
				end
			elseif type == "cell"
				for i=1:numel(value)
					addChild(this, name, value{i});
				end
			elseif type == "object"
				encodeObjectArray(this, name, value);
			end
		end

		function setValue (this, value, optional)
			arguments (Input)
				this(1,1)		io.serialization.XmlEncoder
				value
				optional(1,1)	logical = false
			end

			[value, type, numElem, isMissing] = checkDataType(this, value);
			if optional && isMissing, return; end
			if numElem ~= 1
				error('io:xmlencoder:setvalue', 'A node value must contain a scalar value.');
			end
			if type == "primitive"
				setTextContent(this.root, value);
			elseif type == "structure"
				encodeScalarStruct(this, value);
			elseif type == "object"
				encodeScalarObject(this, value);
			end
		end
	end

	methods (Access = private)
		function encodeScalarStruct (this, value, S)
			if nargin < 3
				S = examineStructFields(this, value);
			end
			for i=1:length(S.fieldNames)
				if S.textContent(i)
					setText(this, value.(S.fieldNames{i}));
				elseif S.attribute(i)
					setAttribute(this, S.nodeNames{i}, value.(S.fieldNames{i}));
				else
					addChild(this, S.nodeNames{i}, value.(S.fieldNames{i}), false);
				end
			end
		end

		function S = examineStructFields (this, data)
			S.fieldNames = fieldnames(data);
			S.nodeNames = S.fieldNames;
			S.attribute = endsWith(S.fieldNames, this.Options.AttributeSuffix);
			S.nodeNames(S.attribute) = extractBefore(S.nodeNames(S.attribute), this.Options.AttributeSuffix);
			S.textContent = endsWith(S.fieldNames, this.Options.TextContentSuffix);
			S.nodeNames(S.textContent) = extractBefore(S.nodeNames(S.textContent), this.Options.TextContentSuffix);
			if sum(S.textContent) > 1
				error('io:xmlencoder:textcontent', 'Only one field in a structure should be marked to be encoded as a text node.')
			end
			if any(S.textContent) && ~all(S.attribute | S.textContent)
				error('io:xmlencoder:textandattribute', 'When marking a structure field to be encoded as a text node, all other fields shoud be marked to be encoded as attributes.');
			end
		end
	end

	methods (Access = private)
		function child = createChildNode (this, name)
			node = addXmlElement(this, name);
			child = io.serialization.XmlEncoder(node, this.Options);
		end

		function node = addXmlElement (this, name, value)
			node = createElement(getOwnerDocument(this.root), name);
			node = appendChild(this.root, node);
			if nargin > 2
				setTextContent(node, value);
			end
		end

		function node = addXmlAttribute (this, name, value)
			node = createAttribute(getOwnerDocument(this.root), name);
			node.Value = value;
			setAttributeNode(this.root, node);
		end

		function [data, type, numElem, isMissing] = checkDataType (this, data)
			[data, type, numElem, isMissing] = parseDataType (data, this.Options.MissingString);
			if type == "unsupported"
				if iscell(data)
					warning('io:xmlencode:nonscalarcell', 'Cannot serialize cell arrays unless each item contains a scalar value.');
				else
					warning('io:xmlencode:cannotserialize', 'Cannot serialize object of type "%s".', class(data));
				end
			end
		end
	end

	methods (Access = protected)
		function child = createObjectNode(this, name)
			child = createChildNode(this, name);
		end

		function encodeObjectProperty (this, property, value)
			if property.SerializationMode == "text"
				if this.textContentSet
					error('io:xmlencoder:textcontent', 'Only one property in an object should be marked to be encoded as a text node.')
				elseif this.nodeContentSet
					error('io:xmlencoder:textandattribute', 'When marking an object property to be encoded as a text node, all other properties shoud be marked to be encoded as attributes.');
				else
					setText(this, value, property.Optional);
					this.textContentSet = true;
				end
			elseif property.SerializationMode == "attribute"
				setAttribute(this, property.SerializedName, value, property.Optional);
			elseif this.textContentSet
				error('io:xmlencoder:textandattribute', 'When marking an object property to be encoded as a text node, all other properties shoud be marked to be encoded as attributes.');
			else
				if strlength(property.ArrayElementName) > 0
					node = addXmlElement(this, property.SerializedName);
					tmpRoot = this.root;
					this.root = node;
					addChild(this, property.ArrayElementName, value, property.Optional);
					this.root = tmpRoot;
				else
					addChild(this, property.SerializedName, value, property.Optional);
				end
				this.nodeContentSet = true;
			end
		end

		function this = afterEncodingObjectArray (this, ~)
		end
	end
end

function [data, type, numElem, isMissing] = parseDataType (data, missingString)
	if isa(data, 'missing')
		data = repmat(missingString, size(data));
		type = "primitive";
		numElem = numel(data);
		isMissing = true;
	elseif islogical(data) || isnumeric(data) ...
			|| isenum(data) || iscategorical(data) ...
			|| isdatetime(data) || isduration(data)
		data = string(data);
		type = "primitive";
		numElem = numel(data);
		isMissing = areAllMissing(data);
		data(ismissing(data)) = "NaN";
	elseif ischar(data) || iscellstr(data) || isstring(data)
		data = string(data);
		type = "primitive";
		numElem = numel(data);
		isMissing = areAllMissing(data);
		data(~(strlength(data) > 0)) = missingString;
	elseif isa(data, 'function_handle')
		data = string(func2str(data));
		type = "primitive";
		numElem = numel(data);
		isMissing = false;
	elseif iscell(data) && all(cellfun(@(x)string(class(x)), data) == "function_handle")
		data = cellfun(@(x)string(func2str(x)), data);
		type = "primitive";
		numElem = numel(data);
		isMissing = false;
	else
		if istable(data)
			data = table2struct(data);
		end
		if isstruct(data)
			type = "structure";
		elseif iscell(data)
			if isscalar(data) && isscalar(data{1})
				[data, type, numElem, isMissing] = parseDataType(data{1}, missingString);
				return;
			end
			if all(cellfun(@isscalar, data))
				type = "cell";
			else
				type = "unsupported";
			end
		elseif isobject(data)
			type = "object";
		else
			type = "unsupported";
		end
		if type == "unsupported"
			numElem = 0;
		else
			numElem = numel(data);
		end
		isMissing = numElem == 0;
	end
end

function flag = areAllMissing (value)
	if iscell(value)
		flag = all(cellfun(@areAllMissing, value));
	else
		flag = all(ismissing(value(:)));
	end
end
