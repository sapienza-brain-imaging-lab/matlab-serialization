classdef (Sealed) Decoder < io.serializer
	properties (GetAccess = public, SetAccess = immutable)
		Formatter
		Options
	end

	methods
		function this = Decoder (formatter, options)
			arguments
				formatter(1,1)	io.serialization.Formatter
				options(1,1)	io.serialization.DecodingOptions
			end

			this.Formatter = formatter;
			this.Options = options;
		end

		function value = decode (this, node, className)
			arguments
				this(1,1)		io.serialization.Decoder
				node(1,:)		io.serialization.EncodedNode
				className		string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
			end

			value = decodeValue(this, node, className);
		end
	end

	methods (Access = private)
		function value = decodeValue (this, node, className)
			if strlength(className) > 0
				value = decodeObjectArray(this, node, className);
			elseif isempty(node)
				value = [];
			elseif isscalar(node)
				value = node.value;
				if isstring(value)
					value(ismember(value, this.Options.MissingStrings)) = string(missing);
				end
			else
				value = {node.value};
				for i=1:length(value)
					if isstring(value{i})
						value{i}(ismember(value{i}, this.Options.MissingStrings)) = string(missing);
					end
				end
			end
		end

		function obj = decodeObjectArray (this, node, className)
			[classInfo, classTree] = io.serialization.Dictionary.getClass(className);
			obj = feval(classInfo.Name + ".empty");
			if ~isempty(node)
				if this.Formatter.SupportDictionaries && isscalar(node) && strlength(classInfo.DictionaryKey) > 0
					node = dict2array(this, node, classInfo.DictionaryKey);
				end
				if ~isempty(classInfo.BeforeDecoding)
					node = classInfo.BeforeDecoding(node, this);
				end
				for i=1:numel(node)
					obj(i) = decodeObject(this, node(i), classInfo, classTree);
				end
			end
		end

		function obj = decodeObject (this, node, classInfo, classTree)
			if isempty(classInfo.Constructor)
				constructed = false;
				for i=1:length(classTree)
					if ~isempty(classTree(i).Constructor)
						obj = feval(classTree(i).Constructor, node, this);
						constructed = true;
						break;
					end
				end
			else
				obj = feval(classInfo.Constructor, node, this);
				constructed = true;
			end
			if constructed
				if ~strcmp(class(obj), classInfo.Name)
					[classInfo, classTree] = io.serialization.Dictionary.getClass(class(obj));
				end
			else
				obj = feval(classInfo.Name);
			end
			for i=1:length(classTree)
				obj = decodeClassInstance(this, obj, node, classTree(i));
			end
			obj = decodeClassInstance(this, obj, node, classInfo);
		end

		function obj = decodeClassInstance (this, obj, node, classInfo)
			for i=1:length(classInfo.PropertyList)
				if classInfo.PropertyList(i).Enabled
					obj = decodeClassProperty(this, obj, node, classInfo.PropertyList(i));
				end
			end
			if ~isempty(classInfo.AfterDecoding)
				obj = classInfo.AfterDecoding(obj, node, this);
			end
		end

		function obj = decodeClassProperty (this, obj, parent, property)
			if property.Optional
				node = findChildren(parent, property.SerializedName + "*");
			else
				node = findChildren(parent, property.SerializedName + "+");
			end
			value = decodeValue(this, node, property.SerializedClass);
			if ~isempty(property.Decoder)
				[obj, value] = feval(property.Decoder, obj, value, this);
			end
			if ~ismissing(property.PropertyName)
				obj.(property.PropertyName) = value;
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

function flag = isstringish (val)
	flag = isenum(val) || ischar(val) || iscellstr(val) || isstring(val);
end
