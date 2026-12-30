function remove (path)
	%IO.REMOVE       Delete file or directory
	%
	%  IO.REMOVE(PATH) deletes the file or directory PATH. Directories are
	%  removed recursively. If PATH does not exist, no error or warning is
	%  generated.

	arguments
		path(1,:)	string
	end

	for i=1:length(path)
		if isfolder(path(i))
			rmdir(path(i), 's');
		elseif isfile(path(i))
			delete(path(i));
		end
	end
end
