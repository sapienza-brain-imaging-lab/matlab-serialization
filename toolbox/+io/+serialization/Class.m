classdef Class < handle
	%CLASS Class metadata manager for serialization
	%   This class analyzes and manages metadata for MATLAB classes that need
	%   to be serialized. It handles class hierarchy, property discovery,
	%   customization hooks, and serialization configuration.
	%
	%   Key features:
	%   - Class hierarchy analysis and tracking
	%   - Property discovery and configuration
	%   - Serialization hooks (before/after)
	%   - Custom property addition
	%   - Dictionary-based serialization
	%   - Root node naming for XML
	%
	%   The class supports several customization mechanisms through class constants:
	%   - serializableProperties: List of properties to serialize
	%   - serializeDependentProperties: Control dependent property serialization
	%   - optionalProperties: List of optional properties
	%   - customizeEncoding: Hook for custom serialization setup
	%
	%   Example:
	%      % Get metadata for a class
	%      meta = io.serialization.Class.find('mypackage.MyClass');
	%      % Add a custom property
	%      meta.addProperty('customProp', 'ClassName', 'double', ...
	%                      'Optional', true);
	%
	%   See also IO.SERIALIZATION.PROPERTY, MIXIN.SERIALIZABLE

	properties (GetAccess = public, SetAccess = immutable, Transient)
		%NAME Fully qualified name of the class
		Name(1,1)			string
	end

	properties (GetAccess = public, SetAccess = private, Transient)
		%PROPERTYLIST List of properties to be serialized
		%   Array of Property objects describing serializable properties
		PropertyList(:,1)	io.serialization.Property
	end

	properties (GetAccess = public, SetAccess = public, Transient)
		%BEFOREENCODING Function to call before encoding
		%   Optional function to preprocess object before serialization
		BeforeEncoding		{mustBeFunction} = []

		%AFTERDECODING Function to call after decoding
		%   Optional function to postprocess object after deserialization
		AfterDecoding		{mustBeFunction} = []

		%DICTIONARYKEY Key field for dictionary-style serialization
		%   When set, arrays are serialized as dictionaries with this field
		%   as the key
		DictionaryKey(1,1)	string = missing

		%ROOTNAME Name to use for root XML element
		%   Custom name for the root element when serializing to XML
		RootName(1,1)		string = missing

		CapitalizeXmlNodeNames(1,1)	logical = false
	end

	properties (GetAccess = public, SetAccess = immutable, Transient)
		%CLASSTREE Array of class names in inheritance hierarchy
		%   Ordered list of superclass names, excluding MATLAB built-ins
		ClassTree(:,1)		string

		%SERIALIZABLE Whether class inherits from mixin.serializable
		%   True if this class or any superclass inherits from the mixin
		Serializable(1,1)	logical = false
	end

	properties (GetAccess = private, SetAccess = immutable, Transient)
		metaClass			matlab.metadata.Class
	end

	methods (Static, Access = public)
		function reset
			%RESET Clear the class metadata cache
			%   RESET() clears all cached class metadata, forcing
			%   re-analysis of classes on next use. This can be useful
			%   when class definitions have changed.
			classDictionary();
		end
	end

	methods (Static, Access = {?io.serializer, ?io.serialization.Property})
		function classTree = find (className)
			%FIND Get or create class metadata
			%   META = FIND(CLASSNAME) returns metadata for the specified
			%   class. If the metadata doesn't exist in cache, it is
			%   created and cached for future use.
			%
			%   For class hierarchies, returns an array of Class objects,
			%   one for each class in the inheritance chain.
			%
			%   Input arguments:
			%   - CLASSNAME: Name of the class to analyze
			%
			%   Output arguments:
			%   - META: Array of Class objects for class hierarchy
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

		function prop = addProperty (this, propertyName, arg)
			%ADDPROPERTY Add a custom property for serialization
			%   ADDPROPERTY(OBJ, NAME, OPTIONS) adds a new property to be
			%   included in serialization, even if it's not a real property
			%   of the class.
			%
			%   This is useful for adding computed or virtual properties
			%   that should be included in the serialized output.
			%
			%   Input arguments:
			%   - NAME: Name for the new property
			%   - OPTIONS: Name-value pairs for property configuration:
			%     - ClassName: Data type of the property
			%     - Encoder: Function to generate property value
			%     - Decoder: Function to restore property value
			%     - SerializationMode: 'node', 'attribute', or 'text'
			%     - Optional: Whether property can be omitted
			%     - DefaultValue: Value when property is missing
			%     - SaveIfDefault: Whether to save default values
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
			%ENABLEDPROPERTIES Get list of enabled properties
			%   PROPS = ENABLEDPROPERTIES(OBJ) returns an array of Property
			%   objects for all enabled properties, resolving conflicts
			%   when multiple classes define properties with the same
			%   serialized name.
			%
			%   The method:
			%   1. Concatenates properties from all classes
			%   2. Removes disabled properties
			%   3. Resolves name conflicts (last definition wins)
			%
			%   Output arguments:
			%   - PROPS: Array of enabled Property objects
			properties = cat(1, this.PropertyList);
			properties(~[properties.Enabled]) = [];
			if isempty(properties), return; end

			[~,j] = unique([properties.SerializedName], 'stable', 'last');
			properties = properties(j);
		end

		function sortProperties (this, order)
			%SORTPROPERTIES Reorder properties for serialization
			%   SORTPROPERTIES(OBJ, ORDER) reorders the properties according
			%   to the specified order. The order can be specified as:
			%   - Array of indices
			%   - Array of property names (serialized names)
			%
			%   This affects the order in which properties appear in the
			%   serialized output.
			%
			%   Input arguments:
			%   - ORDER: Numeric indices or property names
			%
			%   Throws an error if the order specification is invalid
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
	%CLASSDICTIONARY Manage the class metadata cache
	%   The function maintains a persistent dictionary of class metadata
	%   to avoid reanalyzing classes repeatedly.
	%
	%   S = CLASSDICTIONARY() resets the cache and returns empty
	%   S = CLASSDICTIONARY(CLASSNAME) returns cached metadata for the
	%   specified class, creating it if necessary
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
	%LISTINSTANCEPROPS Get serializable instance properties
	%   PROPS = LISTINSTANCEPROPS(METACLASS) returns an array of
	%   property metadata for instance properties that can be serialized.
	%
	%   Properties are filtered to include only:
	%   - Non-constant properties
	%   - Non-transient properties
	%   - Properties with appropriate access levels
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
	%GETCLASSTREE Analyze class inheritance hierarchy
	%   [NAMES, SERIALIZABLE] = GETCLASSTREE(METACLASS) analyzes the
	%   inheritance hierarchy of a class.
	%
	%   The function:
	%   1. Follows all inheritance paths
	%   2. Creates a directed graph of the hierarchy
	%   3. Performs topological sort to get proper order
	%   4. Checks for mixin.serializable in hierarchy
	%
	%   Output arguments:
	%   - NAMES: Array of superclass names in proper order
	%   - SERIALIZABLE: True if class inherits from mixin.serializable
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
