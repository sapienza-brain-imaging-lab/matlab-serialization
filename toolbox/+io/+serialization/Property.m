classdef Property < handle
	properties (GetAccess = public, SetAccess = immutable)
		DefiningClass				io.serialization.Class
		PropertyName(1,1)			string
		SerializedClass(1,1)		string = string(missing)
	end

	properties (GetAccess = public, SetAccess = ?io.serializable)
		Enabled(1,1)				logical = true
		SerializedName(1,1)			string {mustBeValidVariableName} = "prop"
		ArrayItemName(1,1)			string {mustBeValidVariableName} = "Item"
		SerializationMode(1,1)		string {mustBeMember(SerializationMode, ["node","attribute","value"])} = "node"
		Numeric(1,1)				logical = false
		Optional(1,1)				logical = false
		Array(1,1)					logical = false
		Encoder						{mustBeFunction} = []
		Decoder						{mustBeFunction} = []
	end

	methods (Static, Access = ?io.serialization.Class)
		function this = standard (serClass, prop)
			if isempty(prop)
				this = io.serialization.Property.empty;
			else
				for i=1:length(prop)
					if isempty(prop(i).Validation) || isempty(prop(i).Validation.Class)
						className = string(missing);
					else
						className = prop(i).Validation.Class.Name;
					end
					this(i) = io.serialization.Property(serClass, ...
						prop(i).Name, ClassName=className, Enabled=~prop(i).Dependent); %#ok<AGROW>
				end
			end
		end
	end

	methods (Access = ?io.serialization.Class)
		function this = Property (DefiningClass, PropertyName, arg)
			arguments
				DefiningClass					io.serialization.Class
				PropertyName(1,1)				string
				arg.Enabled(1,1)				logical = true
				arg.SerializedName(1,1)			string {mustBeValidVariableName} = PropertyName
				arg.SerializationMode(1,1)		string {mustBeMember(arg.SerializationMode, ["node","attribute","text"])} = "node"
				arg.Optional(1,1)				logical = false
				arg.ClassName(1,1)				string = string(missing)
				arg.Encoder						{mustBeFunction} = []
				arg.Decoder						{mustBeFunction} = []
			end

			this.DefiningClass = DefiningClass;
			this.PropertyName = PropertyName;
			this.Enabled = arg.Enabled;
			this.SerializedName = arg.SerializedName;
			this.SerializationMode = arg.SerializationMode;
			this.Optional = arg.Optional;
			this.Encoder = arg.Encoder;
			this.Decoder = arg.Decoder;

			if ~ismissing(arg.ClassName)
				if any(arg.ClassName == ["int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])
					this.Numeric = true;
				else
					metaClass = matlab.metadata.Class.fromName(arg.ClassName);
					if isSerializable(metaClass)
						this.SerializedClass = arg.ClassName;
					end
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

		function remove (this)
			for i=1:numel(this)
				rmProperty(this(i).DefiningClass, this(i));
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