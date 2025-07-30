function node = decode (jsonString)
	arguments
		jsonString(1,1) string {mustBeNonzeroLengthText}
	end

	node = treenode.create("root", jsondecode(jsonString));
end
