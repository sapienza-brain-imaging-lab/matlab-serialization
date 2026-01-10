%ENCODER Abstract base class for serialization operations
%   This abstract class provides the foundation for converting MATLAB objects
%   into serialized formats (JSON, XML). It handles the encoding process,
%   property management, and serialization customization.
%
%   Key features:
%   - Property filtering and default value handling
%   - Pre-encoding hooks for custom processing
%   - Support for optional properties
%   - Custom property encoders
%   - Array serialization support
%
%   Extended by:
%   - io.serialization.JsonEncoder
%   - io.serialization.XmlEncoder
%
%   The encoding process can be customized through:
%   - serializableProperties: Define which properties to serialize
%   - serializeDependentProperties: Handle computed properties
%   - customizeEncoding: Modify the encoding process
%   - beforeEncoding: Pre-processing hook
%
%   See also IO.SERIALIZATION.JSONENCODER, IO.SERIALIZATION.XMLENCODER
classdef Encoder < io.serializer

	properties (GetAccess = private, Transient)
		%CLASSTREE Metadata for class hierarchy being encoded
		classTree	io.serialization.Class
		%PROPERTY Metadata for properties being encoded
		property	io.serialization.Property
	end

	methods (Access = protected, Static)
		function options = setFileOptions (options, fileName)
			%SETFILEOPTIONS Configure options for file-based encoding
			%   OPTIONS = SETFILEOPTIONS(OPTIONS, FILENAME) updates the
			%   encoding options with file-related settings
			%
			%   Input arguments:
			%   - OPTIONS: EncodingOptions object to update
			%   - FILENAME: Path where to save the encoded output
			%
			%   Output arguments:
			%   - OPTIONS: Updated options with file settings
			%
			%   Throws an error if the target folder doesn't exist
			arguments
				options(1,1)	io.serialization.EncodingOptions
				fileName(1,1)	string
			end

			if strlength(fileName) > 0
				[p,f,e] = fileparts(fileName);
				if strlength(p) == 0
					p = ".";
				end
				file = matlab.io.internal.filesystem.resolvePath(p);
				if file.Type == "Folder"
					options.ReferenceFolder = file.ResolvedPath;
					options.FileName = fullfile(options.ReferenceFolder, f + e);
				else
					error('Folder %s does not exist.', p);
				end
			else
				options.FileName = string(missing);
			end
		end
	end

	methods (Access = protected, Sealed)
		function child = encodeObjectArray(this, name, object)
			%ENCODEOBJECTARRAY Encode an array of objects
			%   NODES = ENCODEOBJECTARRAY(OBJ, NAME, ARRAY) creates encoder
			%   nodes for each element in the object array
			%
			%   Input arguments:
			%   - NAME: Name for the array nodes
			%   - ARRAY: Array of objects to encode
			%
			%   Output arguments:
			%   - NODES: Array of encoder nodes, one per object

			if isempty(object)
				child = [];
				return;
			end
			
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
						|| ~isequaln(prop.DefaultValue, value)
					encodeObjectProperty(this, prop, value);
				end
			end
		end
	end

	methods (Access = protected, Abstract)
		%CREATEOBJECTNODE Create a new node for object encoding
		%   Must be implemented by concrete encoder classes to create
		%   format-specific nodes for object serialization
		child = createObjectNode(this, name)

		%ENCODEOBJECTPROPERTY Encode a single property
		%   Must be implemented by concrete encoder classes to serialize
		%   individual property values in the specific format
		encodeObjectProperty(this, property, value)

		%AFTERENCODINGOBJARRAY Post-process encoded array
		%   Must be implemented by concrete encoder classes to perform
		%   any format-specific array post-processing
		this = afterEncodingObjectArray(this, classInfo)
	end
end