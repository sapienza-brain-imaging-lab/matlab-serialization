classdef (Sealed) JsonDecoder < io.serialization.Decoder
	methods (Access = public, Static)
		function this = decode (text, options)
			arguments
				text(1,1)		string
				options(1,1)	io.serialization.JsonDecodingOptions = io.serialization.JsonDecodingOptions
			end

			if isfile(text)
				options.FileName = io.abspath(text);
				options.ReferenceFolder = fileparts(options.FileName);
				text = fileread(options.FileName, Encoding=options.Encoding);
			else
				options.FileName = missing;
			end
			value = jsondecode(text);
			this = io.serialization.JsonDecoder(value, options, true);
		end
	end

	properties (Access = private, Transient)
		node
	end

	methods (Access = private)
		function this = JsonDecoder(node, options, preprocess)
			this = this@io.serialization.Decoder("json", options);
			if nargin > 2 && preprocess
				this.node = convertStrings(this, node);
			else
				this.node = node;
			end
		end
	end

	methods
		function value = getChildValue (this, name, dataType)
			arguments
				this(1,:)		io.serialization.JsonDecoder
				name(1,1)		string {mustBeNonzeroLengthText}
				dataType		= string.empty
			end

			values = {this.node};
			for i=1:length(values)
				if ~isscalar(values{i})
					error('io:jsonnode:convertToObject', 'Cannot convert these nodes into an object array.');
				elseif isstruct(values{i}) && isfield(values{i}, name)
					values{i} = values{i}.(name);
				else
					values{i} = missing;
				end
			end
			this = cellfun(@(n)io.serialization.JsonDecoder(n, this.Options), values);
			value = getValue(this, dataType);
		end
	end

	methods (Access = protected)
		function this = beforeDecodingObjectArray (this, classTree)
			dictKey = getDictionaryKey(classTree);
			if strlength(dictKey) > 0
				if ~isscalar(this)
					error('io:jsonnode:decodeDict', 'Cannot decode an array of %s objects.', classTree(end).Name);
				end
				try
					this = dict2array(this, dictKey);
				catch
					error('Cannot decode an object array of %s.', classTree(end).Name);
				end
			end
		end

		function [value, found] = decodeProperty (this, property)
			try
				value = this.node.(property.SerializedName);
				found = true;
			catch
				value = missing;
				found = false;
			end
			if found
				subnode = io.serialization.JsonDecoder(value, this.Options);
				value = decodeValue(subnode, property.DataType);
			end
		end

		function value = decodeValue (this, dataType)
			if any(dataType == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
				[value, valid] = convertValue(this, "number");
				if ~valid
					error('io:jsonnode:convert', 'Cannot convert these nodes into numbers.');
				end
				if dataType ~= "double"
					value = feval(dataType, value);
				end
			elseif any(dataType == ["string","logical","number","datetime","duration","function_handle"])
				[value, valid] = convertValue(this, dataType);
				if ~valid
					error('io:jsonnode:convert', 'Cannot convert these nodes into %s objects.', dataType);
				end
			elseif dataType == "cell"
				if iscell(this.node)
					value = this.node;
				else
					value = num2cell(this.node);
				end
			elseif any(dataType == ["struct","table"])
				if ~isstruct(this.node)
					error('io:jsonnode:convertToStruct', 'Cannot convert these nodes into a structure array.');
				end
				if dataType == "table"
					value = struct2table(this.node);
				else
					value = this.node;
				end
			elseif strlength(dataType) > 0
				value = decodeObjectArray(splitObjectArray(this), dataType);
			else
				value = this.node;
			end
		end
	end

	methods (Access = private)
		function this = splitObjectArray (this)
			if isempty(this.node)
				this(:) = [];
			elseif ~isscalar(this.node)
				if iscell(this.node) && all(cellfun(@isscalar, this.node))
					this = cellfun(@(n)io.serialization.JsonDecoder(n, this.Options), this.node);
				elseif iscell(this.node)
					error('io:jsonnode:convertToObject', 'Cannot convert these nodes into an object array.');
				else
					this = arrayfun(@(n)io.serialization.JsonDecoder(n, this.Options), this.node);
				end
			end
		end

		function node = dict2array (this, dictionaryKey)
			node = io.serialization.JsonDecoder.empty;
			fn = fieldnames(this.node);
			for i=1:length(fn)
				value = this.node.(fn{i});
				assert(isstruct(value) && isscalar(value));
				value.(dictionaryKey) = fn{i};
				node(i) = io.serialization.JsonDecoder(value, this.Options);
			end
		end

		function value = convertStrings (this, value)
			if ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				value(strlength(value) == 0 | ismember(value, this.Options.MissingStrings)) = missing;
			elseif isstruct(value)
				fn = fieldnames(value);
				for i=1:numel(value)
					for j=1:length(fn)
						value(i).(fn{j}) = convertStrings(this, value(i).(fn{j}));
					end
				end
			elseif iscell(value)
				value = cellfun(@(v)convertStrings(this,v), value, UniformOutput=false);
			end
		end

		function [value, valid] = convertValue (this, dataType)
			str = this.node;
			valid = true;
			switch dataType
				case "string"
					if isstring(str)
						value = str;
					elseif isnumeric(str) || islogical(str)
						value = string(str);
					else
						valid = false;
					end
				case "logical"
					if islogical(str)
						value = str;
					elseif isnumeric(str)
						value = logical(str);
					elseif isstring(str)
						value = double(string(str));
						value(strcmpi(str, "true")) = 1;
						value(strcmpi(str, "false")) = 0;
						value = value == 1;
						valid = all(ismember(value, [0,1]));
					else
						valid = false;
					end
				case "number"
					if isnumeric(str)
						value = str;
					elseif islogical(str)
						value = double(str);
					elseif isstring(str)
						value = double(string(str));
						valid = all(~isnan(value) | strcmpi(str, "nan"));
					else
						valid = false;
					end
				case "datetime"
					if isstring(str)
						try
							value = datetime(string(str));
						catch ME
							valid = false;
						end
					else
						valid = false;
					end
				case "duration"
					if isstring(str)
						try
							value = duration(string(str));
							valid = true;
						catch ME
							valid = false(size(str));
						end
					else
						valid = false;
					end
				case "function_handle"
					if isstring(str)
						value = cell(size(str));
						for i=1:numel(str)
							try
								value{i} = str2func(str(i));
							catch ME
								valid = false;
								break;
							end
						end
					else
						valid = false;
					end
			end
		end
	end
end
