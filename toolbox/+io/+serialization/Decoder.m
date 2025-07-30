classdef Decoder < io.serializer
	methods (Access = ?io.serializable, Sealed)
		function obj = load (this, fileName, className, options)
			arguments
				this(1,1)		io.serializer
				fileName(1,1)	string {mustBeNonzeroLengthText}
				className(1,1)	string {mustBeNonzeroLengthText}
				options(1,1)	struct = struct
			end

			value = loadFromFile(this, fileName);
			obj = decode(this, value, className, options);
		end

		function obj = decode (this, value, className, options)
			arguments
				this(1,1)		io.serializer
				value
				className(1,1)	string {mustBeNonzeroLengthText}
				options(1,1)	struct = struct
			end

			initialize(this, options);
			node = deserializeNodes(this, value);
			obj = decodeArray(this, node, className);
		end
	end

	methods (Access = private)
		function obj = decodeArray (this, node, className)
			[classInfo, classTree] = io.serialization.Dictionary.getClass(className);
			if isempty(node)
				obj = feval(classInfo.Name + ".empty");
			else
				if ~iscell(node)
					node = num2cell(node);
				end
				if isscalar(node) && strlength(classInfo.DictionaryKey) > 0
					node = dict2array(this, node, classInfo.DictionaryKey);
				end
				if ~isempty(classInfo.BeforeDecoding)
					node = classInfo.BeforeDecoding(node, this);
				end
				for i=1:numel(node)
					obj(i) = decodeObject(this, node{i}, classInfo, classTree); %#ok<AGROW>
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
				if ~constructed
					obj = feval(classInfo.Name);
				end
			else
				obj = feval(classInfo.Constructor, node, this);
			end
			for i=1:length(classTree)
				obj = decodeClassInstance(this, obj, node, classTree(i));
			end
			obj = decodeClassInstance(this, obj, node, classInfo);
		end

		function obj = decodeClassInstance (this, obj, node, classInfo)
			for i=1:length(classInfo.PropertyList)
				obj = decodeClassProperty(this, obj, node, classInfo.PropertyList(i));
			end
			if ~isempty(classInfo.AfterDecoding)
				obj = classInfo.AfterDecoding(obj, node, this);
			end
		end

		function obj = decodeClassProperty (this, obj, node, property)
			value = decodeProperty(this, node, property);
			if ~property.Optional || ~all(ismissing(value(:)))
				if ~ismissing(property.SerializedClass)
					value = decodeArray(this, value, property.SerializedClass);
				end
				if ~isempty(property.Decoder)
					[obj, value] = feval(property.Decoder, obj, value);
				end
				if ~ismissing(property.PropertyName)
					obj.(property.PropertyName) = value;
				end
			end
		end
	end

	methods (Access = protected)
		function value = decodeProperty (this, node, property)
			value = decodeValue(this, node, property.SerializedName);
		end

		function value = decodeValue (this, value)
			if ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				value(ismember(value, this.MissingString)) = string(missing);
			elseif istable(value)
				value = table2struct(value);
			elseif iscell(value)
				for i=1:numel(value)
					value{i} = decodeValue(this, value{i});
				end
			end
			if isstruct(value)
				fn = fieldnames(value);
				for i=1:numel(value)
					for j=1:numel(fn)
						value(i).(fn{j}) = decodeValue(this, value(i).(fn{j}));
					end
				end
				value = cell2struct(value, fn, 1);
				for i=1:numel(fn)
					tmp = cellfun(@this.decodeValue, {value.(fn{i})}, 'UniformOutput', false);
					[value.(fn{i})] = tmp{:};
				end
			elseif isobject(value)
			end
		end

		function node = dict2array(~, node, ~)
		end
	end

	methods (Access = protected, Abstract)
		str = loadFromFile (this, fileName)
		node = deserializeNodes (this, str)
	end
end
