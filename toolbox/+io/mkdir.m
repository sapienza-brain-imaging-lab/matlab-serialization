function mkdir (path)
	%IO.MKDIR       Create directory
	%
	%  IO.MKDIR(PATH) creates the directory PATH. Differently from the
	%  built-in MKDIR function, IO.MKDIR tries to recursively create PATH's
	%  parents if they do not exist. If PATH already exists, no errors or
	%  warnings are reported.

	arguments
		path(1,:)	string
	end

	for i=1:length(path)
		if ~isfolder(path(i))
			recursiveMkDir(io.abspath(path(i)));
		end
	end
end

function recursiveMkDir (p)
	pp = fileparts(p);
	if p ~= pp && ~isfolder(pp)
		recursiveMkDir(pp);
	end
	mkdir(p);
end