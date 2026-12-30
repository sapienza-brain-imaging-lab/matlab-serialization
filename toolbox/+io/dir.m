function [F, D, P] = dir (P, options)
	%IO.DIR       List contents of directory
	%
	%  [F,D] = IO.DIR(PATH) lists the files and subdirectories in directory
	%  PATH and returns them in string arrays F and D, respectively. Names
	%  starting with '.' are not reported.
	%
	%  IO.DIR(PATH, HiddenFiles=true) also reports entries starting
	%  with '.', but does not report the special '.' and '..' entries.
	%
	%  IO.DIR(PATH, FullPath=true) returns the full absolute path of each
	%  file and subdirectory.

	arguments
		P(1,1) string = pwd
		options.HiddenFiles(1,1) = false
		options.FullPath(1,1) = false
	end

	d = dir(P);
	if options.HiddenFiles
		d(ismember({d.name},{'.','..'})) = [];
	else
		d(startsWith({d.name}, '.')) = [];
	end
	isdir = [d.isdir];
	if options.FullPath
		d = string(fullfile({d.folder}, {d.name}));
	else
		d = string({d.name});
	end
	F = d(~isdir);
	D = d(isdir);
end