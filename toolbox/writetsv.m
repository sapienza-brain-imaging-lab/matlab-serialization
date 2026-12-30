function writetsv (T, fileName, arg)
	%WRITETSV   Write a table to a TSV file
	%   WRITETSV(T, FILE) writes a table to a file with columns separated by tabs.
	%
	%   WRITETSV(T, FILE, missingData="n/a") writes this text in place of missing data.
	%
	%   See also READTSV

	arguments
		T						table
		fileName(1,1)			string
		arg.missingData(1,1)	string = string(missing)
	end

	if strlength(arg.missingData) > 0
		for i=1:width(T)
			value = T.(i);
			if isnumeric(value)
				txt = compose("%.15g", value);
			else
				txt = string(value);
			end
			txt(ismissing(value) | txt == "") = arg.missingData;
			T.(i) = txt;
		end
	end

	writetable(T, fileName, ...
		FileType="text", ...
		Delimiter='\t', ...
		QuoteStrings='none');
end
