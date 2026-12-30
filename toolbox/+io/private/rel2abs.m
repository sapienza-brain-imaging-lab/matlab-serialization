function path = rel2abs (path, root)
	% Absolute path of a file from an absolute folder, without "." and ".."

	if ispc
		path = strrep(path, '/', '\');
		drivePattern = '^(\\\\[^\\]+\\[^\\]+|[A-Za-z]:)';
		drive = regexp(path, drivePattern, 'match', 'once');
		if isempty(drive)
			drive = regexp(root, drivePattern, 'match', 'once');
			if ~startsWith(path, '\')
				path = [root, '\', path];
				path(1:length(drive)) = [];
			end
		else
			path(1:length(drive)) = [];
		end
	else
		path = strrep(path, '\', '/');
		drive = '';
		if strcmp(path, '~') || startsWith(path, '~/')
			path = [getenv('HOME'), path(2:end)];
		elseif ~startsWith(path, '/')
			path = [root, '/', path];
		end
	end

	level = strings(1, 0);
	for next = split(string(path), filesep)'
		if next == ".."
			level = level(1:end-1);
		elseif next ~= "" && next ~= "."
			level(end+1) = next; %#ok<AGROW>
		end
	end
	isFolder = endsWith(path, filesep) && ~isempty(level);
	path = [drive, filesep, char(strjoin(level, filesep))];
	if isFolder, path = [path, filesep]; end
end
