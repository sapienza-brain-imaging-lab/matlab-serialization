function fileName = checkfile (fileName, options)
	%IO.CHECKFILE   Prepare the name of a file
	%   FILE = IO.CHECKFILE(FILE) returns the absolute path of a file.
	%
	%   IO.CHECKFILE(FILE, Extension="txt") changes its extension.
	%
	%   IO.CHECKFILE(FILE, MustExist=true) gives an error if the file does not exist.
	%
	%   IO.CHECKFILE(FILE, CreateParent=true) creates its folder.

	arguments
		fileName(1,:)				string
		options.Extension(1,1)		string
		options.MustExist(1,1)		logical = false
		options.CreateParent(1,1)	logical = false
	end

	[p,f,e] = fileparts(fileName);
	if isfield(options, 'Extension')
		if startsWith(options.Extension, ".")
			e = options.Extension;
		else
			e = "." + options.Extension;
		end
	end
	p = io.abspath(p);
	if options.CreateParent
		io.mkdir(p);
	end
	fileName = fullfile(p, f + e);
	if options.MustExist
		mustBeFile(fileName);
	end
end