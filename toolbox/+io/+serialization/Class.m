classdef Class < handle
	properties (GetAccess = public, SetAccess = immutable, Transient)
		Name(1,1)			string
	end

	properties (GetAccess = public, SetAccess = private, Transient)
		PropertyList(:,1)	io.serialization.Property
	end

	properties (GetAccess = public, SetAccess = public, Transient)
		Constructor			{mustBeFunction} = []
		BeforeEncoding		{mustBeFunction} = []
		AfterDecoding		{mustBeFunction} = []
		DictionaryKey(1,1)	string = missing
		RootName(1,1)		string = missing
	end

	properties (GetAccess = public, SetAccess = immutable, Transient)
		ClassTree(:,1)		string
		Serializable(1,1)	logical = false
	end

	properties (GetAccess = private, SetAccess = immutable, Transient)
		metaClass			matlab.metadata.Class
	end

	methods (Static, Access = public)
		function reset
			classDictionary();
		end
	end

	methods (Static, Access = {?io.serializer, ?io.serialization.Property})
		function classTree = find (className)
			arguments
				className(1,:)	string
			end

			classInfo = classDictionary(className);
			classTree = io.serialization.Class.empty;
			if ~isempty(classInfo)
				for i=1:length(classInfo.ClassTree)
					classTree(i) = classDictionary(classInfo.ClassTree(i));
				end
				classTree(end+1) = classInfo;
			end
		end
	end

	methods (Access = private)
		function this = Class (className)
			arguments
				className(1,1)	string
			end

			this.metaClass = matlab.metadata.Class.fromName(className);
			if isempty(this.metaClass)
				error('io:serialization:nosuchclass', 'Unknown class "%s".', className);
			end
			if this.metaClass.Enumeration
				this(:) = [];
				return;
			end
			this.Name = this.metaClass.Name;
			this.RootName = extract(this.Name, regexpPattern("[^.]+$"));

			[this.ClassTree, this.Serializable] = getClassTree(this.metaClass);
			cprops = listConstantProps(this.metaClass);
			listProperties(this, cprops);
			customization = getCustomization(cprops);
			if ~isempty(customization)
				customization(this);
			end
		end

		function listProperties (this, cprops)
			props = listInstanceProps(this.metaClass);
			if isempty(props)
				return;
			end

			enabled = getEnabledProperties(props, cprops);
			[defaultValue, hasDefaultValue] = getDefaultValues(props);
			optional = getOptionalProperties(props, cprops, hasDefaultValue);
			className = getPropertyClass(props);

			for i=1:length(props)
				this.PropertyList(i) = io.serialization.Property(...
					this, ...
					props(i).Name, ...
					ClassName=className(i), ...
					Enabled=enabled(i), ...
					Optional=optional(i));
				if hasDefaultValue(i)
					this.PropertyList(i).DefaultValue = defaultValue{i};
				end
			end
		end
	end

	methods (Access = public)
		function prop = Property (this, name)
			arguments
				this(1,:)	io.serialization.Class
				name(1,:)	string
			end

			stillMissing = true(size(name));
			found = false(size(name));
			prop = cell(size(name));
			for i=1:length(this)
				found(:) = false;
				[ex, idx] = ismember(name(stillMissing), string([this(i).PropertyList.PropertyName]));
				found(stillMissing) = ex;
				stillMissing(stillMissing) = ~ex;
				prop(found) = num2cell(this(i).PropertyList(idx(ex)));
				if ~any(stillMissing), break; end
			end
			if any(stillMissing)
				error('io:serialization:nosuchproperty', 'Property "%s" does not exist in class "%s".', name(find(stillMissing,1)), this.Name);
			end
			prop = [prop{:}];
		end

		function addProperty (this, propertyName, arg)
			arguments
				this(1,1)						io.serialization.Class
				propertyName(1,1)				string {mustBeValidVariableName}
				arg.ClassName(1,1)				string {mustBeNonzeroLengthText}
				arg.Encoder(1,1)				function_handle
				arg.Decoder(1,1)				function_handle
				arg.SerializationMode(1,1)		string {mustBeMember(arg.SerializationMode, ["node","attribute","text"])}
				arg.Optional(1,1)				logical
				arg.DefaultValue
				arg.SaveIfDefault(1,1)			logical
			end

			if any(string([this.PropertyList.PropertyName]) == propertyName)
				error('io:serialization:duplicateproperty', 'Class "%s" already defines property "%s".', this.Name, propertyName);
			end
			arg = namedargs2cell(arg);
			prop = io.serialization.Property(this, string(missing), 'SerializedName', propertyName, arg{:});
			this.PropertyList(end+1) = prop;
		end

		function properties = enabledProperties (this)
			properties = cat(1, this.PropertyList);
			properties(~[properties.Enabled]) = [];
			if isempty(properties), return; end

			[~,j] = unique([properties.SerializedName], 'stable', 'last');
			properties = properties(j);
		end

		function sortProperties (this, order)
			arguments
				this(1,1)	io.serialization.Class
				order(1,:)
			end

			if isnumeric(order)
				if ~isequal(sort(order), 1:length(this.PropertyList))
					error('io:serialization:sort', 'Invalid sorting value.')
				end
			elseif ischar(order) || iscellstr(order) || isstring(order)
				order = string(order);
				names = string([this.PropertyList.SerializedName]);
				if ~isequal(sort(order), sort(names))
					error('io:serialization:sort', 'Invalid sorting value.')
				end
				[~,order] = ismember(order, names);
			else
				error('io:serialization:sort', 'Invalid sorting value.')
			end
			this.PropertyList = this.PropertyList(order);
		end

		function name = rootNodeName (this)
			for i=numel(this):-1:1
				if strlength(this(i).RootName) > 0
					name = this(i).RootName;
					return;
				end
			end
			name = string(missing);
		end

		function name = getDictionaryKey (this)
			for i=numel(this):-1:1
				if strlength(this(i).DictionaryKey) > 0
					name = this(i).DictionaryKey;
					return;
				end
			end
			name = string(missing);
		end
	end

	methods (Access = ?io.serialization.Property)
		function rmProperty (this, prop)
			this.PropertyList(this.PropertyList == prop) = [];
		end
	end
