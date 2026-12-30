function flag = isabsolute (file)
	%IO.ISABSOLUTE   Determine if a pathname is absolute.
	%   Remote files, and paths that start with a tag of IO.DIRTAGS, are absolute.

	arguments
		file(1,:)		string
	end

	flag = startsWith(file, ["http:/", "https:/", "s3:/", "wasbs:/", "hdfs:/", "${"]);
	if ispc
		flag = flag | startsWith(file, "\\") | matches(file, regexpPattern("[A-Za-z]:.*"));
	else
		flag = flag | startsWith(file, "/");
	end
end
