function path = abs2rel (file, root)
	% Path of a file from a folder. Both must be absolute, and the result is empty if they are the same

	level = levels(file);
	rootLevel = levels(root);
	same = @strcmp;
	if ispc, same = @strcmpi; end

	if ispc && ~(~isempty(level) && ~isempty(rootLevel) && same(level(1), rootLevel(1)))
		path = file;	% Another drive
		return
	end

	n = min(length(level), length(rootLevel));
	n = find([~same(level(1:n), rootLevel(1:n)), true], 1) - 1;
	path = char(strjoin([repmat("..", 1, length(rootLevel) - n), level(n+1:end)], filesep));
end

function level = levels (path)
	level = split(string(path), filesep)';
	level(level == "") = [];
end