end

function s = classDictionary (className)
	persistent dictionary
	if isempty(dictionary) || nargin == 0
		dictionary = configureDictionary("string", "cell");
		s = [];
	end
	if nargin
		if isKey(dictionary, className)
			s = dictionary{className};
		else
			s = io.serialization.Class(className);
			dictionary{className} = s;
		end
	end
end

function props = listInstanceProps (metaClass)
	props = metaClass.PropertyList;
	if ~isempty(props)
		props = props([props.DefiningClass] == metaClass & ~[props.Constant] & ~[props.Transient]);
	end
	encodable = checkAccess({props.GetAccess}, 'io.serializer');
	decodable = checkAccess({props.SetAccess}, 'io.serializer');
	props = props(encodable & decodable);
end

function flag = checkAccess (access, className)
	flag = false(size(access));
	hasAccessList = cellfun(@iscell, access);
	flag(~hasAccessList) = strcmp(access(~hasAccessList), 'public');
	flag(hasAccessList) = cellfun(@checkAccessList, access(hasAccessList));

	function flag = checkAccessList (access)
		access = cellfun(@(x)x.Name, access, 'UniformOutput', false);
		flag = any(strcmp(access, className));
	end
end

function props = listConstantProps (metaClass)
	props = metaClass.PropertyList;
	if ~isempty(props)
		props = props([props.DefiningClass] == metaClass & [props.Constant] == true);
	end
end

function enabled = getEnabledProperties (props, cprops)
	[serializableProps, found] = findConstantProperty(cprops, "serializableProperties");
	if found && (ischar(serializableProps) || iscellstr(serializableProps) || isstring(serializableProps))
		enabled = ismember({props.Name}, string(serializableProps));
	else
		[dependent, found] = findConstantProperty(cprops, "serializeDependentProperties");
		if found && islogical(dependent) && isscalar(dependent) && dependent == false
			enabled = ~[props.Dependent];
		else
			enabled = true(size(props));
		end
	end
end

function optional = getOptionalProperties (props, cprops, hasDefaultValue)
	[optional, found] = findConstantProperty(cprops, "optionalProperties");
	if found && (ischar(optional) || iscellstr(optional) || isstring(optional))
		optional = ismember({props.Name}, string(optional));
	else
		optional = hasDefaultValue;
	end
end

function [defaultValue, hasDefaultValue] = getDefaultValues (props)
	hasDefaultValue = false(size(props));
	defaultValue = cell(size(props));
	for i=1:length(props)
		try
			defaultValue{i} = props(i).DefaultValue;
			hasDefaultValue(i) = true;
		catch
		end
	end
end

function customization = getCustomization (cprops)
	[customization, found] = findConstantProperty(cprops, "customizeEncoding");
	if found && ~isa(customization, 'function_handle')
		customization = [];
	end
end

function [val, found] = findConstantProperty (props, name)
	props = props(strcmp({props.Name}, name));
	if isempty(props)
		found = false;
		val = [];
	else
		found = true;
		val = props.DefaultValue;
	end
end

function className = getPropertyClass (props)
	className = repmat(string(missing), size(props));
	for i=1:length(props)
		if ~isempty(props(i).Validation) && ~isempty(props(i).Validation.Class)
			className(i) = string(props(i).Validation.Class.Name);
		end
	end
end

function [classNames, serializable] = getClassTree (metaClass)
	[foundPaths, serializable] = followParents(metaClass, matlab.metadata.Class.empty, false);
	if isempty(foundPaths)
		classNames = {};
		return
	end
	G = buildGraph(foundPaths);
	order = toposort(G);
	classNames = G.Nodes.Name(order);
	classNames(end) = [];
end

function [foundPaths, serializable] = followParents (metaClass, parentPath, serializable)
	foundPaths = {};
	if metaClass.Name == "mixin.serializable" || metaClass.Name == "handle" || startsWith(metaClass.Name, "matlab.")
		if metaClass.Name == "mixin.serializable"
			serializable = true;
		end
		foundPaths = {parentPath};
		return;
	end
	parentPath(end+1) = metaClass;
	parents = metaClass.SuperclassList;
	if isempty(parents)
		return;
	end
	for i=1:length(parents)
		[subParentPath, ser] = followParents(parents(i), parentPath, serializable);
		serializable = serializable || ser;
		foundPaths = [foundPaths, subParentPath]; %#ok<AGROW>
	end
end

function G = buildGraph (foundPaths)
	G = digraph(false, string(foundPaths{1}(1).Name));
	for i=1:length(foundPaths)
		idx = findnode(G, string({foundPaths{i}.Name}));
		toBeAdded = idx == 0;
		if any(toBeAdded)
			n = G.numnodes;
			G = addnode(G, string({foundPaths{i}(toBeAdded).Name}));
			idx(toBeAdded) = (1:sum(toBeAdded)) + n;
		end
		G = addedge(G, idx(2:end), idx(1:end-1));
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
