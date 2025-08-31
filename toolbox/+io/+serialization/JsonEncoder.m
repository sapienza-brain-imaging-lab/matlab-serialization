classdef (Sealed) JsonEncoder < io.serialization.Encoder
	properties (GetAccess = private, Transient)
		classInfo		cell
	end

	methods
		function this = JsonEncoder (options)
			arguments
				options(1,1)	io.serialization.JsonEncodingOptions = io.serialization.JsonEncodingOptions
			end

			this = this@io.serialization.Encoder("json", options);
		end
	end

	methods (Access = public, Sealed)
		function value = encode (this, value, fileName)
			arguments (Input)
				this(1,1)		io.serialization.JsonEncoder
				value
				fileName(1,1)	string = string(missing)
			end

			[value, shouldEncode] = encodeValue(this, value, false);
			if shouldEncode
				if this.Options.EncodeAsArray && isscalar(value)
					value = {value};
				end
			else
				value = [];
			end

			value = jsonencode(value, ...
				PrettyPrint = this.Options.PrettyPrint, ...
				ConvertInfAndNaN = this.Options.ConvertInfAndNaN);
			if strlength(fileName) > 0
				writelines(value, fileName, Encoding=this.Options.Encoding);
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
				value = encodeObjectArray(this, value);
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
		end

		function evalue = encodeObjectArray (this, value)
			this.classInfo{end+1} = getClass(this, class(value));
			evalue = cell(1, numel(value));
			for i=1:numel(evalue)
				if this.classInfo{end}(end).Serializable
					evalue{i} = encodeScalarObjectToJson(value(i), this);
				else
					evalue{i} = encodeScalarObject(this, value(i));
				end
			end
			dictKey = this.classInfo{end}(end).DictionaryKey;
			if strlength(dictKey) > 0
				evalue = array2dict(this, evalue, dictKey);
			elseif isscalar(value)
				evalue = evalue{1};
			end
			this.classInfo(end) = [];
		end
	end

	methods (Access = ?io.serializable, Sealed)
		function eobject = encodeScalarSerializableObject (this, object)
			arguments
				this(1,1)	io.serialization.JsonEncoder
				object
			end

			if strcmp(class(object), this.classInfo{end}(end).Name) && isscalar(object)
				eobject = encodeScalarObject(this, object);
			else
				[value, shouldEncode] = encodeValue(this, object, false);
				if shouldEncode
					eobject = value;
				else
					eobject = [];
				end
			end
		end
	end

	methods (Access = private)
		function eobject = encodeScalarObject (this, object)
			eobject = struct;
			object = beforeEncoding(this, object, this.classInfo{end});
			properties = listProperties(this, this.classInfo{end});
			for i=1:length(properties)
				value = getObjectPropertyValue(this, object, properties(i));
				[value, shouldEncode] = encodeValue(this, value, properties(i).Optional);
				if shouldEncode
					if properties(i).EncodeAsArray > 0 && isscalar(value)
						value = {value};
					end
					eobject.(properties(i).SerializedName) = value;
				end
			end
		end

		function evalue = array2dict(this, evalue, dictionaryKey)
			try
				name = cellfun(@(n)n.(dictionaryKey), evalue, UniformOutput=false);
				assert(all(cellfun(@isstring, name)));
			catch
				error('io:serialize:dict', "Failed to create dictionary with key '%s' from object(s) of class '%s'.", dictionaryKey, this.classInfo{end}(end));
			end

			evalue = [name; cellfun(@(n)rmfield(n, dictionaryKey), evalue, UniformOutput=false)];
			evalue = struct(evalue{:});
		end
	end
end
