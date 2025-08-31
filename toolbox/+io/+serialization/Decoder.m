classdef Decoder < io.serializer
	% API
	%
	% Class: beforeDecoding (decoder)
	% Class: this = afterDecoding (this, decoder)
	% Class constructor: this = construct (decoder)
	% io.serializable: this = decodeObject (this, decoder)
	% Property: value = decoder (value, options)

	properties (GetAccess = public, SetAccess = ?io.serializable, Transient)
		Properties(1,1)		struct
	end

	properties (Access = protected, Transient)
		node
	end

	properties (Access = private, Transient)
		classTree		io.serialization.Class
		property		io.serialization.Property
	end

	methods (Access = protected, Sealed)
		function target = decodeObjectArray (this, className)
			target = feval(className + ".empty");
			if isempty(this), return; end

			classInfo = getClass(this, className);
			this = beforeDecodingObjectArray(this, classInfo);
			if isempty(this), return; end

			[this.classTree] = deal(classInfo);
			for i=1:numel(this)
				target(i) = constructScalarObject(this(i));
				target(i) = decodeScalarObject(this(i), target(i));
			end
		end
	end

	methods (Access = private)
		function target = constructScalarObject (this)
			this.property = enabledProperties(this.classTree);
			this.Properties = struct;

			for i=1:length(this.classTree)
				if ~isempty(this.classTree(i).BeforeDecoding)
					this.classTree(i).BeforeDecoding(this);
				end
			end

			decodeProperties(this);
			if this.classTree(end).Serializable
				target = io.serializable.mainConstructingEntryPoint(this, this.classTree(end).Name);
			else
				target = callConstructor(this);
			end
			if ~strcmp(class(target), this.classTree(end).Name)
				this.classTree = getClass(this, class(target));
				decodeProperties(this);
			end
		end

		function decodeProperties (this)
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

	methods (Access = ?io.serializable, Sealed)
		function target = callConstructor (this)
			constructed = false;
			for i=length(this.classTree):-1:1
				if ~isempty(this.classTree(i).Constructor)
					target = feval(this.classTree(i).Constructor, this);
					constructed = true;
					break;
				end
			end
			if ~constructed
				target = feval(this.classTree(end).Name);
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

	methods (Access = ?io.serializable, Sealed)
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
		this = beforeDecodingObjectArray (this)
		[value, found] = decodeProperty(this, property)
	end
end