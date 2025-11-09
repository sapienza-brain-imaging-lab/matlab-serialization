%ENCODINGOPTIONS Base class for serialization options
%   This class defines common options used during serialization of
%   MATLAB objects to various formats (JSON, XML).
%
%   The class provides configuration for:
%   - File handling and paths
%   - Character encoding
%   - Missing value representation
%   - Output formatting
%
%   This class is extended by format-specific options classes:
%   - JsonEncodingOptions
%   - XmlEncodingOptions
%
%   Example:
%      % Create format-specific options
%      opts = JsonEncodingOptions(...
%             'ReferenceFolder', '/path/to/output', ...
%             'PrettyPrint', true);
%
%   See also IO.SERIALIZATION.JSONENCODINGOPTIONS, IO.SERIALIZATION.XMLENCODINGOPTIONS
classdef EncodingOptions
	properties (Access = public)
		%REFERENCEFOLDER Base folder for resolving relative paths
		%   Default is the current working directory
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd

		%MISSINGSTRING String to use for missing values
		%   String to use when encoding missing values
		MissingString(1,1)		string = missing

		%ENCODING Character encoding for file operations
		%   Default is "UTF-8"
		Encoding(1,1)			string = "UTF-8"

		%PRETTYPRINT Whether to format output for readability
		%   If true, adds indentation and line breaks
		PrettyPrint(1,1)		logical = false
	end

	properties (GetAccess = public, SetAccess = ?io.serialization.Encoder)
		%FILENAME Path where to save the encoded output
		%   Set automatically by encoder when writing to file
		FileName(1,1)			string = missing
	end
end