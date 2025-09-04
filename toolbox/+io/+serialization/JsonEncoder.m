classdef (Sealed) JsonEncoder < io.serialization.Encoder
	properties (GetAccess = private, Transient)
		data
	end

	methods (Access = public, Static)
		function encoder = encode (data, options)
			arguments
				data
				options(1,1) io.serialization.JsonEncodingOptions = io.serialization.JsonEncodingOptions
			end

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
		function [varargout] = write (this, fileName)
			arguments (Input)
				this(1,1)		io.serialization.JsonEncoder
				fileName(1,1)	string = string(missing)
			end

			text = jsonencode(this.data, ...
				PrettyPrint = this.Options.PrettyPrint, ...
				ConvertInfAndNaN = this.Options.ConvertInfAndNaN);
			hasFilename = strlength(fileName) > 0;
			if hasFilename
				writelines(text, fileName, Encoding=this.Options.Encoding);
			end
			if nargout || ~hasFilename
				varargout{1} = text;
			end
		end

		function addChild (this, name, value, optional)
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
		function [value, shouldEncode] = encodeValue (this, value, optional)
			if optional && all(ismissing(value(:)))
				shouldEncode = false;
				return
			end

			shouldEncode = true;
			if isenum(value) || iscategorical(value) ...
					|| isdatetime(value) || isduration(value)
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
					error('io:serialize:dict', "Failed to create dictionary with key '%s' from object(s) of class '%s'.", dictionaryKey, classTree(end).Name);
				end
			end
		end
	end

	methods (Access = private)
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
