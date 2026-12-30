function T_out = tablecat (tables)
	%IO.TABLECAT   Concatenate tables with different columns
	%   T = IO.TABLECAT(T1, T2, ...) puts the rows of all tables together. Columns that a table does not
	%   have are filled with missing data.

	arguments (Repeating)
		tables	table
	end

	allVars = {};
	for i = 1:numel(tables)
		allVars = union(allVars, tables{i}.Properties.VariableNames, 'stable');
	end

	for i = 1:numel(tables)
		T = tables{i};
		missingVars = setdiff(allVars, T.Properties.VariableNames);
		for k = 1:numel(missingVars)
			T.(missingVars{k}) = repmat(missing, height(T), 1);
		end
		tables{i} = T(:, allVars);
	end

	T_out = vertcat(tables{:});
end
