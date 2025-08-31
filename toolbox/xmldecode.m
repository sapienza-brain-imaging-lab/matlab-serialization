function value = xmldecode (text, className, options, args)
	arguments
		text(1,1)		string
		className(1,1)	string = string(missing)
		options(1,1)	io.serialization.XmlDecodingOptions = io.serialization.XmlDecodingOptions
		args.?io.serialization.XmlDecodingOptions
	end

	fn = fieldnames(args);
	for i=1:length(fn)
		options.(fn{i}) = args.(fn{i});
	end

	if isfile(text)
		decoder = io.serialization.XmlDecoder.load(text, options);
	else
		decoder = io.serialization.XmlDecoder.decode(text, options);
	end
	value = getValue(decoder, className);
end