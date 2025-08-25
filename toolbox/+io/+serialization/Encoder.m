classdef (Sealed) Encoder < io.serializer
	properties (GetAccess = public, SetAccess = immutable)
		Options(1,1)		io.serialization.EncodingOptions
	end

	properties (GetAccess = ?io.serialization.ObjectEncoder, SetAccess = immutable)
		Formatter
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
				this(1,1)	io.serialization.Encoder
				value
			end

			arguments (Output)
				node(1,:)	io.serialization.EncodedNode
			end

			if isa(value, 'io.serialization.EncodedNode')
				node = value;
			else
				node = encodeValue(this, io.serialization.EncodedNode.empty, "", value);
				if length(node) > 1 && ~this.Formatter.SupportArrayRoot
					root = createNodes(this, io.serialization.EncodedNode.empty, "");
					copy(node, root);
					node = root;
				end
			end
		end
	end

	methods (Access = ?io.serialization.ObjectEncoder)
		function node = encodeValue (this, parent, name, value)
			if strlength(this.Options.MissingString) > 0 && isstringish(value)
				value = string(value);
				value(~(strlength(value) > 0)) = this.Options.MissingString;
			end
			if istable(value)
				value = table2struct(value);
			end

			if isprimitive(value)
				node = createNodes(this, parent, name);
				node.value = value;
			elseif iscell(value)
				node = io.serialization.EncodedNode.create(size(value));
				for i=1:numel(value)
					node(i) = encodeValue(this, parent, name, value{i});
				end
			elseif isstruct(value)
				node = encodeStructure(this, parent, name, value);
			elseif isobject(value)
				objectEncoder = io.serialization.ObjectEncoder(this, value);
				node = encode(objectEncoder, parent, name);
			else
				warning('io:encoder:cannotserialize', 'Cannot serialize object of type "%s".', class(value));
			end
		end

		function node = createNodes (this, parent, name, siz)
			if nargin < 4, siz = [1 1]; end
			node = io.serialization.EncodedNode.create(siz);
			if ~isempty(node)
				if ~(strlength(name) > 0)
					name = this.Options.RootName;
				end
				[node.name] = deal(name);
				if ~isempty(parent)
					[node.parent] = deal(parent);
				end
			end
		end
	end

	methods (Access = private)
		function node = encodeStructure (this, parent, name, value)
			fn = string(fieldnames(value));
			valueField = this.Options.ValueField;
			if any(fn == valueField)
				fn(valueField) = [];
			else
				valueField = [];
			end
			attributeField = this.Options.AttributeField;
			if any(fn == attributeField)
				fn(attributeField) = [];
			else
				attributeField = [];
			end

			node = createNodes(this, parent, name, size(value));
			for i=1:numel(value)
				if ~isempty(valueField)
					val = value(i).(valueField);
					if isprimitive(val)
						child = addChild(node(i), valueField, val);
						child.serializationMode = "value";
					else
						error('io:encoder:valuenotprimitive', 'Properties marked as value should only contain primitive values.');
					end
				end

				if ~isempty(attributeField)
					attr = value(i).(attributeField);
					if ~isstruct(attr) || ~isscalar(attr)
						error('io:encoder:attributesscalar', 'Attributes should be passed as a scalar struct.');
					end
					afn = fieldnames(attr);
					for j=1:length(afn)
						aval = attr.(afn{j});
						if isprimitive(aval)
							child = addChild(node(i), afn{j}, aval);
							child.serializationMode = "attribute";
						else
							error('io:encoder:attributesnotprimitive', 'Attributes should only contain primitive values.');
						end
					end
				end

				for j=1:length(fn)
					child = encodeValue(this, node(i), fn(j), value(i).(fn(j)));
					if strlength(this.Options.AttributeField) > 0
						[child.serializationMode] = deal("node");
					else
						[child.serializationMode] = deal("attribute");
					end
				end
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
	flag = islogical(val) || isnumerish(val) || isstringish(val) || isa(val, 'function_handle');
end
