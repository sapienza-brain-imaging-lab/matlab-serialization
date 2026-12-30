function file = abspath (file, root)
	%IO.ABSPATH   Convert a partial or relative pathname to an absolute pathname.
	%   IO.ABSPATH(P) returns the full absolute pathname computed from P. For
	%   example, if the current directory is /usr/local/bin, IO.ABSPATH('..')
	%   will return '/usr/local'.
	%
	%   IO.ABSPATH(P,CWD) computes the absolute pathname relative to CWD
	%   instead of the current directory.
	%
	%   See also IO.RELPATH, FULLFILE, FILEPARTS.

	arguments
		file(1,:)		string
		root(1,1)		string = string(missing)
	end

	flag = ismissing(file) | io.isabsolute(file);
	if all(flag)
		return;
	end

	if ismissing(root)
		root = pwd;
	else
		root = rel2abs(char(root), pwd);
	end

	for i=find(~flag)
		file(i) = string(rel2abs(char(file(i)), root));
	end
end
