classdef (Sealed) ObjectDecoder < handle
	properties (GetAccess = public, SetAccess = private, Transient)
		Node			io.serialization.Node
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		Options			io.serialization.DecodingOptions
	end

	properties (GetAccess = private, SetAccess = immutable, Transient)
		decoder			io.decoder
		classInfo		io.serialization.Class
		classTree		io.serialization.Class
	end

	methods (Access = ?io.decoder)
		function this = ObjectDecoder (decoder, className)
			this.decoder = decoder;
			[this.classInfo, this.classTree] = io.serialization.Class.get(className);
		end

		function obj = decode (this, node)
			obj = feval(this.classInfo.Name + ".empty");
			if isempty(node), return; end
			if this.Options.EnableDictionaries && isscalar(node) && strlength(this.classInfo.DictionaryKey) > 0
				node = dict2array(this, node, this.classInfo.DictionaryKey);
			end
			if ~isempty(this.classInfo.BeforeDecoding)
				node = this.classInfo.BeforeDecoding(node, this);
			end
			for i=1:numel(node)
				this.Node = node(i);
				if isa(obj, 'io.serializable')
					obj(i) = io.serializable.decodeScalarSerializableObject(this, this.classInfo.Name);
				else
					obj(i) = constructScalarObject(this);
					obj(i) = decodeScalarObject(this, obj(i));
				end
			end
		end
	end

	methods
		function options = get.Options (this)
			options = this.decoder.Options;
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
			node = encodeValue(this.decoder, this.Node, name, value, options);
		end

		function obj = constructScalarObject (this)
			arguments
				this(1,1)		io.serialization.ObjectDecoder
			end

			if isempty(this.classInfo.Constructor)
				constructed = false;
				for i=1:length(this.classTree)
					if ~isempty(this.classTree(i).Constructor)
						obj = feval(this.classTree(i).Constructor, this);
						constructed = true;
						break;
					end
				end
			else
				obj = feval(this.classInfo.Constructor, this);
				constructed = true;
			end
			if constructed
				if ~strcmp(class(obj), this.classInfo.Name)
					[this.classInfo, this.classTree] = io.serialization.Class.get(class(obj));
				end
			else
				obj = feval(this.classInfo.Name);
			end
		end

		function obj = decodeScalarSerializableObject (this, obj)
			arguments
				this(1,1)		io.serialization.ObjectDecoder
				obj(1,1)		io.serializable
			end

			obj = decodeScalarObject(this, obj);
		end
	end

	methods (Access = private)
		function obj = decodeScalarObject (this, obj)
			for i=1:length(this.classTree)
				obj = decodeClassInstance(this, obj, this.classTree(i));
			end
			obj = decodeClassInstance(this, obj, this.classInfo);
		end

		function obj = decodeClassInstance (this, obj, classInfo)
			for i=1:length(classInfo.PropertyList)
				if classInfo.PropertyList(i).Enabled
					obj = decodeClassProperty(this, obj, classInfo.PropertyList(i));
				end
			end
			if ~isempty(classInfo.AfterDecoding)
				obj = classInfo.AfterDecoding(obj, this);
			end
		end

		function obj = decodeClassProperty (this, obj, property)
			if property.SerializationMode == "value"
				node = this.Node.children(string([this.Node.children.serializationMode]) == "value");
			else
				node = [];
			end
			if isempty(node)
				if property.Optional
					node = findChildren(this.Node, property.SerializedName + "*");
				else
					node = findChildren(this.Node, property.SerializedName + "+");
				end
			end
			if ~isempty(node)
				value = decodeValue(this.decoder, node, property.SerializedClass);
				if ~isempty(property.Decoder)
					[obj, value] = feval(property.Decoder, obj, value, this);
				end
				if ~ismissing(property.PropertyName)
					obj = setProperty(this.decoder, obj, property, value);
				end
			end
		end

		function node = dict2array(~, node, dictionaryKey)
			try
				key = childValue(node, dictionaryKey);
				singleton = isstring(key);
			catch
				singleton = false;
			end
			if ~singleton
				node = [node.children];
				for i=1:length(node)
					addChild(node(i), dictionaryKey, node(i).name);
				end
			end
		end
	end
end