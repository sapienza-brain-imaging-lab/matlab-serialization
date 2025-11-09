%JSONDECODINGOPTIONS Configuration options for JSON decoding
%   This class defines the options that control how JSON data is
%   deserialized into MATLAB objects. It extends the base DecodingOptions
%   class and inherits all its functionality.
%
%   The class supports configuration of:
%   - File handling (inherited)
%   - Character encoding (inherited)
%   - Missing value handling (inherited)
%
%   Example:
%      % Create options with custom settings
%      opts = JsonDecodingOptions('Encoding', 'UTF-8');
%      % Use options in jsondecode
%      obj = jsondecode(template, jsonStr, 'Options', opts);
%
%   See also IO.SERIALIZATION.DECODINGOPTIONS, JSONDECODE
classdef JsonDecodingOptions < io.serialization.DecodingOptions
	methods
		function this = JsonDecodingOptions (options)
			%JSONDECODINGOPTIONS Construct JSON decoding options
			%   OPTS = JSONDECODINGOPTIONS() creates options with default values
			%
			%   OPTS = JSONDECODINGOPTIONS('Name',Value,...) creates options
			%   with the specified name-value pair settings
			%
			%   Input arguments:
			%   - Name-value pairs for any property of the class
			%
			%   Output arguments:
			%   - OPTS: Configured JsonDecodingOptions object
			arguments
				options.?io.serialization.JsonDecodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end