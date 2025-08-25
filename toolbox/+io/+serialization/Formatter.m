classdef Formatter < handle & matlab.mixin.Heterogeneous
	properties (GetAccess = public, SetAccess = protected)
		Format(1,1)					string
		SupportDictionaries(1,1)	logical = false
		SupportArrayRoot(1,1)		logical = false
	end

	methods (Access = public, Sealed)
		function value = serialize (this, node, options, fileName)
			arguments
				this(1,1)		io.serialization.Formatter
				node(1,:)		io.serialization.EncodedNode
				options(1,1)	io.serialization.EncodingOptions
				fileName(1,1)	string = string(missing)
			end

			value = serializeNodes(this, node, options);
			if strlength(fileName) > 0
				saveToFile(this, value, fileName, options);
			end
		end

		function [node, value] = load (this, fileName, options)
			arguments
				this(1,1)		io.serialization.Formatter
				fileName(1,1)	string {mustBeFile}
				options(1,1)	io.serialization.DecodingOptions
			end

			value = loadFromFile(this, fileName, options);
			node = deserializeNodes(this, value, options);
		end

		function node = deserialize (this, value, options)
			arguments (Input)
				this(1,1)		io.serialization.Formatter
				value
				options(1,1)	io.serialization.DecodingOptions
			end

			arguments (Output)
				node(1,:)		io.serialization.EncodedNode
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