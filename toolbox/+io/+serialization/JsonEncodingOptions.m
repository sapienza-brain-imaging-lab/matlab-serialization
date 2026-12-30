%JSONENCODINGOPTIONS Configuration options for JSON encoding
%   This class defines the options that control how MATLAB objects are
%   serialized to JSON format. It extends the base EncodingOptions class
%   with JSON-specific settings.
%
%   Properties:
%     EncodeAsArray - If true, forces encoding as JSON array even for single
%                     objects. Default is false.
%     ConvertInfAndNaN - If true, writes Inf and NaN as null, that is read
%                        back as NaN. If false, writes them as they are:
%                        MATLAB can read them, but they are not valid JSON.
%                        Default is true.
%
%   Example:
%      json = jsonencode(obj, EncodeAsArray=true, ConvertInfAndNaN=false);
%
%   See also IO.SERIALIZATION.ENCODINGOPTIONS, JSONENCODE
classdef JsonEncodingOptions < io.serialization.EncodingOptions
	properties (Access = public)
		%ENCODEASARRAY Force encoding as JSON array
		%   If true, forces encoding as JSON array even for single objects
		EncodeAsArray(1,1)		logical = false

		%CONVERTINFANDNAN Convert Inf/NaN to valid JSON
		%   If true, writes Inf and NaN as null, that is read back as NaN.
		%   If false, writes them as they are: not valid JSON, but MATLAB
		%   can read it
		ConvertInfAndNaN(1,1)	logical = true
	end

	methods
		function this = JsonEncodingOptions (options)
			%JSONENCODINGOPTIONS Construct JSON encoding options
			%   OPTS = JSONENCODINGOPTIONS() creates options with default values
			%
			%   OPTS = JSONENCODINGOPTIONS('Name',Value,...) creates options
			%   with the specified name-value pair settings
			%
			%   Input arguments:
			%   - Name-value pairs for any property of the class
			%
			%   Output arguments:
			%   - OPTS: Configured JsonEncodingOptions object
			arguments
				options.?io.serialization.JsonEncodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end
