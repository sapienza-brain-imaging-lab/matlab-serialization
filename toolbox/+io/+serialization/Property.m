classdef Property < handle
	properties (GetAccess = public, SetAccess = immutable)
		DefiningClass				io.serialization.Class
		PropertyName(1,1)			string
		DataType(1,1)				string = string(missing)
	end

	properties (Access = public)
		Enabled(1,1)				logical = true
		Optional(1,1)				logical = false
		SaveIfDefault(1,1)			logical = true
	end

	properties (Access = public, Dependent)
		DefaultValue
	end

	properties (Access = public)
		SerializedName(1,1)			string {mustBeValidVariableName} = "prop"
		Encoder						{mustBeFunction} = []
		Decoder						{mustBeFunction} = []
		EncodeAsArray(1,1)			logical = false
		ArrayElementName(1,1)		string = string(missing)
		SerializationMode(1,1)		string {mustBeMember(SerializationMode, ["node","attribute","text"])} = "node"
	end

	properties (Access = private)
		defaultValue				= []
	end

	methods (Access = ?io.serialization.Class)
		function this = Property (definingClass, propertyName, arg)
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
	if isempty(val)
		val = [];
	elseif ~isa(val, 'function_handle')
		val = mustBeValidString(val);
		val = str2func(val);
	end
end

function val = mustBeValidString (val)
	arguments
		val(1,1)	string {mustBeValidVariableName}
	end
end

function flag = isSerializable (metaClass)
	flag = any(strcmp({metaClass.Name}, 'mixin.serializable'));
	if ~flag
		parent = cat(1, metaClass.SuperclassList);
		if ~isempty(parent)
			flag = isSerializable(parent);
		end
	end
end