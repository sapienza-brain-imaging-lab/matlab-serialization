classdef serializer < handle & matlab.mixin.Heterogeneous
	properties (GetAccess = public, SetAccess = protected)
		Format(1,1)					string
		SupportDictionaries(1,1)	logical = false
	end

	methods (Static, Access = public)
		function reset
			io.serialization.Class.reset();
			getSerializer();
		end

		function serializer = get (format)
			arguments
				format(1,1)		string
			end

			serializer = getSerializer(format);
		end
	end

	methods (Access = public, Sealed)
		function value = serialize (this, node, options, args)
			arguments
				this(1,1)		io.serializer
				node(1,:)		io.serialization.Node
				options(1,1)	io.serialization.SerializationOptions
				args.?io.serialization.SerializationOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end

			value = serializeNodes(this, node, options);
			if strlength(options.OutputFile) > 0
				saveToFile(this, value, options.OutputFile, options);
			end
		end

		function [node, value] = load (this, fileName, options, args)
			arguments
				this(1,1)		io.serializer
				fileName(1,1)	string {mustBeFile}
				options(1,1)	io.serialization.DeserializationOptions
				args.?io.serialization.DeserializationOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end

			value = loadFromFile(this, fileName, options);
			node = deserializeNodes(this, value, options);
		end

		function node = deserialize (this, value, options, args)
			arguments (Input)
				this(1,1)		io.serializer
				value
				options(1,1)	io.serialization.DeserializationOptions
				args.?io.serialization.DeserializationOptions
			end

			arguments (Output)
				node(1,:)		io.serialization.Node
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end

			node = deserializeNodes(this, value, options);
		end
	end

	methods (Access = protected)
		function saveToFile (~, value, fileName, options)
			writelines(value, fileName, Encoding=options.Encoding);
		end

		function value = loadFromFile (~, fileName, options)
			value = fileread(fileName, Encoding=options.Encoding);
		end
	end

	methods (Access = protected, Abstract)
		node = deserializeNodes (this, str, options)
		str = serializeNodes (this, node, options)
	end
end

function serializer = getSerializer (format)
	persistent serializers
	if isempty(serializers) || nargin == 0
		P = meta.package.fromName('io.serialization');
		C = P.ClassList;
		C = C(arrayfun(@(x)any(strcmp({x.SuperclassList.Name}, 'io.serializer')), C));
		serializers = arrayfun(@(x)feval(x.Name), C, 'UniformOutput', false);
		serializers = cat(2, serializers{:});
		serializer = [];
	end
	if isempty(serializers)
		error('io:serialization:unknownformat', 'Unknown serialization format "%s".', format);
	end
	if nargin
		serializer = serializers([serializers.Format] == format);
		if isempty(serializer)
			error('io:serialization:unknownformat', 'Unknown serialization format "%s".', format);
		end
	end
end

