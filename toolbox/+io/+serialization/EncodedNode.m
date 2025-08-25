classdef EncodedNode < utils.treenode
	properties (Access = public, Dependent)
		type(1,1)		string {mustBeMember(type, ["numeric","logical","string"])}
	end

	properties (Access = public)
		mode(1,1)		string {mustBeMember(mode, ["manual","auto"])} = "auto"
	end

	properties (Access = public)
		serializationMode(1,1)		string {mustBeMember(serializationMode, ["node","attribute","value"])} = "node"
		arrayItemName(1,1)			string {mustBeValidVariableName} = "Item"
		array(1,1)					logical = false
	end

	properties (Access = public, Dependent)
		value
	end

	properties (GetAccess = public, SetAccess = private)
		valid(1,1)		logical		= false
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		text(1,1)		string
	end

	properties (Access = private)
		prType			= "numeric"
		prValue			= []
	end

	methods (Static)
		function this = create (siz)
			arguments (Repeating)
				siz(1,:)	double {mustBeInteger, mustBeNonnegative}
			end

			this = utils.treenode.create("io.serialization.EncodedNode", siz{:});
		end
	end

	methods
		function this = EncodedNode (name, parent, value)
			arguments
				name(1,1)	string {mustBeNonzeroLengthText} = "node"
				parent		io.serialization.EncodedNode {mustBeScalarOrEmpty} = io.serialization.EncodedNode.empty
				value		= []
			end

			this = this@utils.treenode(name, parent);
			if nargin > 2
				this.value = value;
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
			if isempty(this.children) && this.valid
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
			if this.mode == "auto"
				if islogical(value)
					this.prValue	= value;
					this.prType		= "logical";
					this.valid		= true;
				elseif isnumerish(value)
					this.prValue	= double(value);
					this.prType		= "numeric";
					this.valid		= true;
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
					this.valid		= true;
				elseif isa(value, 'function_handle')
					this.prValue = func2str(value);
					this.type = "string";
					this.valid = true;
				elseif any(ismissing(value))
					this.prValue		= missing;
					this.valid		= false;
				else
					[val, this.valid] = any2string(value);
					if this.valid
						this.prValue = val;
						this.prType	= "string";
					end
				end
			else
				switch this.prType
					case "numeric"
						if islogical(value) || isnumerish(value)
							this.prValue	= double(value);
							this.valid		= true;
						elseif isstringish(value)
							[this.prValue, this.valid] = string2numeric(string(value));
						else
							this.valid = false;
						end
					case "logical"
						if islogical(value)
							this.prValue	= value;
							this.valid		= true;
						elseif isnumerish(value)
							[this.prValue, this.valid] = numeric2logical(value);
						elseif isstringish(value)
							[this.prValue, this.valid] = string2logical(value);
						else
							this.valid = false;
						end
					case "string"
						[val, this.valid] = any2string(value);
						if this.valid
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
							[this.prValue, this.valid] = string2numeric(this.prValue);
						else
							this.prValue = double(this.prValue);
						end
					case "logical"
						if this.prType == "string"
							[this.prValue, this.valid] = string2logical(this.prValue);
						else
							[this.prValue, this.valid] = numeric2logical(this.prValue);
						end
					case "string"
						this.prValue = string(this.prValue);
				end
				this.prType = type;
			end
		end

		function valid = get.valid (this)
			if isempty(this.children)
				valid = this.valid;
			else
				valid = true;
			end
		end

		function serializationMode = get.serializationMode (this)
			if isempty(this.children)
				serializationMode = this.serializationMode;
			else
				serializationMode = "node";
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
	end

	methods (Access = protected)
		function eq = compareObjects (this, that)
			eq = [this.type] == [that.type] ...
				& [this.serializationMode] == [that.serializationMode] ...
				& [this.arrayItemName] == [that.arrayItemName] ...
				& [this.array] == [that.array] ...
				& [this.valid] == [that.valid];
			eq(eq) = compareObjects@utils.treenode(this(eq), that(eq));
			for i=find(eq(:)')
				if isempty(this(i).children) && isempty(that(i).children)
					eq(i) = eq(i) && isequal(this(i).prValue, that(i).prValue);
				end
			end
		end

		function copyNode (this, that)
			that.prType = this.prType;
			that.prValue = this.prValue;
			that.valid = this.valid;
			that.serializationMode = this.serializationMode;
			that.arrayItemName = this.arrayItemName;
			that.array = this.array;
		end

		function S = node2struct (this, S)
			[S.type] = this.type;
			[S.serializationMode] = this.serializationMode;
			[S.valid] = this.valid;
			[S.value] = this.value;
		end

		function T = node2table (this, T)
			T.Type = categorical([this.type])';
			T.SerializationMode = categorical([this.serializationMode])';
			T.Valid = [this.valid]';
			T.value = {this.value}';
		end
	end
end

function [val, valid] = string2numeric (str)
	val = double(str);
	valid = ~any(isnan(val) & ~strcmpi(str, "nan"));
end

function [val, valid] = string2logical (str)
	val = double(str);
	val(strcmpi(str, "true")) = 1;
	val(strcmpi(str, "false")) = 0;
	[val, valid] = numeric2logical(val);
end

function [val, valid] = numeric2logical (val)
	valid = all(ismember(val, [0,1]));
	val = val == 1;
end

function [val, valid] = any2string (val)
	if isa(val, 'function_handle')
		val = func2str(val);
		valid = true;
	else
		try
			val = string(val);
			valid = true;
		catch
			valid = false;
		end
	end
end

function flag = isnumerish (val)
	flag = isnumeric(val) && ~isenum(val);
end

function flag = isstringish (val)
	flag = isenum(val) || ischar(val) || iscellstr(val) || isstring(val);
end
