classdef (Sealed) XmlEncoder < io.serialization.Encoder
	properties (GetAccess = public, SetAccess = private, Dependent)
		document	matlab.io.xml.dom.Document
	end

	properties (GetAccess = private, Transient)
		root		matlab.io.xml.dom.Node
		classInfo	io.serialization.Class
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
			[type, n] = getDataInfo(data);
			if type == "unsupported"
				error('io:xmlencode:cannotserialize', 'Cannot serialize objects of type "%s".', class(data));
			elseif type == "object"
				classTree = io.serialization.Class.find(class(data));
				classRootName = rootNodeName(classTree);
				if ~ismissing(classRootName)
					if n < 2
						rootName = classRootName;
					else
						arrayElementName = classRootName;
						hasArrayElementName = true;
					end
				end
			end
			if n > 1 && ~hasArrayElementName
				error('io:xmlencode:array', 'Cannot serialize an array as the root of the XML tree if the ArrayElementName option is not specified.');
			end

			document = matlab.io.xml.dom.Document;
			if n == 1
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

			[value, shouldEncode] = convertValue(this, value, optional);
			if ~shouldEncode, return; end
			if ~isstring(value) || ~isscalar(value)
				error('io:xmlencoder:textcontent', 'Items marked to be encoded as text nodes should contain a scalar primitive value.')
			end

			setTextContent(this.root, value);
		end

		function setAttribute (this, name, value, optional)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				name(1,1)		string {mustBeValidVariableName}
				value(1,1)		string
				optional(1,1)	logical = false
			end

			[value, shouldEncode] = convertValue(this, value, optional);
			if ~shouldEncode, return; end
			if ~isstring(value) || ~isscalar(value)
				error('io:xmlencoder:attributecontent', 'Items marked to be encoded as attributes should contain a scalar primitive value.')
			end

			createAttribute(this, name, value);
		end

		function addChild (this, name, value, optional)
			arguments
				this(1,1)		io.serialization.XmlEncoder
				name(1,1)		string {mustBeValidVariableName}
				value
				optional(1,1)	logical = false
			end

			[value, shouldEncode] = convertValue(this, value, optional);
			if ~shouldEncode, return; end

			if isstring(value)
				encodeStringArray(this, name, value);
			elseif isstruct(value)
				encodeStructureArray(this, name, value);
			elseif iscell(value)
				for i=1:numel(value)
					addChild(this, name, value{i});
				end
			else % isobject
				encodeObjectArray(this, name, value);
			end
		end
	end

	methods (Access = private)
		function encodeStringArray (this, name, value)
			for i=1:numel(value)
				node = createElement(this, name);
				setTextContent(node, value(i));
			end
		end

		function encodeStructureArray (this, name, data)
			fieldNames = fieldnames(data);
			nodeNames = fieldNames;
			attribute = endsWith(fieldNames, this.Options.AttributeSuffix);
			nodeNames(attribute) = extractBefore(nodeNames(attribute), this.Options.AttributeSuffix);
			textContent = endsWith(fieldNames, this.Options.TextContentSuffix);
			nodeNames(textContent) = extractBefore(nodeNames(textContent), this.Options.TextContentSuffix);

			if sum(textContent) > 1
				error('io:xmlencoder:textcontent', 'Only one field in a structure should be marked to be encoded as a text node.')
			end
			if any(textContent) && ~all(attribute | textContent)
				error('io:xmlencoder:textandattribute', 'When marking a structure field to be encoded as a text node, all other fields shoud be marked to be encoded as attributes.');
			end

			for i=1:numel(data)
				node = createElement(this, name);
				encoder = io.serialization.XmlEncoder(node, this.Options);
				for j=1:length(fieldNames)
					if textContent(j)
						setText(encoder, data(i).(fieldNames{j}));
					elseif attribute(j)
						setAttribute(encoder, nodeNames{j}, data(i).(fieldNames{j}));
					else
						addChild(encoder, nodeNames{j}, data(i).(fieldNames{j}), false);
					end
				end
			end
		end

		function encodeObjectArray (this, name, value)
			objClassInfo = getClass(this, class(value));
			for i=1:numel(value)
				node = createElement(this, name);
				encoder = io.serialization.XmlEncoder(node, this.Options);
				encoder.classInfo = objClassInfo;
				if objClassInfo(end).Serializable
					encodeScalarObjectToXml(value(i), encoder);
				else
					encodeScalarObject(encoder, value(i));
				end
			end
		end
	end

	methods (Access = ?io.serializable, Sealed)
		function encodeScalarSerializableObject (this, object)
			arguments
				this(1,1)	io.serialization.XmlEncoder
				object(1,1)
			end

			assert(strcmp(class(object), this.classInfo(end).Name));
			encodeScalarObject(this, object);
		end
	end

	methods (Access = private)
		function encodeScalarObject (this, object)
			object = beforeEncoding(this, object, this.classInfo);
			properties = listProperties(this, this.classInfo);
			if isempty(properties), return; end

			mode = [properties.SerializationMode];
			attribute = mode == "attribute";
			textContent = mode == "text";
			if sum(textContent) > 1
				error('io:xmlencoder:textcontent', 'Only one property in an object should be marked to be encoded as a text node.')
			end
			if any(textContent) && ~all(attribute | textContent)
				error('io:xmlencoder:textandattribute', 'When marking an object property to be encoded as a text node, all other properties shoud be marked to be encoded as attributes.');
			end

			for i=1:length(properties)
				value = getObjectPropertyValue(this, object, properties(i));
				if mode(i) == "text"
					setText(this, value, properties(i).Optional);
				elseif mode(i) == "attribute"
					setAttribute(this, properties(i).SerializedName, value, properties(i).Optional);
				else
					if strlength(properties(i).ArrayElementName) > 0
						node = createElement(this, properties(i).SerializedName);
						tmpRoot = this.root;
						this.root = node;
						addChild(this, properties(i).ArrayElementName, value, properties(i).Optional);
						this.root = tmpRoot;
					else
						addChild(this, properties(i).SerializedName, value, properties(i).Optional);
					end
				end
			end
		end

		function node = createElement (this, name)
			node = createElement(getOwnerDocument(this.root), name);
			node = appendChild(this.root, node);
		end

		function node = createAttribute (this, name, value)
			node = createAttribute(getOwnerDocument(this.root), name);
			node.Value = value;
			setAttributeNode(this.root, node);
		end

		function [value, shouldEncode] = convertValue (this, value, optional)
			if optional && all(ismissing(value(:)))
				shouldEncode = false;
				return
			end

			shouldEncode = true;
			if islogical(value) || isenum(value) || iscategorical(value) ...
					|| isdatetime(value) || isduration(value)
				value = string(value);
			elseif ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				value(~(strlength(value) > 0)) = this.Options.MissingString;
			elseif isa(value, 'function_handle')
				value = string(func2str(value));
			elseif isnumeric(value)
				value = string(value);
				value(ismissing(value)) = "NaN";
			elseif istable(value)
				value = table2struct(value);
			elseif iscell(value)
				if ~all(cellfun(@isscalar, value))
					warning('io:xmlencode:nonscalarcell', 'Cannot serialize cell arrays unless each item contains a scalar value.');
					shouldEncode = false;
				end
			elseif ~isstruct(value) && ~isobject(value)
				warning('io:xmlencode:cannotserialize', 'Cannot serialize object of type "%s".', class(value));
				shouldEncode = false;
			end
		end
	end
end

function [type, n] = getDataInfo (data)
	flag = islogical(data) || isenum(data) || iscategorical(data) ...
		|| isdatetime(data) || isduration(data) ...
		|| iscellstr(data) || isstring(data) ...
		|| isa(data, 'function_handle') ...
		|| isnumeric(data);
	if flag
		type = "primitive";
		n = numel(data);
	elseif ischar(data)
		type = "primitive";
		n = numel(data) / size(data,2);
	elseif istable(data)
		type = "structure";
		n = height(data);
	elseif isstruct(data)
		type = "structure";
		n = numel(data);
	elseif iscell(data)
		type = "cell";
		n = numel(data);
	elseif isobject(data)
		type = "object";
		n = numel(data);
	else
		type = "unsupported";
		n = 0;
	end
end
