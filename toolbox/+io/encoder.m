classdef (Sealed) encoder < handle
	properties (GetAccess = public, SetAccess = immutable)
		Options(1,1)		io.serialization.EncodingOptions
	end

	methods
		function this = encoder (options, args)
			arguments
				options(1,1)	io.serialization.EncodingOptions = io.serialization.EncodingOptions
				args.?io.serialization.EncodingOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end
			this.Options = options;
		end

		function node = encode (this, value, options, args)
			arguments (Input)
				this(1,1)		io.encoder
				value
				options(1,1)	io.serialization.ValueEncodingOptions = io.serialization.ValueEncodingOptions
				args.?io.serialization.ValueEncodingOptions
			end

			arguments (Output)
				node(1,:)	io.serialization.Node
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end

			if isa(value, 'io.serialization.Node')
				node = value;
			else
				node = encodeValue(this, io.serialization.Node.empty, "", value, options);
			end
		end
	end

	methods (Access = ?io.serialization.ObjectEncoder)
		function node = encodeValue (this, parent, name, value, options)
			if options.Optional && all(ismissing(value(:)))
				node = io.serialization.Node.empty;
				return
			end

			if strlength(this.Options.MissingString) > 0 && isstringish(value)
				value = string(value);
				value(~(strlength(value) > 0)) = this.Options.MissingString;
			end
			if istable(value)
				value = table2struct(value);
			end

			if isprimitive(value)
				node = createNodes(this, parent, name, options);
				node.value = value;
			elseif iscell(value)
				node(numel(value)) = io.serialization.Node;
				for i=1:numel(value)
					node(i) = encodeValue(this, parent, name, value{i}, options);
				end
			elseif isstruct(value)
				node = encodeStructure(this, parent, name, value, options);
			elseif isobject(value)
				objectEncoder = io.serialization.ObjectEncoder(this, value, options);
				node = encode(objectEncoder, parent, name);
			else
				warning('io:encoder:cannotserialize', 'Cannot serialize object of type "%s".', class(value));
			end
		end

		function value = getProperty (~, object, property)
			value = object.(property.PropertyName);
		end

		function node = createNodes (this, parent, name, options, siz)
			if nargin < 4, options = io.serialization.ValueEncodingOptions; end
			if nargin < 5, siz = 1; end
			node(prod(siz)) = io.serialization.Node;
			if ~isempty(node)
				if ~(strlength(name) > 0)
					name = this.Options.RootName;
				end
				[node.name] = deal(name);
				if ~isempty(parent)
					[node.parent] = deal(parent);
				end
				[node.serializationMode] = deal(options.SerializationMode);
				[node.array] = deal(options.Array);
				[node.arrayItemName] = deal(options.ArrayItemName);
			end
		end
	end

	methods (Access = private)
		function node = encodeStructure (this, parent, name, value, options)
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

			node = createNodes(this, parent, name, options, size(value));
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
					child = encodeValue(this, node(i), fn(j), value(i).(fn(j)), io.serialization.ValueEncodingOptions);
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
