classdef (Sealed) JsonDecoder < io.serialization.Decoder
	methods (Access = public, Static)
		function this = load (fileName, options)
			arguments
				fileName(1,1)	string {mustBeFile}
				options(1,1)	io.serialization.JsonDecodingOptions = io.serialization.JsonDecodingOptions
			end

			text = fileread(fileName, Encoding=options.Encoding);
			value = jsondecode(text);
			this = io.serialization.JsonDecoder(value, options, true);
		end

		function this = decode (text, options)
			arguments
				text(1,1)		string
				options(1,1)	io.serialization.JsonDecodingOptions = io.serialization.JsonDecodingOptions
			end

			value = jsondecode(text);
			this = io.serialization.JsonDecoder(value, options, true);
		end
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
		function value = getValue (this, dataType)
			arguments
				this(1,:)		io.serialization.JsonDecoder
				dataType(1,1)	string = missing
			end

			if any(dataType == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
				[value, valid] = convertValue(this, "number");
				if ~all(valid(:))
					error('io:jsonnode:convert', 'Cannot convert these nodes into numbers.');
				end
				if dataType ~= "double"
					value = feval(dataType, value);
				end
			elseif any(dataType == ["string","logical","number","datetime","duration","function_handle"])
				[value, valid] = convertValue(this, dataType);
				if ~all(valid(:))
					error('io:jsonnode:convert', 'Cannot convert these nodes into %s objects.', dataType);
				end
			elseif dataType == "cell"
				value = decodeValue(this, this.node);
				if ~iscell(value)
					value = num2cell(value);
				end
			elseif any(dataType == ["struct","table"])
				value = decodeValue(this, this.node);
				if ~isstruct(value)
					error('io:jsonnode:convertToStruct', 'Cannot convert these nodes into a structure array.');
				end
				if dataType == "table"
					value = struct2table(value);
				end
			elseif strlength(dataType) > 0
				value = decodeObjectArray(splitObjectArray(this), dataType);
			else
				value = decodeValue(this, this.node);
			end
		end
	end

	methods (Access = protected)
		function this = beforeDecodingObjectArray (this)
			if strlength(this(1).classInfo(end).DictionaryKey) > 0
				if ~isscalar(this)
					error('io:jsonnode:decodeDict', 'Cannot decode an object array of %s.', this.classsInfo(end).Name);
				end
				this = dict2array(this, this.classInfo.DictionaryKey);
			end
		end

		function [value, found] = decodeProperty (this, property)
			try
				value = this.node.(property.SerializedName);
				found = true;
			catch
				if property.Optional
					value = missing;
					found = false;
				else
					error('io:decoder:noprop', "Property '%s' not found in object of class '%s'.", property.SerializedName, this.classInfo(end).Name);
				end
			end
			if found
				node = io.serialization.JsonDecoder(value, this.Options);
				value = getValue(node, property.DataType);
			end
		end
	end

	methods (Access = private)
		function this = splitObjectArray (this)
			if isempty(this.node)
				this(:) = [];
			elseif isscalar(this.node)
				if iscell(this.node)
					this.node = this.node{1};
				end
			else
				if iscell(this.node)
					this = cellfun(@(n)io.serialization.JsonDecoder(n, this.Options), this.node);
				else
					this = arrayfun(@(n)io.serialization.JsonDecoder(n, this.Options), this.node);
				end
			end
		end

		function value = decodeValue (this, value)
			if ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				value(strlength(value) == 0 | ismember(value, this.Options.MissingStrings)) = missing;
			elseif isstruct(value)
				fn = fieldnames(value);
				for i=1:numel(value)
					for j=1:length(fn)
						value(i).(fn{j}) = decodeValue(this, value(i).(fn{j}));
					end
				end
			elseif iscell(value)
				value = cellfun(@(v)decodeValue(this,v), value, UniformOutput=false);
			end
		end

		function node = dict2array (this, dictionaryKey)
			node = io.serialization.JsonEncoder.empty;
			fn = fieldnames(this.node);
			for i=1:length(fn)
				value = this.node.(fn{i});
				assert(isstruct(value) && isscalar(value), 'Cannot decode an object array of %s.', this.classsInfo(end).Name);
				value.(dictionaryKey) = fn{i};
				node(i) = io.serialization.JsonEncoder(value, options);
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
			switch dataType
				case "string"
					try
						value = string(str);
						valid = true(size(str));
					catch
						value = str;
						valid = false(size(str));
					end
				case "logical"
					if islogical(str)
						value = str;
						valid = true(size(value));
					elseif isnumeric(str)
						value = logical(str);
						valid = true(size(value));
					elseif isstring(str)
						value = double(string(str));
						value(strcmpi(str, "true")) = 1;
						value(strcmpi(str, "false")) = 0;
						valid = ismember(value, [0,1]);
						value = value == 1;
					else
						valid = false(size(str));
					end
				case "number"
					if isnumeric(str)
						value = str;
						valid = true(size(value));
					elseif isstring(str)
						value = double(string(str));
						valid = ~isnan(value) | strcmpi(str, "nan");
					else
						valid = false(size(str));
					end
				case "datetime"
					if isstring(str)
						try
							value = datetime(string(str));
							valid = true(size(str));
						catch ME
							valid = false(size(str));
						end
					else
						valid = false(size(str));
					end
				case "duration"
					if isstring(str)
						try
							value = duration(string(str));
							valid = true(size(str));
						catch ME
							valid = false(size(str));
						end
					else
						valid = false(size(str));
					end
				case "function_handle"
					if isstring(str)
						value = cell(size(str));
						valid = true(size(value));
						for i=1:numel(str)
							try
								value{i} = str2func(str(i));
							catch ME
								value{i} = missing;
								valid(i) = false;
							end
						end
					else
						valid = false(size(str));
					end
			end
		end
	end
end
