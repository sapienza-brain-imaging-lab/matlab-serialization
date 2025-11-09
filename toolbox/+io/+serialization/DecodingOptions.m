%DECODINGOPTIONS Base class for deserialization options
%   This class defines common options used during deserialization of
%   data from various formats (JSON, XML) into MATLAB objects.
%
%   The class provides configuration for:
%   - File handling and paths
%   - Character encoding
%   - Missing value handling
%   - Reloading behavior
%
%   This class is extended by format-specific options classes:
%   - JsonDecodingOptions
%   - XmlDecodingOptions
%
%   Example:
%      % Create format-specific options
%      opts = JsonDecodingOptions(...
%             'ReferenceFolder', '/path/to/data', ...
%             'Encoding', 'UTF-8');
%
%   See also IO.SERIALIZATION.JSONDECODINGOPTIONS, IO.SERIALIZATION.XMLDECODINGOPTIONS
classdef DecodingOptions
	properties (Access = public)
		%REFERENCEFOLDER Base folder for resolving relative paths
		%   Default is the current working directory
		ReferenceFolder(1,1)	string {mustBeFolder} = pwd

		%MISSINGSTRINGS Strings to treat as missing values
		%   Array of strings that should be converted to missing
		MissingStrings(1,:)		string

		%ENCODING Character encoding for file operations
		%   Default is "UTF-8"
		Encoding(1,1)			string = "UTF-8"
	end

	properties (GetAccess = public, SetAccess = ?io.serialization.Decoder)
		%FILENAME Path to the file being decoded
		%   Set automatically by decoder when reading from file
		FileName(1,1)			string = missing

		%RELOADING Whether operation is reloading existing object
		%   True when updating an existing object, false for new objects
		Reloading(1,1)			logical = false
	end
end