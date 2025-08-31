function value = jsondecode (text, className, options, args)
	arguments
		text(1,1)			string
		className(1,1)		string = string(missing)
		options(1,1)		io.serialization.JsonDecodingOptions = io.serialization.JsonDecodingOptions
		args.?io.serialization.JsonDecodingOptions
	end

	fn = fieldnames(args);
	for i=1:length(fn)
		options.(fn{i}) = args.(fn{i});
	end

	if isfile(text)
		decoder = io.serialization.JsonDecoder.load(text, options);
	else
		decoder = io.serialization.JsonDecoder.decode(text, options);
	end
	value = getValue(decoder, className);
end
