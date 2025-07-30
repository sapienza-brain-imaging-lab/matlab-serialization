classdef (HandleCompatible, Abstract) serializable
	methods (Access = public, Sealed)
		function [varargout] = writestruct (this, filename, arg, options)
			arguments
				this(1,:)						io.serializable
				filename(1,1)					string = string(missing)
				arg.FileType(1,1)				string {mustBeMember(arg.FileType, ["auto","xml","json"])} = "auto"
				%arg.SaveClassName(1,1)			logical = true
				options.Encoding(1,1)			string
				options.PrettyPrint(1,1)		logical
				options.PreserveInfAndNaN(1,1)	logical
				options.StructNodeName(1,1)		string
				options.AttributeSuffix(1,1)	string
				options.MissingString			string {mustBeScalarOrEmpty} = string.empty
				options.ReferenceFolder(1,1)	string {mustBeFolder} = pwd
			end

			if strlength(filename) > 0
				format = matlab.io.internal.struct.write.detectFileType(filename, arg.FileType);
			else
				format = arg.FileType;
				if format == "auto"
					format = "xml";
				end
			end
			if strcmp(format, 'json')
				if isfield(options, 'PreserveInfAndNaN')
					options.ConvertInfAndNaN = ~arg.PreserveInfAndNaN;
					options = rmfield(options, 'PreserveInfAndNan');
				else
					options.ConvertInfAndNaN = false;
				end
			end
			encoder = io.serializer.getEncoder(format);
			value = encode(encoder, this, filename, options);
			if nargout
				varargout = {value};
			end
		end

		function str = jsonencode (this, options)
			arguments
				this							io.serializable
				options.ConvertInfAndNaN(1,1)	logical = true
				options.PrettyPrint(1,1)		logical = false
				options.MissingString			string {mustBeScalarOrEmpty} = string.empty
				options.ReferenceFolder(1,1)	string {mustBeFolder} = pwd
			end

			encoder = io.serializer.getEncoder("json");
			str = encode(encoder, this, string(missing), options);
		end
	end

	methods (Access = public, Static)
		function this = readstruct (filename, className, arg, options)
			arguments
				filename(1,1)					string {mustBeNonzeroLengthText}
				className(1,1)					string {mustBeNonzeroLengthText}
				arg.FileType(1,1)				string {mustBeMember(arg.FileType, ["auto","xml","json"])} = "auto"
				%arg.StructNodeName(1,1)		string
				%arg.StructSelector(1,1)		string
				%arg.DateLocale(1,1)			string
				%arg.WebOptions(1,1)			weboptions
				%arg.ParsingMode(1,1)			string
				%arg.AllowComments(1,1)			logical
				%arg.AllowInfAndNaN(1,1)		logical
				%arg.AllowTrailingCommas(1,1)	logical
				%arg.RegisteredNamespaces(1,:)	string
				options.MissingString(1,:)		string = string.empty
				options.ReferenceFolder(1,1)	string {mustBeFolder} = pwd
			end

			f = isfile(filename);
			if f
				format = matlab.io.internal.struct.write.detectFileType(filename, arg.FileType);
			elseif arg.FileType == "auto"
				format = "xml";
			else
				format = arg.FileType;
			end

			decoder = io.serializer.getDecoder(format);
			if f
				this = load(decoder, filename, className, options);
			else
				this = decode(decoder, filename, className, options);
			end
		end

		function this = jsondecode (str, className, options)
			arguments
				str(1,1)						string
				className(1,1)					string {mustBeNonzeroLengthText}
				options.MissingString(1,:)		string = string.empty
				options.ReferenceFolder(1,1)	string {mustBeFolder} = pwd
			end

			decoder = io.serializer.getDecoder("json");
			this = decode(decoder, str, className, options);
		end
	end
end
