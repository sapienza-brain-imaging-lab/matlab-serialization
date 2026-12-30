%JSONENCODER Class for encoding MATLAB objects to JSON format
%   This class provides functionality to serialize MATLAB objects, arrays,
%   and structures into JSON format. It supports all basic MATLAB types
%   and custom objects that inherit from mixin.serializable.
%
%   Features:
%   - Automatic type conversion to JSON-compatible formats
%   - Support for array serialization
%   - Dictionary format encoding for object arrays
%   - Pretty printing option
%   - Special handling for Inf/NaN values
%
%   Supported MATLAB types:
%   - Numeric arrays
%   - Logical arrays
%   - Strings and character arrays
%   - Cell arrays
%   - Structures and tables
%   - Function handles
%   - datetime and duration
%   - Enums and categorical arrays
%   - Custom objects (via mixin.serializable)
%
%   Example:
%      % Create encoder for an object
%      encoder = JsonEncoder.encode(obj);
%      % Get JSON string
%      json = write(encoder);
%
%   See also IO.SERIALIZATION.ENCODER, IO.SERIALIZATION.JSONENCODINGOPTIONS
classdef (Sealed) JsonEncoder < io.serialization.Encoder
	properties (GetAccess = private, Transient)
		%DATA Internal representation of the JSON structure
		data
	end

	methods (Access = public, Static)
		function encoder = encode (data, fileName, options)
			%ENCODE Create an encoder for MATLAB data
			%   ENCODER = ENCODE(DATA) creates an encoder for the given data
			%
			%   ENCODER = ENCODE(DATA, FILENAME) also specifies a file to
			%   save the JSON output
			%
			%   ENCODER = ENCODE(DATA, FILENAME, OPTIONS) uses custom
			%   encoding options
			%
			%   Input arguments:
			%   - DATA: MATLAB value to encode
			%   - FILENAME: Optional output file path
			%   - OPTIONS: Optional JsonEncodingOptions object
			%
			%   Output arguments:
			%   - ENCODER: Configured JsonEncoder instance
			arguments
				data
				fileName(1,1)	string = missing
				options(1,1)	io.serialization.JsonEncodingOptions = io.serialization.JsonEncodingOptions
			end

			options = io.serialization.Encoder.setFileOptions(options, fileName);
			encoder = io.serialization.JsonEncoder(options);
			setValue(encoder, data);
		end
	end

	methods (Access = private)
		function this = JsonEncoder (options)
			arguments
				options(1,1)	io.serialization.JsonEncodingOptions = io.serialization.JsonEncodingOptions
			end

			this = this@io.serialization.Encoder("json", options);
		end
	end

	methods (Access = public, Sealed)
		function [varargout] = write (this)
			%WRITE Generate JSON output
			%   STR = WRITE(OBJ) converts the encoded data to a JSON string
			%
			%   WRITE(OBJ) writes the JSON to the file specified in the
			%   options, if any
			%
			%   The JSON output respects the following options:
			%   - PrettyPrint: For formatted output
			%   - ConvertInfAndNaN: For handling special numeric values
			%   - Encoding: For file output character encoding
			%
			%   Output arguments:
			%   - STR: JSON string (if no filename or output requested)
			arguments (Input)
				this(1,1)		io.serialization.JsonEncoder
			end

			text = jsonencode(this.data, ...
				PrettyPrint = this.Options.PrettyPrint, ...
				ConvertInfAndNaN = this.Options.ConvertInfAndNaN);
			hasFilename = strlength(this.Options.FileName) > 0;
			if hasFilename
				writelines(text, this.Options.FileName, Encoding=this.Options.Encoding);
			end
			if nargout || ~hasFilename
				varargout{1} = text;
			end
		end

		function addChild (this, name, value, optional)
			%ADDCHILD Add a named value to the JSON structure
			%   ADDCHILD(OBJ, NAME, VALUE) adds a field named NAME with
			%   the given VALUE to the current JSON object
			%
			%   ADDCHILD(OBJ, NAME, VALUE, OPTIONAL) specifies if the
			%   value is optional (missing values are skipped if true)
			%
			%   Input arguments:
			%   - NAME: Field name (must be valid MATLAB variable name)
			%   - VALUE: Value to encode
			%   - OPTIONAL: Logical flag for optional values
			%
			%   Throws a warning if the current node cannot accept children
			arguments
				this(1,1)		io.serialization.JsonEncoder
				name(1,1)		string {mustBeValidVariableName}
				value
				optional(1,1)	logical = false
			end

			if ~isstruct(this.data) || ~isscalar(this.data)
				warning('You cannot add a child to this node, because it does not contain a scalar object.');
			end

			[value, shouldEncode] = encodeValue(this, value, optional);
			if shouldEncode
				this.data.(name) = value;
			end
		end

		function setValue (this, value, optional)
			%SETVALUE Set the value for the current JSON node
			%   SETVALUE(OBJ, VALUE) sets the encoded value for this node
			%
			%   SETVALUE(OBJ, VALUE, OPTIONAL) specifies if the value
			%   is optional (missing values are skipped if true)
			%
			%   The value undergoes automatic type conversion according
			%   to the JSON format requirements. Arrays can be forced to
			%   encode as JSON arrays using the EncodeAsArray option.
			%
			%   Input arguments:
			%   - VALUE: Value to encode
			%   - OPTIONAL: Logical flag for optional values
			arguments (Input)
				this(1,1)		io.serialization.JsonEncoder
				value
				optional(1,1)	logical = false
			end

			[value, shouldEncode] = encodeValue(this, value, optional);
			if shouldEncode
				if this.Options.EncodeAsArray && isscalar(value)
					this.data = {value};
				else
					this.data = value;
				end
			end
		end
	end

	methods (Access = private)
		% Internal method to encode a MATLAB value into a JSON-compatible format
		%
		% Syntax:
		%   [value, shouldEncode] = encodeValue(encoder, value, optional)
		%
		% Parameters:
		%   value - The MATLAB value to encode
		%   optional - Logical indicating if the value can be missing
		%
		% Returns:
		%   value - The encoded value in JSON-compatible format
		%   shouldEncode - Logical indicating if the value should be included
		%
		% Description:
		%   Handles type conversion of MATLAB values to JSON-compatible formats:
		%   - Converts enums, datetime, duration to strings
		%   - Processes structures and tables
		%   - Handles cell arrays and objects
		%   - Manages missing values according to options
		%
		function [value, shouldEncode] = encodeValue (this, value, optional)
			if isa(value, 'function_handle')
				value = string(func2str(value));
			end
			if optional && all(ismissing(value(:)))
				shouldEncode = false;
				return
			end

			shouldEncode = true;
			if isdatetime(value) || isduration(value)
				value = timeToString(value);
			elseif isenum(value) || iscategorical(value)
				value = string(value);
			elseif ischar(value) || iscellstr(value) || isstring(value)
				value = string(value);
				value(~(strlength(value) > 0)) = this.Options.MissingString;
			elseif isa(value, 'function_handle')
				value = string(func2str(value));
			elseif isstruct(value)
				value = encodeStructureArray(this, value);
			elseif istable(value)
				value = encodeStructureArray(this, table2struct(value));
			elseif isobject(value)
				child = encodeObjectArray(this, "", value);
				if isempty(child)
					value = [];
				elseif isscalar(value)
					value = child.data;
				else
					value = {child.data};
				end
			elseif iscell(value)
				value = cellfun(@(v) encodeValue(this, v, false), value, UniformOutput=false);
			elseif ~isnumeric(value) && ~islogical(value)
				warning('io:encoder:cannotserialize', 'Cannot serialize object of type "%s".', class(value));
				shouldEncode = false;
				return
			end
		end

		% Encodes a MATLAB structure array into a JSON array of objects
		%
		% Syntax:
		%   evalue = encodeStructureArray(encoder, value)
		%
		% Parameters:
		%   value - The structure array to encode
		%
		% Returns:
		%   evalue - Cell array of encoded structures or single structure
		%
		% Description:
		%   Converts a MATLAB structure array into a JSON-compatible format.
		%   For scalar structures, returns a single object.
		%   For structure arrays, returns a cell array of objects.
		%   Each field is encoded recursively.
		%
		function evalue = encodeStructureArray (this, value)
			evalue = cell(1, numel(value));
			fn = fieldnames(value);
			for i=1:length(evalue)
				for j=1:length(fn)
					[val, shouldEncode] = encodeValue(this, value(i).(fn{j}), false);
					if shouldEncode
						evalue{i}.(fn{j}) = val;
					end
				end
			end
			if isscalar(evalue)
				evalue = evalue{1};
			end
		end
	end

	methods (Access = protected)
		function child = createObjectNode(this, ~)
			child = io.serialization.JsonEncoder(this.Options);
			child.data = struct;
		end

		% Encodes a property of an object into the JSON structure
		%
		% Syntax:
		%   encodeObjectProperty(encoder, property, value)
		%
		% Parameters:
		%   property - Property metadata (containing serialization settings)
		%   value - The value to encode
		%
		% Description:
		%   Internal method that handles the encoding of individual object properties.
		%   Respects the property's serialization settings, including optional status
		%   and array encoding preferences.
		%
		function encodeObjectProperty (this, property, value)
			[value, shouldEncode] = encodeValue(this, value, property.Optional);
			if shouldEncode
				if property.EncodeAsArray > 0 && isscalar(value)
					value = {value};
				end
				this.data.(property.SerializedName) = value;
			end
		end

		function this = afterEncodingObjectArray (this, classTree)
			if isempty(this), return; end
			dictKey = getDictionaryKey(classTree);
			if strlength(dictKey) > 0
				try
					this = array2dict(this, dictKey);
				catch
					error('io:serialize:dict', "Failed to create dictionary with key '%s' from object(s) of class '%s'.", dictKey, classTree(end).Name);
				end
			end
		end
	end

	methods (Access = private)
		% Converts an array of objects into a dictionary format
		%
		% Syntax:
		%   encoder = array2dict(encoder, dictionaryKey)
		%
		% Parameters:
		%   dictionaryKey - The field name to use as dictionary key
		%
		% Returns:
		%   encoder - Modified encoder with dictionary format
		%
		% Description:
		%   Converts an array of encoded objects into a dictionary where
		%   each object is indexed by the value of the specified key.
		%   The key field is removed from the objects after conversion.
		%   Throws an error if the key is not a scalar string or if
		%   the conversion fails.
		%
		function this = array2dict(this, dictionaryKey)
			value = {this.data};
			name = cellfun(@(n)n.(dictionaryKey), value, UniformOutput=false);
			assert(all(cellfun(@isstring, name)));
			assert(all(cellfun(@isscalar, name)));
			value = cellfun(@(n)rmfield(n, dictionaryKey), value, UniformOutput=false);
			value = [name; value];
			value = struct(value{:});
			this = this(1);
			setValue(this, value);
		end
	end
end
