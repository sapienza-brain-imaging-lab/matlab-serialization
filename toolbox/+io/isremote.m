function flag = isremote (file)
	%IO.ISREMOTE     Determine if a pathname points to a remote file

	arguments
		file(1,:)		string
	end

	flag = startsWith(file, ["http:/", "https:/", "s3:/", "wasbs:/", "hdfs:/"]);
end
