classdef (Sealed) Encoder < io.serializer
	properties (GetAccess = public, SetAccess = immutable)
		Formatter
		Options
	end

	methods
		function this = Encoder (formatter, options)
			arguments
				formatter(1,1)	io.serialization.Formatter
				options(1,1)	io.serialization.EncodingOptions
			end

			this.Formatter = formatter;
			this.Options = options;
		end

		function node = encode (this, value)
			arguments (Input)
				this(1,1)		io.serialization.Encoder
				value
			end

			arguments (Output)
				node(1,:)	treenode
			end

			if isa(value, 'treenode')
				node = value;
			else
				node = encodeValue(this, [], "", value);
			end
			if length(node) > 1 && ~this.Formatter.SupportArrayRoot
				root = treenode(this.Options.RootName);
				copy(node, root);
				node = root;
			end
		end
	end

	methods (Access = private)
		function node = encodeValue (this, parent, name, value)
			if strlength(this.Options.MissingString) > 0 && isstringish(value)
				value = string(value);
				value(~(strlength(value) > 0)) = this.Options.MissingString;
			end
			if istable(value)
				value = table2struct(value);
			end

			if isprimitive(value)
				node = createNode(this, parent, name);
				node.value = value;
			elseif isa(value, 'function_handle')
				node = createNode(this, parent, name);
				node.value = func2str(value);
			elseif iscell(value)
				node = treenode.empty;
				for i=1:numel(value)
					node(i) = encodeValue(this, parent, name, value{i});
				end
			elseif isstruct(value)
				node = treenode.empty;
				for i=1:numel(value)
					node(i) = encodeStructure(this, parent, name, value(i));
				end
			elseif isobject(value)
				node = encodeObjectArray(this, parent, name, value);
			else
				warning('io:encoder:cannotserialize', 'Cannot serialize object of type "%s".', class(value));
			end
		end

		function node = encodeStructure (this, parent, name, S)
			node = createNode(this, parent, name);
			fn = string(fieldnames(S));

			if any(fn == this.Options.ValueField) && isprimitive(S.(this.Options.ValueField))
				child = addChild(node, this.Options.ValueField, S.(this.Options.ValueField));
				child.role = "value";
				fn(fn == this.Options.ValueField) = [];
			end

			if any(fn == this.Options.AttributeField)
				attr = S.(this.Options.AttributeField);
				if ~isstruct(attr) || ~isscalar(attr)
					error('io:encoder:attributesscalar', 'Attributes should be passed as a scalar struct.');
				end
				afn = fieldnames(attr);
				for i=1:length(afn)
					aval = attr.(afn{i});
					if isprimitive(aval)
						child = addChild(node, afn{i}, aval);
						child.role = "attribute";
					else
						error('io:encoder:attributesnotprimitive', 'Attributes should only contain primitive values.');
					end
				end
				fn(fn == arg.attributes) = [];
			end

			for i=1:length(fn)
				child = encodeValue(this, node, fn(i), S.(fn(i)));
				if strlength(this.Options.AttributeField) > 0
					[child.role] = deal("node");
				else
					[child.role] = deal("attribute");
				end
			end
		end

		function node = encodeObjectArray (this, parent, name, obj)
			[classInfo, classTree] = io.serialization.Dictionary.getClass(class(obj));
			if strlength(name) == 0
				name = classInfo.StructNodeName;
			end
			node = treenode.empty;
			for i=1:numel(obj)
				node(i) = createNode(this, parent, name);
				for j=1:length(classTree)
					encodeClassInstance(this, obj(i), node(i), classTree(j));
				end
				encodeClassInstance(this, obj(i), node(i), classInfo);
			end
			if ~isempty(classInfo.AfterEncoding)
				node = classInfo.AfterEncoding(obj, node, this);
			end
			if this.Formatter.SupportDictionaries && length(node) > 1 && strlength(classInfo.DictionaryKey) > 0
				node = array2dict(this, node, classInfo.DictionaryKey);
			end
		end

		function node = encodeClassInstance (this, obj, parent, classInfo)
			if ~isempty(classInfo.BeforeEncoding)
				obj = classInfo.BeforeEncoding(obj, parent, this);
			end
			node = cell(size(classInfo.PropertyList));
			for i=1:length(classInfo.PropertyList)
				if classInfo.PropertyList(i).Enabled
					node{i} = encodeClassProperty(this, obj, parent, classInfo.PropertyList(i));
				end
			end
			node = cat(2, node{:});
		end

		function node = encodeClassProperty (this, obj, parent, property)
			if ismissing(property.PropertyName)
				value = [];
			else
				value = obj.(property.PropertyName);
			end
			if ~isempty(property.Encoder)
				value = feval(property.Encoder, obj, value, this);
			end
			if property.Optional && all(ismissing(value(:)))
				node = treenode.empty;
			else
				node = encodeValue(this, parent, property.SerializedName, value);
				if ~isempty(node)
					[node.role] = deal(property.SerializationMode);
				end
			end
		end

		function node = createNode (this, parent, name)
			if isempty(parent)
				if strlength(name) > 0
					node = treenode(name);
				else
					node = treenode(this.Options.RootName);
				end
			else
				node = addChild(parent, name);
			end
		end

		function node = array2dict(~, node, dictionaryKey)
			for i=1:length(node)
				children = node(i).children;
				key = string([children.name] == dictionaryKey);
				name = children(key).value;
				children(key) = [];
				node(i) = treenode(name);
				copy(children, node(i));
			end
		end
	end
end

function flag = isnumerish (val)
	flag = isnumeric(val) && ~isenum(val);
end

function flag = isstringish (val)
	flag = isenum(val) || ischar(val) || iscellstr(val) || isstring(val);
end

function flag = isprimitive (val)
	flag = islogical(val) || isnumerish(val) || isstringish(val);
end
