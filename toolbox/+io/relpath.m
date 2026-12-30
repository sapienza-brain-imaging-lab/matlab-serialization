function file = relpath (file, root)
	%IO.RELPATH   Convert an absolute to a relative pathname.
	%   IO.RELPATH(P) returns a pathname relative to the current directory
	%   computed from P. For example, if the current directory is /usr/local/bin,
	%   IO.RELPATH('/usr/local') will return '..'.
	%
	%   IO.RELPATH(P,CWD) computes a pathname relative to CWD
	%   instead of the current directory.
	%
	%   See also IO.ABSPATH, FULLFILE, FILEPARTS.

	arguments
		file(1,:)		string
		root(1,1)		string = string(missing)
	end

	cwd = pwd;
	if ismissing(root)
		root = cwd;
	else
		root = rel2abs(char(root), cwd);
	end
	for i=1:length(file)
		if ~ismissing(file(i)) && ~io.isremote(file(i))
			f = rel2abs(char(file(i)), cwd);
			file(i) = string(abs2rel(f, root));
		end
	end
end