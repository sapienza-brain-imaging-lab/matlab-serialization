function T = readtsv (fileName, arg)
	%READTSV   Read a table from a TSV file
	%   T = READTSV(FILE) reads a table from a file with columns separated by tabs.
	%
	%   READTSV(FILE, missingData="n/a") reads this text as missing data.
	%
	%   READTSV(FILE, convertNumbers=false) reads all columns as text.
	%
	%   See also WRITETSV

	arguments
		fileName(1,1)			string {mustBeFile}
		arg.missingData(1,1)	string = ""
		arg.convertNumbers(1,1)	logical = true
	end

	if arg.convertNumbers
		T = readtable(fileName, ...
			FileType='delimitedtext', ...
			Delimiter='\t', ...
			TextType='string', ...
			VariableNamingRule='preserve', ...
			TreatAsMissing=arg.missingData);
	else
		options = detectImportOptions(fileName, ...
			FileType='delimitedtext', ...
			Delimiter='\t', ...
			TextType='string', ...
			VariableNamingRule='preserve', ...
			TreatAsMissing=arg.missingData);
		[options.VariableTypes{:}] = deal('string');
		T = readtable(fileName, options);
	end
end
