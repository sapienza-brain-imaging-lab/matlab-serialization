classdef (Sealed) decoder < handle
	properties (GetAccess = public, SetAccess = immutable)
		Options(1,1)		io.serialization.DecodingOptions
	end

	methods
		function this = decoder (options, args)
			arguments
				options(1,1)	io.serialization.DecodingOptions = io.serialization.DecodingOptions
				args.?io.serialization.DecodingOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end
			this.Options = options;
		end

		function value = decode (this, node, className)
			arguments
				this(1,1)		io.decoder
				node(1,:)		io.serialization.Node
				className		string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
			end

			value = decodeValue(this, node, className);
		end
	end

	methods (Access = ?io.serialization.ObjectDecoder)
		function value = decodeValue (this, node, className)
			if strlength(className) > 0
				objectDecoder = io.serialization.ObjectDecoder(this, className);
				value = decode(objectDecoder, node);
			else
				value = getNodeValues(this, node);
			end
		end

		function object = setProperty (~, object, property, value)
			object.(property.PropertyName) = value;
		end
	end

	methods (Access = private)
		function value = getNodeValues (this, node)
			if isempty(node)
				value = [];
			elseif isscalar(node)
				value = getNodeValue(this, node);
			else
				value = arrayfun(@(n)getNodeValue(this,n), node, UniformOutput=false);
				if all(cellfun(@isscalar, value))
					try %#ok<TRYNC>
						value = cat(2, value{:});
					end
				end
			end
		end

		function value = getNodeValue (this, node)
			if isempty(node.children)
				value = node.value;
				if isstring(value)
					value(ismember(value, this.Options.MissingStrings)) = string(missing);
				end
			else
				value = struct;
				[propname, ~, idx] = unique(string([node.children.name]), "stable");
				for i=1:length(propname)
					value.(propname(i)) = getNodeValues(this, node.children(idx == i));
				end
			end
		end
	end
end
