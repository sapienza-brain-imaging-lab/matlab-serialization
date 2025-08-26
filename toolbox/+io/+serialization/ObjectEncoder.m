classdef (Sealed) ObjectEncoder
	properties (GetAccess = public, SetAccess = private, Transient)
		Node			io.serialization.EncodedNode
		Object
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		Options			io.serialization.EncodingOptions
	end

	properties (GetAccess = private, SetAccess = immutable, Transient)
		objArray
		valueOptions	io.serialization.ValueEncodingOptions
		encoder			io.serialization.Encoder
		classInfo		io.serialization.Class
		classTree		io.serialization.Class
	end

	methods (Access = ?io.serialization.Encoder)
		function this = ObjectEncoder (encoder, objArray, options)
			this.objArray = objArray;
			this.valueOptions = options;
			this.encoder = encoder;
			[this.classInfo, this.classTree] = io.serialization.Dictionary.getClass(class(objArray));
		end

		function node = encode (this, parent, name)
			if ~(strlength(name) > 0)
				name = this.classInfo.RootName;
			end
			node = createNodes(this.encoder, parent, name, this.valueOptions, size(this.objArray));
			for i=1:numel(this.objArray)
				this.Node = node(i);
				this.Object = this.objArray(i);
				if isa(this.Object, 'io.serializable')
					encodeScalarSerializableObject(this.Object, this);
				else
					encodeScalarObject(this);
				end
			end
			if ~isempty(this.classInfo.AfterEncoding)
				node = this.classInfo.AfterEncoding(this.objArray, node, this);
			end

			if this.encoder.Options.EnableDictionaries && length(node) > 1 && strlength(this.classInfo.DictionaryKey) > 0
				node = array2dict(this, parent, node, this.classInfo.DictionaryKey);
			end
		end
	end

	methods
		function options = get.Options (this)
			options = this.encoder.Options;
		end
	end

	methods (Access = ?io.serializable)
		function node = addProperty (this, name)
			arguments (Input)
				this(1,1)	io.serialization.ObjectEncoder
				name(1,1)	string
			end

			prop = Property([this.classInfo, this.classTree(end:-1:1)], name);
			node = encodeClassProperty(this, prop);
		end

		function node = add (this, name, value, options, args)
			arguments (Input)
				this(1,1)	io.serialization.ObjectEncoder
				name(1,1)	string {mustBeNonzeroLengthText}
				value
				options(1,1)	io.serialization.ValueEncodingOptions = io.serialization.ValueEncodingOptions
				args.?io.serialization.ValueEncodingOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end
			node = encodeValue(this.encoder, this.Node, name, value, options);
		end

		function encodeScalarObject (this)
			arguments
				this(1,1)		io.serialization.ObjectEncoder
			end

			for j=1:length(this.classTree)
				encodeClassInstance(this, this.classTree(j));
			end
			encodeClassInstance(this, this.classInfo);
		end
	end

	methods (Access = private)
		function node = encodeClassInstance (this, classInfo)
			if ~isempty(classInfo.BeforeEncoding)
				this.Object = classInfo.BeforeEncoding(this.Object, this);
			end
			node = cell(size(classInfo.PropertyList));
			for i=1:length(classInfo.PropertyList)
				if classInfo.PropertyList(i).Enabled
					node{i} = encodeClassProperty(this, classInfo.PropertyList(i));
				end
			end
			node = cat(2, node{:});
		end

		function node = encodeClassProperty (this, property)
			if ismissing(property.PropertyName)
				value = [];
			else
				value = this.Object.(property.PropertyName);
			end
			if ~isempty(property.Encoder)
				value = feval(property.Encoder, this.Object, value, this);
			end
			node = encodeValue(this.encoder, this.Node, property.SerializedName, value, property);
		end

		function node = array2dict(~, parent, node, dictionaryKey)
			for i=1:length(node)
				removeChild(parent, node(i));
				children = node(i).children;
				key = string([children.name] == dictionaryKey);
				name = children(key).value;
				children(key) = [];
				node(i) = addChild(parent, name);
				copy(children, node(i));
			end
		end
	end
end