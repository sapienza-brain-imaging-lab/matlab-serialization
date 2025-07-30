classdef Encoder < io.serializer
	properties (Access = private, Transient)
		currentNode
	end

	methods (Access = ?io.serializable, Sealed)
		function value = encode (this, obj, fileName, options)
			arguments
				this(1,1)		io.serialization.Encoder
				obj				io.serializable
				fileName(1,1)	string = string(missing)
				options(1,1)	struct = struct
			end

			initialize(this, options);
			this.currentNode = [];
			nodes = encodeArray(this, [], obj);
			value = serializeNodes(this, nodes);
			if ~ismissing(fileName)
				saveToFile(this, value, fileName);
			end
		end
	end

	methods (Access = private)
		function node = encodeArray (this, node, obj)
			[classInfo, classTree] = io.serialization.Dictionary.getClass(class(obj));
			if isempty(node)
				node = createRootNodes(this, obj, classInfo, classTree);
			end
			for i=1:numel(node)
				if classInfo.Serializable
					for j=1:length(classTree)
						node(i) = encodeClassInstance(this, obj(i), node(i), classTree(j));
					end
				end
				node(i) = encodeClassInstance(this, obj(i), node(i), classInfo);
			end
			if ~isempty(classInfo.AfterEncoding)
				node = classInfo.AfterEncoding(obj, node, this);
			end
			if length(node) > 1 && strlength(classInfo.DictionaryKey) > 0
				node = array2dict(this, node, classInfo.DictionaryKey);
			end
		end

		function node = encodeClassInstance (this, obj, node, classInfo)
			if ~isempty(classInfo.BeforeEncoding)
				obj = classInfo.BeforeEncoding(obj, node, this);
			end
			for i=1:length(classInfo.PropertyList)
				node = encodeClassProperty(this, obj, node, classInfo.PropertyList(i));
			end
		end

		function node = encodeClassProperty (this, obj, node, property)
			if ismissing(property.PropertyName)
				value = [];
			else
				value = obj.(property.PropertyName);
			end
			if ~isempty(property.Encoder)
				value = feval(property.Encoder, obj, value);
			end
			if ~property.Optional || ~all(ismissing(value(:)))
				node = encodeProperty(this, node, property, value);
			end
		end
	end

	methods (Access = protected)
		function node = encodeProperty (this, node, property, value)
			node = encodeValue(this, node, property.SerializedName, value);
		end

		function node = encodeValue (this, node, name, value)
			if ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				if ~isempty(this.MissingString)
					value(~(strlength(value) > 0)) = this.MissingString(1);
				end
			end
			if isempty(value)
				value = [];
			elseif istable(value)
				value = table2struct(value);
			elseif iscell(value)
				for i=1:numel(value)
					node = encodeValue(this, node, name, value{i});
				end
			end
			if isnumeric(value) || isstring(value) || islogical(value)
				node = encodePrimitiveValue(this, node, name, value);
			elseif isstruct(value)
				fn = fieldnames(value);
				value = struct2cell(value(:));
				subnode = createSubNodes(this, name, size(value,2));
				for i=1:size(value,2)
					for j=1:numel(fn)
						subnode(i) = encodeValue(this, subnode(i), fn{j}, value{j,i});
					end
				end
				node = assignSubNodes(this, node, name, subnode);
			elseif isobject(value)
				subnode = createSubNodes(this, name, size(value));
				subnode = encodeArray(this, subnode, value);
				node = assignSubNodes(this, node, name, subnode);
			else
				warning('Cannot serialize object of type "%s".', class(value));
			end
		end

		function node = array2dict(~, node, ~)
		end
	end

	methods (Access = protected, Abstract)
		node = createRootNodes (this, obj, classInfo, classTree)
		node = createSubNodes (this, name, siz)
		node = encodePrimitiveValue (this, node, name, value)
		node = assignSubNodes (this, parent, name, node)
		str = serializeNodes (this, node)
		saveToFile (this, str, fileName)
	end
end