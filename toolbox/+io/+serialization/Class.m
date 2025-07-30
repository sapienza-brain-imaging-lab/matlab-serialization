classdef Class < handle
	properties (GetAccess = public, SetAccess = immutable)
		Name(1,1)			string
	end

	properties (GetAccess = public, SetAccess = private)
		PropertyList(:,1)	io.serialization.Property
	end

	properties (GetAccess = public, SetAccess = ?io.serializable)
		Constructor			{mustBeFunction} = []
		BeforeEncoding		{mustBeFunction} = []
		AfterEncoding		{mustBeFunction} = []
		BeforeDecoding		{mustBeFunction} = []
		AfterDecoding		{mustBeFunction} = []
		DictionaryKey(1,1)	string = missing
		StructNodeName(1,1)	string = missing
	end

	properties (GetAccess = public, SetAccess = immutable)
		ClassTree(:,1)		string
		Serializable(1,1)	logical = false
		Customized(1,1)		logical = false
	end

	properties (GetAccess = private, SetAccess = immutable)
		metaClass			matlab.metadata.Class
	end

	methods (Access = ?io.serialization.Dictionary)
		function this = Class (className)
			arguments
				className(1,1)	string
			end

			this.metaClass = matlab.metadata.Class.fromName(className);
			this.Name = this.metaClass.Name;
			this.ClassTree = serializableClassTree(this.metaClass);
			if isempty(this.ClassTree)
				props = filterProperties(this, false, true);
				this.PropertyList = io.serialization.Property.standard(this, props);
			else
				this.ClassTree = this.ClassTree(2:end-1);
				this.Serializable = true;
				props = filterProperties(this, true, true);
				this.PropertyList = io.serialization.Property.standard(this, props);

				customizer = this.metaClass.MethodList(strcmp({this.metaClass.MethodList.Name}, 'customizeSerialization'));
				this.Customized = ~isempty(customizer) && customizer.DefiningClass.Name == className && checkAccess({customizer.Access});
			end
		end
	end

	methods
		function set.PropertyList (this, prop)
			if ~all([prop.DefiningClass] == this)
				error('You are trying to assign properties of another class.');
			end
			this.PropertyList = prop;
		end

		function prop = Property (this, name)
			arguments
				this(1,1)			io.serialization.Class
				name(1,:)			string
			end

			[ex,idx] = ismember(name, string([this.PropertyList.PropertyName]));
			if ~all(ex)
				error('Property "%s" does not exist in class "%s".', name(find(~ex,1)), this.Name);
			end
			prop = this.PropertyList(idx);
		end
	end

	methods (Access = ?io.serializable)
		function prop = addProperty (this, propertyName)
			arguments
				this(1,1)			io.serialization.Class
				propertyName(1,1)	string {mustBeValidVariableName}
			end

			if any(string([this.PropertyList.PropertyName]) == propertyName)
				return;
			end

			props = filterProperties(this, true, false);
			props = props(strcmp(propertyName, {props.Name}));
			if isempty(props)
				error('Class "%s" does not define property "%s", or it''s inaccessible to the serializer.', this.Name, propertyName);
			end
			prop = io.serialization.Property.standard(this, props);
			this.PropertyList(end+1) = prop;
		end

		function addCustomProperty (this, propertyName, arg)
			arguments
				this(1,1)						io.serialization.Class
				propertyName(1,1)				string {mustBeValidVariableName}
				arg.ClassName(1,1)				string {mustBeNonzeroLengthText}
				arg.Encoder(1,1)				function_handle
				arg.Decoder(1,1)				function_handle
				arg.XmlSerializationMode(1,1)	string {mustBeMember(arg.XmlSerializationMode, ["element","attribute","text"])}
				arg.Optional(1,1)				logical
			end

			arg = namedargs2cell(arg);
			prop = io.serialization.Property(this, string(missing), propertyName, arg{:});
			this.PropertyList(end+1) = prop;
		end
	end

	methods (Access = ?io.serialization.Property)
		function rmProperty (this, prop)
			this.PropertyList(this.PropertyList == prop) = [];
		end
	end

	methods (Access = private)
		function prop = filterProperties (this, filterOwn, filterTransient)
			prop = this.metaClass.PropertyList;
			if ~isempty(prop) && filterOwn
				prop = prop([prop.DefiningClass] == this.metaClass);
			end
			prop = prop(checkAccess({prop.GetAccess}) & checkAccess({prop.SetAccess}));
			if filterTransient
				prop([prop.Transient] | [prop.Dependent]) = [];
			end		
		end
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

function flag = checkAccess (access)
	flag = false(size(access));
	hasAccessList = cellfun(@iscell, access);
	flag(~hasAccessList) = strcmp(access(~hasAccessList), 'public');
	flag(hasAccessList) = cellfun(@checkAccessList, access(hasAccessList));
end

function flag = checkAccessList (access)
	access = cellfun(@(x)x.Name, access, 'UniformOutput', false);
	flag = any(strcmp(access, 'io.serializer'));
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

function classNames = serializableClassTree (metaClass)
	foundPaths = followParents(metaClass, matlab.metadata.Class.empty);
	if isempty(foundPaths)
		classNames = {};
		return
	end
	G = buildGraph(foundPaths);
	order = toposort(G);
	classNames = G.Nodes.Name(order);
end

function foundPaths = followParents (metaClass, parentPath)
	foundPaths = {};
	if metaClass.Name == "io.serializable"
		foundPaths = {parentPath};
		return;
	end
	parentPath(end+1) = metaClass;
	parents = metaClass.SuperclassList;
	if isempty(parents)
		return;
	end
	for i=1:length(parents)
		subParentPath = followParents(parents(i), parentPath);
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
