classdef treenode < handle & mixin.comparable
	properties (Access = public)
		name(1,1)		string
	end

	properties (Access = public, Dependent, AbortSet)
		parent			treenode {mustBeScalarOrEmpty}
	end

	properties (GetAccess = public, SetAccess = private)
		children(:,1)	treenode
	end

	properties (Access = public, Dependent)
		type(1,1)		string {mustBeMember(type, ["numeric","logical","string"])}
	end

	properties (Access = public)
		mode(1,1)		string {mustBeMember(mode, ["manual","auto"])} = "auto"
	end

	properties (Access = public, Dependent)
		role(1,1)		string {mustBeMember(role, ["node","attribute","value"])}
	end

	properties (Access = public, Dependent)
		value
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		valid(1,1)		logical
		text(1,1)		string
	end

	properties (Access = private)
		prType			= "numeric"
		prRole			= "attribute"
		prValue			= []
		prValid			= false
		prParent		= treenode.empty
	end

	methods (Static)
		function this = create (siz)
			arguments (Repeating)
				siz(1,:)	double {mustBeInteger, mustBeNonnegative}
			end

			siz = [siz{:}];
			this = treenode.empty;
			n = prod(siz);
			for i=1:n
				this(i) = treenode;
			end
			this = reshape(this, siz);
		end
	end

	methods
		function this = treenode (name, value)
			arguments
				name(1,1)	string {mustBeNonzeroLengthText} = "node"
				value		= []
			end

			this.name = name;
			if nargin > 1
				this.value = value;
			end
		end

		function parent = get.parent (this)
			parent = this.prParent;
		end

		function set.parent (this, parent)
			if ~isempty(this.prParent) && isvalid(this.prParent)
				this.prParent.children(this.prParent.children == this) = [];
			end
			if ~isempty(parent) && ~isvalid(parent)
				parent(:) = [];
			end
			this.prParent = parent;
			if ~isempty(parent)
				parent.children(end+1) = this;
			end
		end

		function that = copy (this, parent)
			arguments
				this(1,:)		treenode
				parent			treenode {mustBeScalarOrEmpty} = treenode.empty
			end

			that = treenode.empty;
			for i=1:length(this)
				if isempty(parent)
					that(i) = treenode(this(i).name);
				else
					that(i) = addChild(parent, this(i).name);
					that(i).mode = this(i).mode;
					that(i).prType = this(i).prType;
					that(i).prRole = this(i).prRole;
					that(i).prValue = this(i).prValue;
					that(i).prValid = this(i).prValid;
					copy(this(i).children, that(i));
				end
			end
		end

		function value = get.value (this)
			if isempty(this.children)
				value = this.prValue;
			else
				value = getStructValue(this);
			end
		end

		function text = get.text (this)
			if isempty(this.children) && this.prValid
				if islogical(this.prValue)
					text = string(this.prValue);
				elseif isnumeric(this.prValue)
					text = string(this.prValue);
					text(ismissing(text)) = "NaN";
				else
					text = this.prValue(:);
				end
				text = join(text);
			else
				text = "";
			end
		end

		function set.value (this, value)
			arguments
				this(1,1)		treenode
				value
			end

			if this.mode == "auto"
				if islogical(value)
					this.prValue	= value;
					this.prType		= "logical";
					this.prValid		= true;
				elseif isnumerish(value)
					this.prValue	= double(value);
					this.prType		= "numeric";
					this.prValid		= true;
				elseif isstringish(value)
					this.prValue	= string(value);
					this.prValue(ismissing(this.prValue)) = "";
					[tmpValue, tmpValid] = string2logical(this.prValue);
					if tmpValid
						this.prValue	= tmpValue;
						this.prType		= "logical";
					else
						[tmpValue, tmpValid] = string2numeric(this.prValue);
						if tmpValid
							this.prValue	= tmpValue;
							this.prType		= "numeric";
						else
							this.prType		= "string";
						end
					end
					this.prValid		= true;
				elseif isa(value, 'function_handle')
					this.prValue = func2str(value);
					this.type = "string";
					this.valid = true;
				elseif any(ismissing(value))
					this.prValue		= missing;
					this.prValid		= false;
				else
					[val, this.prValid] = any2string(value);
					if this.prValid
						this.prValue = val;
						this.prType	= "string";
					end
				end
			else
				switch this.prType
					case "numeric"
						if islogical(value) || isnumerish(value)
							this.prValue	= double(value);
							this.prValid		= true;
						elseif isstringish(value)
							[this.prValue, this.prValid] = string2numeric(string(value));
						else
							this.prValid = false;
						end
					case "logical"
						if islogical(value)
							this.prValue	= value;
							this.prValid		= true;
						elseif isnumerish(value)
							[this.prValue, this.prValid] = numeric2logical(value);
						elseif isstringish(value)
							[this.prValue, this.prValid] = string2logical(value);
						else
							this.prValid = false;
						end
					case "string"
						[val, this.prValid] = any2string(value);
						if this.prValid
							this.prValue = val;
						end
				end
			end
		end

		function type = get.type (this)
			if isempty(this.children)
				type = this.prType;
			else
				type = "struct";
			end
		end

		function set.type (this, type)
			this.mode = "manual";
			if type ~= this.prType
				switch type
					case "numeric"
						if this.prType == "string"
							[this.prValue, this.prValid] = string2numeric(this.prValue);
						else
							this.prValue = double(this.prValue);
						end
					case "logical"
						if this.prType == "string"
							[this.prValue, this.prValid] = string2logical(this.prValue);
						else
							[this.prValue, this.prValid] = numeric2logical(this.prValue);
						end
					case "string"
						this.prValue = string(this.prValue);
				end
				this.prType = type;
			end
		end

		function valid = get.valid (this)
			if isempty(this.children)
				valid = this.prValid;
			else
				valid = true;
			end
		end

		function role = get.role (this)
			if isempty(this.children)
				role = this.prRole;
			else
				role = "node";
			end
		end

		function set.role (this, role)
			this.prRole = role;
		end

		function delete (this)
			for i=1:length(this.children)
				if isvalid(this.children(i))
					this.children(i).prParent = treenode.empty;
				end
			end
			if ~isempty(this.prParent) && isvalid(this.prParent)
				this.prParent.children(this.prParent.children == this) = [];
			end
		end

		function flag = isRoot (this)
			flag = arrayfun(@(x)isempty(x.parent), this);
		end

		function flag = isLeaf (this)
			flag = arrayfun(@(x)isempty(x.children), this);
		end

		function child = addChild (this, name, value)
			arguments
				this(1,1)	treenode
				name(1,1)	string {mustBeNonzeroLengthText}
				value		= []
			end

			child = treenode(name);
			if nargin > 2
				child.value = value;
			end
			child.parent = this;
		end

		function removeChild (this, child)
			arguments
				this(1,1)	treenode
				child(:,1)	treenode
			end

			child = child(cellfun(@(x)isequal(x,this), {child.parent}));
			for i=1:length(child)
				child(i).parent = treenode.empty;
			end
		end

		function val = childText (this, varargin)
			node = findChildren(this, varargin{:});
			if isempty(node)
				val = string.empty;
			else
				val = [node.text];
			end
		end

		function val = childValue (this, varargin)
			node = findChildren(this, varargin{:});
			if isempty(node)
				val = [];
			else
				val = [node.value];
			end
		end

		function val = childValues (this, varargin)
			node = findChildren(this, varargin{:});
			if isempty(node)
				val = {};
			else
				val = {node.value};
			end
		end

		function node = findChildren (this, name)
			% findChildren     Find children deep into a node
			%
			%    value = findChildren(NODE, NAME1, NAME2, ...) recurses
			%    into children of NODE to find sub-nodes matching names
			%    NAME1, NAME2, etc.
			%
			%    Each parameter must be a text scalar specifying the name
			%    of a child node. You can append the metacharacters
			%    '?', '*', or '+' at the end of the name, which have the
			%    same meaning as in regular expressions:
			%        nodeName		exactly one matching node expected
			%        nodeName?      zero or one matching nodes expected
			%        nodeName*      zero, one, or multiple matching nodes
			%        nodeName+      one or multiple matching nodes
			%    The function will throw an error if the rules specified by
			%    the metacharacters do not hold.
			%
			%    The function returns the found child nodes, if any, as an
			%    array of node objects.

			arguments
				this(1,:)		treenode
			end

			arguments (Repeating)
				name(1,1)		string {mustBeNonzeroLengthText}
			end

			if isempty(name)
				node = treenode.empty;
				return;
			end

			name = [name{:}];
			len = strlength(name);
			[ex, meta] = ismember(extract(name, len), ["?","*","+"]);
			if any(ex)
				name(ex) = extractBefore(name(ex), len(ex));
			end

			node = this;
			for i=1:length(name)
				child = cell(size(node));
				for j=1:length(node)
					child{j} = node(j).children(string([node(j).children.name]) == name(i));
					switch meta(i)
						case 0		% none => exactly one matching node
							if ~isscalar(child{j})
								error('treenode:childnotfound', 'Expected exactly one "%s" node within "%s", but found %d.', ...
									name(i), node(j).name, length(child{j}));
							end
						case 1		% ? => zero or one matching nodes
							if length(child{j}) > 1
								error('treenode:childnotfound', 'Expected zero or one "%s" node within "%s", but found %d.', ...
									name(i), node(j).name, length(child{j}));
							end
						case 2		% * => zero, one, or multiple matching nodes
							% Nothing to check
						case 3		% + => one or multiple matching nodes
							if isempty(child{j})
								error('treenode:childnotfound', 'Expected at least one "%s" node within "%s", but found none.', ...
									name(i), node(j).name);
							end
					end
				end
				node = [child{:}];
				if isempty(node)
					return;
				end
			end
		end

		function [varargout] = tree (this, options)
			arguments
				this(1,1)	treenode
				options.FromRoot(1,1)	logical = false
			end

			if options.FromRoot
				while ~isempty(this.parent)
					this = this.parent;
				end
			end
			[node, id] = recursiveTree(this.children);
			node = [this; node];
			id = ["Root"; id];

			if nargout
				varargout = {node};
			else
				T = table(node);
				T.Properties.RowNames = id;
				disp(T);
			end
		end

		function T = table (this)
			T = table([this.name]', categorical([this.type])', categorical([this.mode])', categorical([this.role])', [this.prValid]', {this.value}', ...
				VariableNames = ["Name","type","Mode","Role","valid","value"]);
		end

		function disp (this)
			if isempty(this)
				builtin('disp', this);
			else
				disp(table(this));
			end
		end
	end

	methods (Access = private)
		function val = getStructValue (this)
			val = struct;
			[propname, ~, idx] = unique(string([this.children.name]), "stable");
			for i=1:length(propname)
				j = idx == i;
				if sum(j) == 1
					propval = this.children(j).value;
				else
					propval = {this.children(j).value};
					if all(cellfun(@isscalar, propval))
						try %#ok<TRYNC>
							propval = cat(2, propval{:});
						end
					end
				end
				val.(propname(i)) = propval;
			end
		end

		function [obj, id] = recursiveTree (this, parentId)
			obj = this;
			id = string(1:length(this));
			if nargin > 1
				id = parentId + "." + id;
			end

			row = 1;
			while row <= length(obj)
				[child, childId] = recursiveTree(obj(row).children, id(row));
				obj = [obj(1:row); child; obj(row+1:end)];
				id = [id(1:row); childId; id(row+1:end)];
				row = row + length(child) + 1;
			end
		end
	end

	methods (Access = protected)
		function eq = compareObjects (this, that)
			eq = [this.name] == [that.name];
			eq2 = [this.mode] == [that.mode] ...
				& [this.prType] == [that.prType] ...
				& [this.prRole] == [that.prRole] ...
				& [this.prValid] == [that.prValid];
			for i=find(eq(:)')
				if isempty(this(i).children) && isempty(that(i).children)
					eq(i) = eq2(i) && isequal(this(i).prValue, that(i).prValue);
				elseif length(this(i).children) == length(that(i).children)
					eq(i) = all(this(i).children == that(i).children);
				end
			end
		end
	end
end

function [val, prValid] = string2numeric (str)
	val = double(str);
	prValid = ~any(isnan(val) & ~strcmpi(str, "nan"));
end

function [val, prValid] = string2logical (str)
	val = double(str);
	val(strcmpi(str, "true")) = 1;
	val(strcmpi(str, "false")) = 0;
	[val, prValid] = numeric2logical(val);
end

function [val, prValid] = numeric2logical (val)
	prValid = all(ismember(val, [0,1]));
	val = val == 1;
end

function [val, prValid] = any2string (val)
	try
		val = string(val);
		prValid = true;
	catch
		prValid = false;
	end
end

function flag = isnumerish (val)
	flag = isnumeric(val) && ~isenum(val);
end

function flag = isstringish (val)
	flag = isenum(val) || ischar(val) || iscellstr(val) || isstring(val);
end
