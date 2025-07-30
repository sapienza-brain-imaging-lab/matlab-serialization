function str = encode (node, options)
	arguments
		node(1,1)					treenode
		options.PrettyPrint(1,1)	logical = true
	end

	str = jsonencode(node.value, ConvertInfAndNaN=false, PrettyPrint=options.PrettyPrint);
end
