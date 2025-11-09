%PROPERTY Class for managing serializable property metadata
%   This class defines how individual properties of a MATLAB class should
%   be serialized and deserialized. It provides extensive customization
%   options for property handling during serialization.
%
%   Key features:
%   - Custom property names in serialized format
%   - Type conversion and validation
%   - Optional properties and default values
%   - Custom encoders and decoders
%   - Array serialization options
%   - Multiple serialization modes (node, attribute, text)
%
%   Example:
%      % Define a property with custom serialization
%      prop = Property(class, 'myProp', ...
%             'SerializedName', 'customName', ...
%             'Optional', true, ...
%             'DefaultValue', 0);
%
%   See also IO.SERIALIZATION.CLASS
classdef Property < handle
	properties (GetAccess = public, SetAccess = immutable)
		%DEFININGCLASS Reference to the class that defines this property
		DefiningClass				io.serialization.Class

		%PROPERTYNAME Name of the property in the MATLAB class
		PropertyName(1,1)			string

		%DATATYPE Expected data type of the property
		%   Can be a basic type ("number", "string") or a class name
		DataType(1,1)				string = string(missing)
	end

	properties (Access = public)
		%ENABLED Whether the property should be serialized
		Enabled(1,1)				logical = true

		%OPTIONAL Whether the property can be omitted during serialization
		Optional(1,1)				logical = false

		%SAVEIFDEFAULT Whether to serialize properties with default values
		SaveIfDefault(1,1)			logical = true
	end

	properties (Access = public, Dependent)
		%DEFAULTVALUE Default value for the property
		%   When set, automatically sets SaveIfDefault to false
		DefaultValue
	end

	properties (Access = public)
		%SERIALIZEDNAME Name to use in serialized format
		%   Must be a valid MATLAB variable name
		SerializedName(1,1)			string {mustBeValidVariableName} = "prop"

		%ENCODER Custom function for encoding the property
		%   Function handle or name of function to call for encoding
		Encoder						{mustBeFunction} = []

		%DECODER Custom function for decoding the property
		%   Function handle or name of function to call for decoding
		Decoder						{mustBeFunction} = []

		%ENCODEASARRAY Force encoding as array even for single values
		EncodeAsArray(1,1)			logical = false

		%ARRAYELEMENTNAME Name for individual array elements in XML
		ArrayElementName(1,1)		string = string(missing)

		%SERIALIZATIONMODE How to serialize the property in XML
		%   Supported modes:
		%   - "node": As XML element (default)
		%   - "attribute": As XML attribute
		%   - "text": As text content
		SerializationMode(1,1)		string {mustBeMember(SerializationMode, ["node","attribute","text"])} = "node"
	end

	properties (Access = private)
		defaultValue				= []
	end

	methods (Access = ?io.serialization.Class)
		function this = Property (definingClass, propertyName, arg)
			%PROPERTY Construct a new property metadata object
			%   PROP = PROPERTY(CLASS, NAME) creates property metadata for
			%   the property NAME in the specified class
			%
			%   PROP = PROPERTY(CLASS, NAME, OPTIONS) specifies additional
			%   options for property serialization
			%
			%   Options:
			%   - ClassName: Type name for validation
			%   - Enabled: Whether to include in serialization
			%   - Optional: Whether property can be omitted
			%   - DefaultValue: Value when property is missing
			%   - SaveIfDefault: Whether to save default values
			%   - SerializedName: Name in serialized format
			%   - SerializationMode: How to serialize (node/attribute/text)
			%   - Encoder: Custom encoding function
			%   - Decoder: Custom decoding function
			%   - EncodeAsArray: Force array encoding
			%   - ArrayElementName: Name for array elements in XML
			arguments
				definingClass					io.serialization.Class
				propertyName(1,1)				string
				arg.ClassName(1,1)				string = string(missing)
				arg.Enabled(1,1)				logical = true
				arg.Optional(1,1)				logical = false
				arg.DefaultValue
				arg.SaveIfDefault(1,1)			logical
				arg.SerializedName(1,1)			string {mustBeValidVariableName} = propertyName
				arg.SerializationMode(1,1)		string {mustBeMember(arg.SerializationMode, ["node","attribute","text"])} = "node"
				arg.Encoder						{mustBeFunction} = []
				arg.Decoder						{mustBeFunction} = []
				arg.EncodeAsArray(1,1)			logical = false
				arg.ArrayElementName(1,1)		string = string(missing)
			end

			this.DefiningClass = definingClass;
			this.PropertyName = propertyName;
			this.Enabled = arg.Enabled;
			this.Optional = arg.Optional;
			this.SerializedName = arg.SerializedName;
			this.SerializationMode = arg.SerializationMode;
			this.Encoder = arg.Encoder;
			this.Decoder = arg.Decoder;
			this.EncodeAsArray = arg.EncodeAsArray;
			this.ArrayElementName = arg.ArrayElementName;
			if isfield(arg, 'DefaultValue')
				this.DefaultValue = arg.DefaultValue;
			end
			if isfield(arg, 'SaveIfDefault')
				this.SaveIfDefault = arg.SaveIfDefault;
			end

			if ~ismissing(arg.ClassName)
				if any(arg.ClassName == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
					this.DataType = "number";
				elseif any(arg.ClassName == ["char","string","function_handle","datetime","duration"])
					this.DataType = "string";
				else
					classInfo = io.serialization.Class.find(arg.ClassName);
					if isempty(classInfo)	% isenumeration
						this.DataType = "string";
					else
						this.DataType = arg.ClassName;
					end
				end
			end
		end
	end

	methods
		function value = get.DefaultValue (this)
			value = this.defaultValue;
		end

		function set.DefaultValue (this, value)
			this.defaultValue = value;
			this.SaveIfDefault = false;
		end

		function disp (this)
			%DISP Display property metadata
			%   DISP(PROP) displays property information
			%   For arrays of properties, displays a summary table
			if numel(this) < 2
				builtin('disp', this);
			else
				disp(table([this.PropertyName]', [this.SerializedName]', [this.DataType]', {this.Encoder}', {this.Decoder}', [this.SerializationMode]', [this.Optional]', ...
					'VariableNames', {'PropertyName', 'SerializedName', 'DataType', 'Encoder', 'Decoder', 'SerializationMode', 'Optional'}))
			end

			function dt = getDataType (dt)
				if isempty(dt)
					dt = string(missing);
				else
					dt = dt.Name;
				end
			end
		end

		function delete (this)
			if isvalid(this.DefiningClass)
				rmProperty(this.DefiningClass, this);
			end
		end
	end
end

function val = mustBeFunction (val)
	%MUSTBEFUNCTION Validation function for function handles
	%   Accepts:
	%   - Empty value (converted to [])
	%   - Function handle
	%   - String that can be converted to function handle
	if isempty(val)
		val = [];
	elseif ~isa(val, 'function_handle')
		val = mustBeValidString(val);
		val = str2func(val);
	end
end

function val = mustBeValidString (val)
	%MUSTBEVALIDSTRING Validate string as MATLAB variable name
	%   Ensures the string can be used as a valid MATLAB identifier
	arguments
		val(1,1)	string {mustBeValidVariableName}
	end
end

function flag = isSerializable (metaClass)
	%ISSERIALIZABLE Check if class inherits from mixin.serializable
	%   FLAG = ISSERIALIZABLE(CLASS) returns true if the class or any
	%   of its superclasses inherits from mixin.serializable
	%   
	%   Recursively checks the inheritance hierarchy
	flag = any(strcmp({metaClass.Name}, 'mixin.serializable'));
	if ~flag
		parent = cat(1, metaClass.SuperclassList);
		if ~isempty(parent)
			flag = isSerializable(parent);
		end
	end
end