classdef Property < handle & io.serialization.ValueEncodingOptions
	properties (GetAccess = public, SetAccess = immutable)
		DefiningClass				io.serialization.Class
		PropertyName(1,1)			string
		SerializedClass(1,1)		string = string(missing)
	end

	properties (Access = public)
		Enabled(1,1)				logical = true
		SerializedName(1,1)			string {mustBeValidVariableName} = "prop"
		Numeric(1,1)				logical = false
		Encoder						{mustBeFunction} = []
		Decoder						{mustBeFunction} = []
	end

	methods (Access = ?io.serialization.Class)
		function this = Property (definingClass, propertyName, arg)
			arguments
				definingClass					io.serialization.Class
				propertyName(1,1)				string
				arg.ClassName(1,1)				string = string(missing)
				arg.Enabled(1,1)				logical = true
				arg.Optional(1,1)				logical = false
				arg.SerializedName(1,1)			string {mustBeValidVariableName} = propertyName
				arg.SerializationMode(1,1)		string {mustBeMember(arg.SerializationMode, ["node","attribute","text"])} = "node"
				arg.Encoder						{mustBeFunction} = []
				arg.Decoder						{mustBeFunction} = []
				arg.Array(1,1)					logical = false
				arg.ArrayItemName(1,1)			string {mustBeValidVariableName} = "Item"
			end

			this.DefiningClass = definingClass;
			this.PropertyName = propertyName;
			this.Enabled = arg.Enabled;
			this.Optional = arg.Optional;
			this.SerializedName = arg.SerializedName;
			this.SerializationMode = arg.SerializationMode;
			this.Encoder = arg.Encoder;
			this.Decoder = arg.Decoder;
			this.Array = arg.Array;
			this.ArrayItemName = arg.ArrayItemName;

			if ~ismissing(arg.ClassName)
				if any(arg.ClassName == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
					this.Numeric = true;
				elseif ~any(arg.ClassName == ["logical","char","string","cell","function_handle"])
					this.SerializedClass = arg.ClassName;
				end
			end
		end
	end

	methods
		function disp (this)
			if numel(this) < 2
				builtin('disp', this);
			else
				disp(table([this.PropertyName]', [this.SerializedName]', [this.SerializedClass]', {this.Encoder}', {this.Decoder}', [this.SerializationMode]', [this.Optional]', ...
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
	flag = any(strcmp({metaClass.Name}, 'io.serializable'));
	if ~flag
		parent = cat(1, metaClass.SuperclassList);
		if ~isempty(parent)
			flag = isSerializable(parent);
		end
	end
end