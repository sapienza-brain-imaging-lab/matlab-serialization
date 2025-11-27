classdef Decoder < io.serializer
	%DECODER Abstract base class for deserialization operations
	%   This abstract class provides the foundation for converting serialized
	%   data (JSON, XML) back into MATLAB objects. It handles the decoding
	%   process, property management, and object construction.
	%
	%   Key features:
	%   - Automatic type conversion
	%   - Support for custom object construction
	%   - Property validation and optional properties
	%   - Post-decoding hooks for custom processing
	%   - Support for object reloading
	%
	%   This class is extended by:
	%   - io.serialization.JsonDecoder
	%   - io.serialization.XmlDecoder
	%
	%   See also IO.SERIALIZATION.JSONDECODER, IO.SERIALIZATION.XMLDECODER

	properties (GetAccess = ?mixin.serializable, SetAccess = private, Transient)
		%CLASSNAME Name of the class being decoded
		ClassName(1,1)		string = missing
	end

	properties (GetAccess = ?mixin.serializable, SetAccess = ?mixin.serializable, Transient)
		%PROPERTIES Structure containing decoded property values
		%   Fields match the serialized names of properties
		Properties(1,1)		struct
	end

	properties (Access = private, Transient)
		%CLASSTREE Metadata for class hierarchy being decoded
		classTree		io.serialization.Class
		%PROPERTY Metadata for properties being decoded
		property		io.serialization.Property
	end

	methods (Access = protected, Static)
		function [options, text] = setFileOptions (options, fileName, arg)
			%SETFILEOPTIONS Configure options for file-based decoding
			%   OPTIONS = SETFILEOPTIONS(OPTIONS, FILENAME) updates the
			%   decoding options with file-related settings
			%
			%   Input arguments:
			%   - OPTIONS: DecodingOptions object to update
			%   - FILENAME: Path to the file to decode
			%
			%   Output arguments:
			%   - OPTIONS: Updated options with file settings
			arguments
				options(1,1)	io.serialization.DecodingOptions
				fileName(1,1)	string
				arg.ReadAsText(1,1)	logical
			end

			text = fileName;
			fname = io.dirtags.apply(fileName);
			if isfile(fname)
				options.FileName = io.abspath(fileName);
				options.ReferenceFolder = fileparts(options.FileName);
				if arg.ReadAsText
					text = fileread(fname, Encoding=options.Encoding);
				end
			else
				options.FileName = string(missing);
			end
		end
	end

	methods (Access = public, Sealed)
		function value = getValue (this, dataType)
			%GETVALUE Get decoded value with optional type conversion
			%   VALUE = GETVALUE(OBJ) decodes the current node with automatic
			%   type inference
			%
			%   VALUE = GETVALUE(OBJ, DATATYPE) decodes the current node and
			%   converts it to the specified type
			%
			%   Input arguments:
			%   - DATATYPE: Optional target type (string or object template)
			%
			%   Output arguments:
			%   - VALUE: Decoded and converted value
			arguments
				this(1,:)		io.serialization.Decoder
				dataType		= string.empty
			end

			if ischar(dataType) || iscellstr(dataType) || isstring(dataType)
				dataType = string(dataType);
				mustBeScalarOrEmpty(dataType);
				if isempty(dataType)
					dataType = string(missing);
				end
				value = decodeValue(this, dataType);
			else
				assert(isobject(dataType), 'Invalid data type.');
				if isempty(dataType)
					value = decodeValue(this, string(class(dataType)));
				else
					value = reloadObjectArray(this, dataType);
				end
			end
		end
	end

	methods (Access = protected, Sealed)
		function target = decodeObjectArray (this, className)
			%DECODEOBJECTARRAY Decode an array of objects
			%   ARRAY = DECODEOBJECTARRAY(OBJ, CLASSNAME) decodes multiple
			%   objects into an array of the specified class
			%
			%   Input arguments:
			%   - CLASSNAME: Name of the target class
			%
			%   Output arguments:
			%   - ARRAY: Array of decoded objects
			%
			%   The method handles both serializable and non-serializable
			%   classes, constructing and populating each object correctly.
			[classInfo, props] = getClass(this, className);
			this = beforeDecodingObjectArray(this, classInfo);
			if isempty(this)
				if classInfo(end).Serializable
					target = mixin.serializable.mainEmptyEntryPoint(classInfo(end).Name);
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
				target = mixin.serializable.mainConstructingEntryPoint(this);
			else
				target = callConstructor(this);
			end
			if ~strcmp(class(target), this.ClassName)
				[this.classTree, this.property] = getClass(this, class(target));
				decodeProperties(this);
			end
		end

		function decodeProperties (this)
			this.ClassName = this.classTree(end).Name;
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
					error('io:decoder:noprop', "Property '%s' not found in object of class '%s'.", prop.SerializedName, this.ClassName);
				end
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
			this.ClassName = missing;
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

		function target = callConstructor (this, arg)
			arguments
				this(1,1)	io.serialization.Decoder
			end

			arguments (Repeating)
				arg
			end

			target = feval(this.ClassName, arg{:});
		end
	end

	methods (Access = protected, Abstract)
		%BEFOREDECODINGOBJECTARRAY Prepare for array decoding
		%   Must be implemented by concrete decoder classes to handle
		%   format-specific array preparation
		this = beforeDecodingObjectArray (this, classInfo)

		%DECODEPROPERTY Decode a single property
		%   Must be implemented by concrete decoder classes to extract
		%   property values from the serialized format
		[value, found] = decodeProperty(this, property)

		%DECODEVALUE Convert value to specified type
		%   Must be implemented by concrete decoder classes to handle
		%   format-specific type conversion
		value = decodeValue (this, dataType)
	end
end