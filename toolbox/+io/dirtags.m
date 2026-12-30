classdef dirtags < handle
	%IO.DIRTAGS      Tag directory names and replace tags
	%
	%  IO.DIRTAGS allows to associate tags such as DATA_DIR or SETTINGS_DIR
	%  to given folders: associations are automatically persisted across
	%  MATLAB sessions. You can then perform string substitutions so that
	%  expressions like "${DATA_DIR}/subdir/file.txt" map to the correct
	%  file location.
	%
	%  Syntax:
	%     T = IO.DIRTAGS.SET(TAG, FOLDER) permanently associates the given
	%     tags to the given folders. FOLDER must point to existing folders.
	%
	%     T = IO.DIRTAGS.GET(TAG) get the folders associated to the given
	%     tags: missing strings are returned for non existing tags.
	%
	%     T = IO.DIRTAGS.GET(TAG, DEFV) also returns and sets a default
	%     value for non existing tags. DEFV must point to existing folders.
	%
	%     IO.DIRTAGS.REMOVE(TAG) removes the associations of the given
	%     tags.
	%
	%     STR = IO.DIRTAGS.APPLY(STR) applies knowns tags to the given
	%     strings, returning the same strings after replacing the tags with
	%     the corresponding folder names.

	properties (Access = private, Transient)
		fileName
		refs(1,1)	struct
	end

	properties (Access = private, Constant)
		instance = io.dirtags
	end

	methods (Access = private)
		function this = dirtags
			this.fileName = fullfile(prefdir, 'iodirpref.json');
			if isfile(this.fileName)
				try %#ok<TRYNC>
					this.refs = jsondecode(fileread(this.fileName));
				end
			end
		end

		function save (this)
			fileID = fopen(this.fileName, 'w');
			fwrite(fileID, jsonencode(this.refs));
			fclose(fileID);
		end
	end

	methods (Access = public, Static)
		function tag = get (tag, defv)
			arguments
				tag		string {mustBeValidVariableName}
				defv	string = string.empty
			end

			if ~isempty(defv)
				if isscalar(defv)
					defv = repmat(defv, size(tag));
				else
					assert(isequal(size(tag), size(defv)), 'Matrix dimensions must agree.');
				end
			end
			instance = io.dirtags.instance;
			modified = false;
			for i=1:numel(tag)
				if isfield(instance.refs, tag(i))
					tag(i) = string(instance.refs.(tag(i)));
				elseif ~isempty(defv)
					instance.refs.(tag(i)) = char(defv(i));
					tag(i) = defv(i);
					modified = true;
				else
					tag(i) = missing;
				end
			end
			if modified
				save(instance);
			end
		end

		function set (tag, folder)
			arguments
				tag(1,:)	string {mustBeValidVariableName}
				folder(1,:)	string {mustBeFolder}
			end

			assert(length(tag) == length(folder), 'Matrix dimensions must agree.');
			instance = io.dirtags.instance;
			for i=1:length(tag)
				instance.refs.(tag(i)) = char(folder(i));
			end
			save(instance);
		end

		function remove (tag)
			arguments
				tag(1,:)	string {mustBeValidVariableName}
			end

			instance = io.dirtags.instance;
			tag = tag(ismember(tag, fieldnames(instance.refs)));
			if ~isempty(tag)
				instance.refs = rmfield(instance.refs, tag);
				save(instance);
			end
		end

		function str = apply (str)
			arguments
				str			string
			end

			instance = io.dirtags.instance;
			tag = "${" + fieldnames(instance.refs) + "}";
			folder = struct2cell(instance.refs);
			str = replace(str, tag, folder);
		end
	end
end
