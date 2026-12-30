classdef (HandleCompatible) file < mixin.comparable & mixin.serializable
	%IO.FILE   File that an object refers to
	%   F = IO.FILE(NAMES) makes an array of files from their names. F.fullName is the absolute path of
	%   a file, that must exist.
	%
	%   When it is written as JSON or XML, its path is saved from the folder of that file: they can be
	%   moved together.
	%
	%   See also IO.DIRTAGS, MIXIN.SERIALIZABLE

	properties (GetAccess = public, SetAccess = ?io.serializer)
		fileName(1,1)		string {mustBeNonzeroLengthText} = "file"
		absolutePath(1,1)	string = string(missing)
		relativePath(1,1)	string = string(missing)
	end

	properties (GetAccess = public, SetAccess = private)
		referencePath(1,1)	string = pwd
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		fullName(1,1)		string
	end

	methods
		function this = file (data)
			if isa(data, class(this))
				this = data;
				return;
			end
			if ischar(data) || isstring(data) || iscellstr(data)
				data = io.dirtags.apply(data);
			else
				error('Invalid file name.');
			end
			if isempty(data)
				this(:) = [];
				return;
			end

			this.referencePath = pwd;
			if io.isabsolute(data(1))
				this = setAbsolutePath(this, data(1));
			else
				this = setRelativePath(this, data(1));
			end

			for i=2:numel(data)
				this(i) = feval(class(this), data(i));
			end
		end

		function fileName = get.fullName (this)
			fileName = getFullName(this);
			if ~isfile(fileName)
				error("File not found: '%s'.", this.fileName);
			end
		end
	end

	methods (Access = public, Sealed)
		function flag = exist (this)
			flag = false(size(this));
			for i=1:numel(this)
				flag(i) = exist(getFullName(this(i)), 'file') > 0;
			end
		end

		function flag = isfile (this)
			flag = false(size(this));
			for i=1:numel(this)
				flag(i) = isfile(getFullName(this(i)));
			end
		end

		function flag = isfolder (this)
			flag = false(size(this));
			for i=1:numel(this)
				flag(i) = isfolder(getFullName(this(i)));
			end
		end

		function this = setReferencePath (this, referencePath)
			arguments
				this(1,:)			io.file
				referencePath(1,1)	string
			end

			mustBeFolder(io.dirtags.apply(referencePath));
			for i=1:length(this)
				this(i).referencePath = referencePath;
				if ~isfile(getFileNameFromRelativePath(this(i))) && isfile(getFileNameFromAbsolutePath(this(i)))
					this(i).relativePath = io.relpath(this(i).absolutePath, this(i).referencePath);
					if strlength(this(i).relativePath) == 0
						this(i).relativePath = ".";
					end
				end
			end
		end

		function this = setRelativePath (this, relativeFileName)
			arguments
				this(1,:)				io.file
				relativeFileName(1,:)	string
			end

			assert(length(relativeFileName) == length(this), 'Matrix dimensions must agree.');
			for i=1:length(this)
				[this(i).relativePath, f, e] = fileparts(relativeFileName(i));
				if this(i).relativePath == ""
					this(i).relativePath = string(missing);
				end
				this(i).fileName = f + e;
				this(i).absolutePath = string(missing);
			end
		end

		function this = setAbsolutePath (this, absoluteFileName)
			arguments
				this(1,:)				io.file
				absoluteFileName(1,:)	string
			end

			assert(length(absoluteFileName) == length(this), 'Matrix dimensions must agree.');
			for i=1:length(this)
				[this(i).absolutePath, f, e] = fileparts(absoluteFileName(i));
				if this(i).absolutePath == ""
					this(i).absolutePath = string(missing);
				else
					this(i).absolutePath = io.abspath(this(i).absolutePath);
				end
				this(i).fileName = f + e;
				this(i).relativePath = io.relpath(this(i).absolutePath, this(i).referencePath);
				if this(i).relativePath == "" || this(i).relativePath == this(i).absolutePath
					this(i).relativePath = string(missing);
				end
			end
		end
	end

	methods (Sealed)
		function s = saveobj (this)
			% MATLAB R2026b takes 1.5 ms to save each string property, but not a
			% string array: this matters when files are sent to parallel workers
			s = [this.fileName, this.absolutePath, this.relativePath, this.referencePath];
		end
	end

	methods (Static)
		function this = loadobj (this)
			if isstring(this)
				this = restore(io.file("file"), this);
			end
		end
	end

	methods (Access = protected, Sealed)
		function this = restore (this, s)
			this.fileName = s(1);
			this.absolutePath = s(2);
			this.relativePath = s(3);
			this.referencePath = s(4);
		end
	end

	methods (Access = protected, Sealed)
		function e = compareObjects (this, that)
			if isempty(this)
				e = true;
			else
				e = strcmp([this.fullName], [that.fullName]);
			end
		end

		function fileName = getFullName (this)
			fileName = getFileNameFromRelativePath(this);
			if ismissing(fileName)
				fileName = getFileNameFromAbsolutePath(this);
				if ismissing(fileName)
					fileName = getFileNameFromReferencePath(this);
				end
			elseif ~isfile(fileName)
				fileName2 = getFileNameFromAbsolutePath(this);
				if ~ismissing(fileName2)
					fileName = fileName2;
				end
			end
		end

		function fileName = getFileNameFromReferencePath (this)
			fileName = io.abspath(this.fileName, io.dirtags.apply(this.referencePath));
			if ispc, fileName = replace(fileName, "*", ""); end
		end

		function fileName = getFileNameFromAbsolutePath (this)
			if ismissing(this.absolutePath)
				fileName = string(missing);
			else
				fileName = fullfile(io.dirtags.apply(this.absolutePath), this.fileName);
				if ispc, fileName = replace(fileName, "*", ""); end
			end
		end

		function fileName = getFileNameFromRelativePath (this)
			if ismissing(this.relativePath)
				fileName = string(missing);
			else
				fileName = fullfile(io.abspath(this.relativePath, io.dirtags.apply(this.referencePath)), this.fileName);
				if ispc, fileName = replace(fileName, "*", ""); end
			end
		end
	end

	properties (Access = private, Constant)
		customizeEncoding = @customizeEncoding
	end

	methods (Access = protected, Static)
		function this = constructObject (decoder)
			if decoder.Format == "xml"
				name = getTextValue(decoder, "string");
			else
				name = getChildValue(decoder, "name", DataType="string");
			end
			this = feval(decoder.ClassName, name);
			this = setReferencePath(this, decoder.Options.ReferenceFolder);
		end
	end
end

function customizeEncoding (serializationInfo)
	serializationInfo.Property("fileName").SerializedName = "name";
	serializationInfo.Property("fileName").SerializationMode = "text";
	serializationInfo.Property("absolutePath").Optional = true;
	serializationInfo.Property("absolutePath").SerializationMode = "attribute";
	serializationInfo.Property("relativePath").Optional = true;
	serializationInfo.Property("relativePath").SerializationMode = "attribute";

	serializationInfo.BeforeEncoding = @beforeEncoding;
	serializationInfo.AfterDecoding = @afterDecoding;
	serializationInfo.RootName = "File";
end

function this = beforeEncoding (this, encoder)
	fileName = getFullName(this);
	this = setReferencePath(this, encoder.Options.ReferenceFolder);
	if isfile(fileName) && ~isfile(this)
		this = setAbsolutePath(this, fileName);
		this.absolutePath = string(missing);
	end
end

function this = afterDecoding (this, decoder)
	if ismissing(this.absolutePath) && ismissing(this.relativePath)
		this.absolutePath = decoder.Options.ReferenceFolder;
	end
end