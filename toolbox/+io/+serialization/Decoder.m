classdef Decoder < io.serializer
	% API
	%
	% Class: object = afterDecoding (object, decodingOptions)
	% Class constructor: this = construct (decoder)
	% io.serializable: object = fromJson (object, decoder)
	% io.serializable: object = fromXml (object, decoder)
	% Property: [object, value] = decoder (object, value, decoder)

	properties (Access = protected, Transient)
		node
		classInfo		io.serialization.Class
	end

	methods (Access = ?io.serializable, Sealed)
		function obj = constructScalarSerializableObject (this)
			arguments
				this(1,1)	io.serialization.Decoder
			end

			[obj, this.classInfo] = constructObject(this, this.classInfo);
		end

		function obj = decodeScalarSerializableObject (this, obj)
			arguments
				this(1,1)	io.serialization.Decoder
				obj(1,1)
			end

			assert(strcmp(class(obj), this.classInfo(end).Name));
			obj = decodeScalarObject(this, obj);
		end
	end

	methods (Access = protected, Sealed)
		function obj = decodeObjectArray (this, className)
			objClassInfo = getClass(this, className);
			obj = feval(objClassInfo(end).Name + ".empty");
			if isempty(this), return; end
			[this.classInfo] = deal(objClassInfo);
			this = beforeDecodingObjectArray(this);
			for i=1:numel(this)
				if objClassInfo(end).Serializable
					obj(i) = io.serializable.mainDecodingEntryPoint(this(i), this(i).classInfo(end).Name);
				else
					[obj(i), this(i).classInfo] = constructObject(this(i), this(i).classInfo);
					obj(i) = decodeScalarObject(this(i), obj(i));
				end
			end
		end

		function [obj, classInfo] = constructObject (this, classInfo)
			constructed = false;
			for i=length(classInfo):-1:1
				if ~isempty(classInfo(i).Constructor)
					obj = feval(classInfo(i).Constructor, this);
					constructed = true;
					break;
				end
			end
			if constructed
				if ~strcmp(class(obj), classInfo(end).Name)
					classInfo = io.serialization.Class.find(class(obj));
				end
			else
				obj = feval(classInfo(end).Name);
			end
		end

		function object = decodeScalarObject (this, object)
			properties = listProperties(this, this.classInfo);
			for i=1:length(properties)
				[value, found] = decodeProperty(this, properties(i));
				if found
					if ~isempty(properties(i).Decoder)
						[object, value] = feval(properties(i).Decoder, object, value, this);
					end
					if ~ismissing(properties(i).PropertyName)
						object.(properties(i).PropertyName) = value;
					end
				end
			end
			for i=1:length(this.classInfo)
				if ~isempty(this.classInfo(i).AfterDecoding)
					object = this.classInfo(i).AfterDecoding(object, this.Options);
				end
			end
		end
	end

	methods (Access = protected, Abstract)
		this = beforeDecodingObjectArray (this)
		[value, found] = decodeProperty(this, property)
	end
end