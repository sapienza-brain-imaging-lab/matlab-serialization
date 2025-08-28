classdef treenode < handle & mixin.comparable
	properties (Access = public)
		name(1,1)		string {mustBeNonzeroLengthText} = "node"
	end

	properties (Access = public, Dependent, AbortSet)
		parent			utils.treenode {mustBeScalarOrEmpty}
	end

	properties (GetAccess = public, SetAccess = private)
		children(:,1)	utils.treenode
	end

	properties (Access = private)
		prParent		= utils.treenode.empty
	end

	methods
		function this = treenode (name, parent, siz)
			arguments
				name(1,1)	string {mustBeNonzeroLengthText} = "node"
				parent		utils.treenode {mustBeScalarOrEmpty} = utils.treenode.empty
			end

			arguments (Repeating)
				siz(1,:)		double {mustBeInteger, mustBeNonnegative}
			end

			siz = [siz{:}];
			if isempty(siz)
				siz = [1, 1];
			elseif isscalar(siz)
				siz = [siz, 1];
			end
			n = prod(siz);
			if n == 0
				this(:) = [];
			else
				className = class(this);
				if n > 1
					this(n) = feval(className);
				end
				[this.name] = deal(name);
				[this.children] = deal(feval(className + ".empty"));
				if isempty(parent)
					[this.parent] = deal(feval(className + ".empty"));
				else
					assert(strcmp(class(parent), className), "Parent must be a scalar '%s' object.", className);
					[this.parent] = deal(parent);
				end
			end
			this = reshape(this, siz);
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

		function delete (this)
			for i=1:length(this.children)
				if isvalid(this.children(i))
					this.children(i).prParent = feval(class(this) + ".empty");
				end
			end
			if ~isempty(this.prParent) && isvalid(this.prParent)
				this.prParent.children(~isvalid(this.prParent.children)) = [];
			end
		end
	end

	methods (Access = public, Sealed)
		function that = copy (this, parent)
			arguments
				this(1,:)		utils.treenode
				parent			utils.treenode {mustBeScalarOrEmpty} = utils.treenode.empty
			end

			that = this;
			className = class(this);
			for i=1:numel(this)
				that(i) = feval(className, this(i).name, parent);
				that(i) = copyNode(this(i), that(i));
				copy(this(i).children, that(i));
			end
		end

		function flag = isRoot (this)
			flag = arrayfun(@(x)isempty(x.parent), this);
		end

		function flag = isLeaf (this)
			flag = arrayfun(@(x)isempty(x.children), this);
		end

		function child = addChild (this, name, arg)
			arguments
				this(1,1)	utils.treenode
				name(1,1)	string {mustBeNonzeroLengthText}
			end

			arguments (Repeating)
				arg
			end

			child = feval(class(this), name, this, arg{:});
		end

		function removeChild (this, child)
			arguments
				this(1,1)	utils.treenode
				child(:,1)	utils.treenode
			end

			child = child(cellfun(@(x)isequal(x,this), {child.parent}));
			emptyParent = feval(class(this) + ".empty");
			for i=1:length(child)
				child(i).parent = emptyParent;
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
				this(1,:)		utils.treenode
			end

			arguments (Repeating)
				name(1,1)		string {mustBeNonzeroLengthText}
			end

			if isempty(name)
				node = io.serialization.TreeNode.empty;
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
				this(1,1)				utils.treenode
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
			Name = [this.name]';
			T = node2table(this, table(Name));
		end

		function S = struct (this)
			S = struct('name', {this.name});
			S = node2struct(this, S);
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
		function [obj, id] = recursiveTree (this, parentId)
			obj = this;
			id = string(1:length(this))';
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
			for i=find(eq(:)')
				eq(i) = length(this(i).children) == length(that(i).children) ...
					&& all(this(i).children == that(i).children);
			end
		end

		function copyNode (~, ~)
		end

		function S = node2struct (~, S)
		end

		function T = node2table (~, T)
		end
	end
end
