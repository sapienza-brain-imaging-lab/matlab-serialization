classdef Encoder < io.serializer
	% API
	%
	% Class: serializableProperties, serializeDependentProperties, customizeEncoding
	% Class: this = beforeEncoding (this, encoder)
	% mixin.serializable: this = encodeObject (this, encoder)
	% Property: value = encoder (this, value, encoder)

	properties (GetAccess = private, Transient)
		classTree	io.serialization.Class
	end

	methods (Access = protected, Sealed)
		function child = encodeObjectArray(this, name, object)
			classInfo = getClass(this, class(object));
			for i=1:numel(object)
				child(i) = createObjectNode(this, name); %#ok<AGROW>
				child(i).classTree = classInfo; %#ok<AGROW>
				encodeScalarObject(child(i), object(i));
			end
			child = afterEncodingObjectArray(child, classInfo);
			if ~isempty(child)
				[child.classTree] = deal(io.serialization.Class.empty);
			end
		end

		function encodeScalarObject (this, object)
			if isempty(this.classTree)
				this.classTree = getClass(this, class(object));
			end
			if this.classTree(end).Serializable
				mainEncodingEntryPoint(object, this);
			else
				encodeObject(this, object);
			end
		end
	end

	methods (Access = ?mixin.serializable, Sealed)
		function encodeObject (this, object)
			for i=1:length(this.classTree)
				if ~isempty(this.classTree(i).BeforeEncoding)
					object = this.classTree(i).BeforeEncoding(object, this);
				end
			end

			properties = listProperties(this, this.classTree);
			if isempty(properties), return; end
			for i=1:length(properties)
				property = properties(i);
				if ismissing(property.PropertyName)
					value = [];
				else
					value = object.(property.PropertyName);
				end
				if ~isempty(property.Encoder)
					value = feval(property.Encoder, object, value, this);
				end
				encodeObjectProperty(this, property, value);
			end
		end
	end

	methods (Access = protected, Abstract)
		child = createObjectNode(this, name)
		encodeObjectProperty(this, property, value)
		this = afterEncodingObjectArray(this, classInfo)
	end
end