classdef Encoder < io.serializer
	% API
	%
	% Class: serializableProperties, serializeDependentProperties, customizeEncoding
	% Class: this = beforeEncoding (this, encoder)
	% mixin.serializable: this = encodeObject (this, encoder)
	% Property: value = encoder (this, value, encoder)

	properties (GetAccess = private, Transient)
		classTree	io.serialization.Class
		property	io.serialization.Property
	end

	methods (Access = protected, Sealed)
		function child = encodeObjectArray(this, name, object)
			[classInfo, props] = getClass(this, class(object));
			for i=1:numel(object)
				child(i) = createObjectNode(this, name); %#ok<AGROW>
				child(i).classTree = classInfo; %#ok<AGROW>
				child(i).property = props; %#ok<AGROW>
				encodeScalarObject(child(i), object(i));
			end
			child = afterEncodingObjectArray(child, classInfo);
			if ~isempty(child)
				[child.classTree] = deal(io.serialization.Class.empty);
			end
		end

		function encodeScalarObject (this, object)
			if isempty(this.classTree)
				[this.classTree, this.property] = getClass(this, class(object));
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

			for i=1:length(this.property)
				prop = this.property(i);
				if ismissing(prop.PropertyName)
					value = [];
				else
					value = object.(prop.PropertyName);
				end
				if ~isempty(prop.Encoder)
					value = feval(prop.Encoder, object, value, this);
				end
				if ~prop.Optional ...
						|| prop.SaveIfDefault ...
						|| ~isequal(prop.DefaultValue, value)
					encodeObjectProperty(this, prop, value);
				end
			end
		end
	end

	methods (Access = protected, Abstract)
		child = createObjectNode(this, name)
		encodeObjectProperty(this, property, value)
		this = afterEncodingObjectArray(this, classInfo)
	end
end