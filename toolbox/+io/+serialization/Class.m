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
		RootName(1,1)		string = missing
	end

	properties (GetAccess = public, SetAccess = immutable)
		ClassTree(:,1)		string
		Customized(1,1)		logical = false
	end

	properties (GetAccess = private, SetAccess = immutable)
		metaClass			matlab.metadata.Class
	end

	methods (Access = public) %?io.serialization.Dictionary)
		function this = Class (className)
			arguments
				className(1,1)	string
			end

			this.metaClass = matlab.metadata.Class.fromName(className);
			if isempty(this.metaClass)
				error('io:serialization:nosuchclass', 'Unknown class "%s".', className);
			end
			this.Name = this.metaClass.Name;
			this.ClassTree = getClassTree(this.metaClass);

			prop = listAccessibleProperties(this);
			className = getPropertyClass(this, prop);
			enabled = getEnabledProperties(this, prop);
			optional = getOptionalProperties(this, prop);
			for i=1:length(prop)
				this.PropertyList(i) = io.serialization.Property(this, ...
					prop(i).Name, ClassName=className(i), Enabled=enabled(i), Optional=optional(i));
			end

			this.Customized = any(strcmp(listAccessibleMethods(this, true), 'customizeSerialization'));
		end
	end

	methods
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
				prop(found) = num2cell(this(i).PropertyList(idx));
				if ~any(stillMissing), break; end
			end
			if any(stillMissing)
				error('io:serialization:nosuchproperty', 'Property "%s" does not exist in class "%s".', name(find(stillMissing,1)), this.Name);
			end
			prop = [prop{:}];
		end
	end

	methods (Access = ?io.serializable)
		function addProperty (this, propertyName, arg)
			arguments
				this(1,1)						io.serialization.Class
				propertyName(1,1)				string {mustBeValidVariableName}
				arg.ClassName(1,1)				string {mustBeNonzeroLengthText}
				arg.Encoder(1,1)				function_handle
				arg.Decoder(1,1)				function_handle
				arg.SerializationMode(1,1)		string {mustBeMember(arg.SerializationMode, ["node","attribute","text"])}
				arg.Optional(1,1)				logical
			end

			if any(string([this.PropertyList.PropertyName]) == propertyName)
				error('io:serialization:duplicateproperty', 'Class "%s" already defines property "%s".', this.Name, propertyName);
			end
			arg = namedargs2cell(arg);
			prop = io.serialization.Property(this, string(missing), 'SerializedName', propertyName, arg{:});
			this.PropertyList(end+1) = prop;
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
	end

	methods (Access = ?io.serialization.Property)
		function rmProperty (this, prop)
			this.PropertyList(this.PropertyList == prop) = [];
		end
	end

	methods (Access = public) %private)
		function prop = listAccessibleProperties (this)
			prop = this.metaClass.PropertyList;
			if ~isempty(prop)
				prop = prop([prop.DefiningClass] == this.metaClass & [prop.Constant] == false);
			end
			prop = prop(checkAccess({prop.GetAccess}) & checkAccess({prop.SetAccess}));
			prop([prop.Transient]) = [];
		end

		function meth = listAccessibleMethods (this, static)
			meth = this.metaClass.MethodList;
			if ~isempty(meth)
				meth = meth([meth.DefiningClass] == this.metaClass & [meth.Static] == static);
			end
			meth = meth(checkAccess({meth.Access}));
			meth = string({meth.Name});
		end

		function className = getPropertyClass (~, prop)
			className = repmat(string(missing), size(prop));
			for i=1:length(prop)
				if ~isempty(prop(i).Validation) && ~isempty(prop(i).Validation.Class)
					className(i) = string(prop(i).Validation.Class.Name);
				end
			end
		end

		function enabled = getEnabledProperties (this, prop)
			[serializableProps, found] = getConstantProperty(this, "serializableProperties");
			if found && (ischar(serializableProps) || iscellstr(serializableProps) || isstring(serializableProps))
				enabled = ismember({prop.Name}, string(serializableProps));
			else
				[dependent, found] = getConstantProperty(this, "serializeDependentProperties");
				if found && islogical(dependent) && isscalar(dependent) && dependent == true
					enabled = true(size(prop));
				else
					enabled = ~[prop.Dependent];
				end
			end
		end

		function optional = getOptionalProperties (this, prop)
			[optional, found] = getConstantProperty(this, "optionalProperties");
			if found && (ischar(optional) || iscellstr(optional) || isstring(optional))
				optional = ismember({prop.Name}, string(optional));
			else
				optional = false(size(prop));
			end
		end

		function [val, found] = getConstantProperty (this, name)
			arguments
				this(1,1)	io.serialization.Class
				name(1,1)	string
			end

			prop = this.metaClass.PropertyList;
			if ~isempty(prop)
				prop = prop([prop.DefiningClass] == this.metaClass & [prop.Constant] == true);
			end
			prop = prop(checkAccess({prop.GetAccess}));
			prop = prop(strcmp({prop.Name}, name));
			if isempty(prop)
				found = false;
				val = [];
			else
				found = true;
				val = prop.DefaultValue;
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

function classNames = getClassTree (metaClass)
	foundPaths = followParents(metaClass, matlab.metadata.Class.empty);
	if isempty(foundPaths)
		classNames = {};
		return
	end
	G = buildGraph(foundPaths);
	order = toposort(G);
	classNames = G.Nodes.Name(order);
	classNames(end) = [];
end

function foundPaths = followParents (metaClass, parentPath)
	foundPaths = {};
	if metaClass.Name == "io.serializable" || metaClass.Name == "handle" || startsWith(metaClass.Name, "matlab.")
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
