classdef (Abstract, AllowedSubclasses={?io.serialization.Encoder, ?io.serialization.Decoder}) serializer < handle & matlab.mixin.Heterogeneous
	methods (Static, Access = public)
		function reset
			io.serialization.Dictionary.reset();
		end

		function [varargout] = encode (value, fileName, options, args)
			arguments
				value
				fileName(1,1)			string = string(missing)
				options(1,1)			io.serialization.EncodingOptions = io.serialization.EncodingOptions
				args.?io.serialization.EncodingOptions
			end

			fn = fieldnames(args);
			for i=1:length(fn)
				options.(fn{i}) = args.(fn{i});
			end

			hasFilename = strlength(fileName) > 0;
			if options.Format == "auto"
				if hasFilename
					parts = split(fileName, '.');
					options.Format = parts(end);
				else
					error('io:serialization:noformat', 'You must specify the output format of the encoding process.');
				end
			end

			formatter = io.serialization.Dictionary.getFormatter(options.Format);
			if ~formatter.SupportDictionaries
				options.EnableDictionaries = false;
			end

			encoder = io.serialization.Encoder(options);
			node = encode(encoder, value);

			serialized = serialize(formatter, node, options, fileName);
			if nargout || ~hasFilename
				varargout{1} = serialized;
			end
			if nargout > 1
				varargout{2} = node;
			end
		end

		function [value, varargout] = decode (serialized, className, options, arg, optionsArg)
			arguments
				serialized
				className			string {mustBeNonzeroLengthText, mustBeScalarOrEmpty} = string.empty
				options(1,1)		io.serialization.DecodingOptions = io.serialization.DecodingOptions
				arg.Format(1,1)		string = "auto"
				optionsArg.?io.serialization.DecodingOptions
			end

			hasFilename = false;
			if ischar(serialized) || iscellstr(serialized) || isstring(serialized)
				fileName = string(serialized);
				if isscalar(fileName) && isfile(fileName)
					hasFilename = true;
				end
			end
			if arg.Format == "auto"
				if hasFilename
					parts = split(fileName, '.');
					arg.Format = parts(end);
				elseif isa(serialized, 'io.serialization.EncodedNode')
					arg.Format = "json";
				else
					error('io:serialization:noformat', 'You must specify the format of the value to be decoded.');
				end
			end

			formatter = io.serialization.Dictionary.getFormatter(arg.Format);
			fn = fieldnames(optionsArg);
			for i=1:length(fn)
				options.(fn{i}) = optionsArg.(fn{i});
			end

			if hasFilename
				[node, serialized] = load(formatter, fileName, options);
			else
				node = deserialize(formatter, serialized, options);
			end

			decoder = io.serialization.Decoder(formatter, options);
			value = decode(decoder, node, className);
			if nargout > 1
				varargout{1} = node;
			end
			if nargout > 2
				varargout{2} = serialized;
			end
		end
	end

	methods (Static, Access = ?io.serialization.Dictionary)
		function customizeSerialization (classInfo)
			feval(classInfo.Name + ".customizeSerialization", classInfo);
		end
	end
end
