classdef Decoder < io.serializer
	% API
	%
	% Class: this = afterDecoding (this, decoder)
	% Class constructor: this = construct (decoder)
	% mixin.serializable: this = decodeObject (this, decoder)
	% Property: value = decoder (value, options)

	properties (Access = ?mixin.serializable, Transient)
		Properties(1,1)		struct
	end

	properties (Access = private, Transient)
		classTree		io.serialization.Class
		property		io.serialization.Property
	end

	methods (Access = public, Sealed)
		function value = getValue (this, dataType)
			arguments
				this(1,:)		io.serialization.Decoder
				dataType		= string.empty
			end

			if isstring(dataType)
				mustBeScalarOrEmpty(dataType);
				if isempty(dataType)
					dataType = string(missing);
				end
				value = decodeValue(this, dataType);
			else
				assert(isobject(dataType), 'Invalid data type.');
				value = reloadObjectArray(this, dataType);
			end
		end
	end

	methods (Access = protected, Sealed)
		function target = decodeObjectArray (this, className)
			[classInfo, props] = getClass(this, className);
			this = beforeDecodingObjectArray(this, classInfo);
			if isempty(this)
				if classInfo(end).Serializable
					target = mixin.serializable.mainConstructingEntryPoint(this, classInfo(end).Name);
				else
					target = feval(className + ".empty");
				end
				return;
			end

			[this.classTree] = deal(classInfo);
			[this.property] = deal(props);

			for i=1:numel(this)
				target(i) = constructScalarObject(this(i)); %#ok<AGROW>
				target(i) = decodeScalarObject(this(i), target(i)); %#ok<AGROW>
			end
		end

		function target = reloadObjectArray (this, target)
			[classInfo, props] = getClass(this, class(target));
			this = beforeDecodingObjectArray(this, classInfo);
			if numel(this) ~= numel(target)
				error('io:decode:wrongSize', 'Expected %d elements, found %d.', numel(target), numel(this));
			end

			[this.classTree] = deal(classInfo);
			[this.property] = deal(props);

			for i=1:numel(this)
				this(i).Options.Reloading = true;
				target(i) = decodeScalarObject(this(i), target(i));
			end
		end
	end

	methods (Access = private)
		function target = constructScalarObject (this)
			decodeProperties(this);
			if this.classTree(end).Serializable
				target = mixin.serializable.mainConstructingEntryPoint(this, this.classTree(end).Name);
			else
				target = callConstructor(this);
			end
			if ~strcmp(class(target), this.classTree(end).Name)
				[this.classTree, this.property] = getClass(this, class(target));
				decodeProperties(this);
			end
		end

		function decodeProperties (this)
			this.Properties = struct;
			for i=1:length(this.property)
				prop = this.property(i);
				[value, found] = decodeProperty(this, prop);
				if found
					if ~isempty(prop.Decoder)
						value = feval(prop.Decoder, value, this.Options);
					end
					this.Properties.(prop.SerializedName) = value;
				elseif ~prop.Optional
					error('io:decoder:noprop', "Property '%s' not found in object of class '%s'.", prop.SerializedName, this.classTree(end).Name);
				end
			end
		end
	end

	methods (Access = ?mixin.serializable, Sealed)
		function target = callConstructor (this, varargin)
			constructed = false;
			for i=length(this.classTree):-1:1
				if ~isempty(this.classTree(i).Constructor)
					target = feval(this.classTree(i).Constructor, this);
					constructed = true;
					break;
				end
			end
			if ~constructed
				target = feval(this.classTree(end).Name, varargin{:});
			end
		end
	end

	methods (Access = private)
		function target = decodeScalarObject (this, target)
			if this.classTree(end).Serializable
				target = mainDecodingEntryPoint(target, this);
			else
				target = decodeObject(this, target);
			end
			this.classTree(:) = [];
			this.property(:) = [];
			this.Properties = struct;
		end
	end

	methods (Access = ?mixin.serializable, Sealed)
		function target = decodeObject (this, target)
			for i=1:length(this.property)
				prop = this.property(i);
				if ~ismissing(prop.PropertyName) && isfield(this.Properties, prop.SerializedName)
					target.(prop.PropertyName) = this.Properties.(prop.SerializedName);
				end
			end
			for i=1:length(this.classTree)
				if ~isempty(this.classTree(i).AfterDecoding)
					target = this.classTree(i).AfterDecoding(target, this);
				end
			end
		end
	end

	methods (Access = protected, Abstract)
		this = beforeDecodingObjectArray (this, classInfo)
		[value, found] = decodeProperty(this, property)
		value = decodeValue (this, dataType)
	end
end