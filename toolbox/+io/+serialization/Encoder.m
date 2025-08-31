classdef Encoder < io.serializer
	% API
	%
	% Class: serializableProperties, serializeDependentProperties, customizeEncoding
	% Class: object = beforeEncoding (object, encodingOptions)
	% io.serializable: object = toJson (object, encoder)
	% io.serializable: toXml (object, encoder)
	% Property: value = encoder (object, value, encoder)

	methods (Access = protected, Sealed)
		function object = beforeEncoding (this, object, classInfo)
			for i=1:length(classInfo)
				if ~isempty(classInfo(i).BeforeEncoding)
					object = classInfo(i).BeforeEncoding(object, this.Options);
				end
			end
		end

		function value = getObjectPropertyValue (this, object, property)
			if ismissing(property.PropertyName)
				value = [];
			else
				value = object.(property.PropertyName);
			end
			if ~isempty(property.Encoder)
				value = feval(property.Encoder, object, value, this);
			end
		end
	end
end