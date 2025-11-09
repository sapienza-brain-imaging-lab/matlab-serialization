%JSONDECODER Class for decoding JSON data into MATLAB objects
%   This class provides functionality to decode JSON strings or files into
%   MATLAB objects. It handles type conversion and supports complex object
%   structures including arrays, nested objects, and custom classes.
%
%   The decoder supports conversion of JSON data to various MATLAB types:
%   - Numeric types (int8, uint8, ..., double)
%   - String, logical, datetime, duration
%   - Function handles
%   - Cell arrays and structures
%   - Tables
%   - Custom objects (must inherit from mixin.serializable)
%
%   Example:
%      % Decode a JSON string
%      decoder = JsonDecoder.decode(jsonStr);
%      obj = decoder.getValue();
%
%      % Decode from a JSON file with options
%      options = JsonDecodingOptions('FileName', 'data.json');
%      decoder = JsonDecoder.decode(missing, options);
%
%   See also IO.SERIALIZATION.JSONENCODINGPTIONS, JSONDECODE, MIXIN.SERIALIZABLE
classdef (Sealed) JsonDecoder < io.serialization.Decoder
	methods (Access = public, Static)
		function this = decode (text, options)
			%DECODE Create a decoder from JSON text or file
			%   DECODER = DECODE(TEXT) creates a decoder from a JSON string
			%   
			%   DECODER = DECODE(TEXT, OPTIONS) uses specified decoding options
			%   
			%   Input arguments:
			%   - TEXT: JSON string to decode or missing if reading from file
			%   - OPTIONS: Optional JsonDecodingOptions object
			%   
			%   Output arguments:
			%   - DECODER: JsonDecoder instance ready to decode objects
			arguments
				text(1,1)		string
				options(1,1)	io.serialization.JsonDecodingOptions = io.serialization.JsonDecodingOptions
			end

			options = io.serialization.Decoder.setFileOptions(options, text);
			if ~ismissing(options.FileName)
				text = fileread(options.FileName, Encoding=options.Encoding);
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
		function value = getChildValue (this, name, arg)
			%GETCHILDVALUE Get value of a child node by name
			%   VALUE = GETCHILDVALUE(OBJ, NAME) gets the value of the child
			%   node with the specified name from a JSON object
			%   
			%   VALUE = GETCHILDVALUE(OBJ, NAME, DATATYPE) converts the value
			%   to the specified MATLAB data type
			%   
			%   Input arguments:
			%   - NAME: Name of the child node (field) to retrieve
			%   - DATATYPE: Optional target data type for conversion
			%   
			%   Output arguments:
			%   - VALUE: Value of the child node, converted to the specified type
			%   
			%   Throws an error if the JSON structure cannot be converted to
			%   the requested object array format
			arguments
				this(1,:)		io.serialization.JsonDecoder
				name(1,1)		string {mustBeNonzeroLengthText}
				arg.DataType	string {mustBeScalarOrEmpty} = string.empty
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
			value = getValue(this, arg.DataType);
		end
	end

	methods (Access = protected)
		function this = beforeDecodingObjectArray (this, classTree)
			%BEFOREDECODINGOBJECTARRAY Prepare for decoding an array of objects
			%   OBJ = BEFOREDECODINGOBJECTARRAY(OBJ, CLASSTREE) prepares the
			%   decoder for handling an array of objects, converting from
			%   dictionary format if necessary
			%   
			%   This method handles special cases where objects are stored in
			%   a dictionary format with keys as identifiers. It can convert
			%   such dictionaries into proper object arrays.
			%   
			%   Input arguments:
			%   - CLASSTREE: Array of class metadata for the target type
			%   
			%   Output arguments:
			%   - OBJ: Updated decoder instance ready for array decoding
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
			%DECODEPROPERTY Decode a single property of an object
			%   [VALUE, FOUND] = DECODEPROPERTY(OBJ, PROPERTY) attempts to
			%   decode a single property from the current JSON node
			%   
			%   The method looks for the property using its serialized name
			%   and converts it to the appropriate MATLAB data type
			%   
			%   Input arguments:
			%   - PROPERTY: Property metadata containing serialization info
			%   
			%   Output arguments:
			%   - VALUE: Decoded property value, or missing if not found
			%   - FOUND: Logical indicating if property was found in JSON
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
			%DECODEVALUE Convert a JSON value to a specific MATLAB data type
			%   VALUE = DECODEVALUE(OBJ, DATATYPE) converts the current JSON
			%   node to a MATLAB value of the specified type
			%   
			%   Supported data types:
			%   - Numeric types (int8, uint8, int16, uint16, ..., double)
			%   - string, logical
			%   - datetime, duration
			%   - function_handle
			%   - cell, struct, table
			%   - Custom classes (must inherit from mixin.serializable)
			%   
			%   Input arguments:
			%   - DATATYPE: Target MATLAB data type as string
			%   
			%   Output arguments:
			%   - VALUE: Converted MATLAB value
			%   
			%   Throws an error if conversion to the specified type fails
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
			%SPLITOBJECTARRAY Split a JSON node into an array of decoders
			%   OBJ = SPLITOBJECTARRAY(OBJ) splits the current JSON node into
			%   an array of JsonDecoder objects, each handling one element
			%   
			%   This method is used internally to handle JSON arrays and
			%   prepare them for object array decoding
			%   
			%   Throws an error if the JSON structure cannot be converted
			%   to the required array format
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
			%DICT2ARRAY Convert a JSON dictionary to an array of decoders
			%   NODE = DICT2ARRAY(OBJ, DICTIONARYKEY) converts a JSON object
			%   used as a dictionary into an array of JsonDecoder objects
			%   
			%   This method is used when JSON objects are stored in a
			%   dictionary format with keys as identifiers. Each key-value
			%   pair becomes an element in the resulting array.
			%   
			%   Input arguments:
			%   - DICTIONARYKEY: Field name to store the dictionary key in
			%   
			%   Output arguments:
			%   - NODE: Array of JsonDecoder objects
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
			%CONVERTSTRINGS Convert string representations in JSON to MATLAB strings
			%   VALUE = CONVERTSTRINGS(OBJ, VALUE) converts character arrays,
			%   cell strings, and string arrays in the JSON data to MATLAB
			%   strings, handling missing values according to options
			%   
			%   The method recursively processes structures and cell arrays
			%   to convert all string representations consistently
			%   
			%   Input arguments:
			%   - VALUE: Value to convert
			%   
			%   Output arguments:
			%   - VALUE: Converted value with consistent string representation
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
			%CONVERTVALUE Convert JSON value to a specific MATLAB type
			%   [VALUE, VALID] = CONVERTVALUE(OBJ, DATATYPE) attempts to
			%   convert the current JSON node to the specified MATLAB type
			%   
			%   Supported conversions:
			%   - To string: from numeric, logical, or string
			%   - To logical: from numeric, logical, or string ("true"/"false")
			%   - To number: from numeric, logical, or string
			%   - To datetime: from string
			%   - To duration: from string
			%   - To function_handle: from string
			%   
			%   Input arguments:
			%   - DATATYPE: Target MATLAB type as string
			%   
			%   Output arguments:
			%   - VALUE: Converted value
			%   - VALID: Logical indicating if conversion was successful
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
