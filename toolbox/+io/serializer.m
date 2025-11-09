%SERIALIZER Abstract base class for object serialization
%   This abstract class provides the foundation for all serialization and
%   deserialization operations in the toolbox. It defines common properties
%   and methods used by both encoders and decoders.
%
%   The class manages:
%   - Serialization format (JSON, XML)
%   - Serialization options
%   - Class metadata caching and property management
%
%   This class is extended by:
%   - io.serialization.Encoder: Base class for encoders
%   - io.serialization.Decoder: Base class for decoders
%
%   See also IO.SERIALIZATION.ENCODER, IO.SERIALIZATION.DECODER
classdef (Abstract) serializer < handle
	properties (GetAccess = public, SetAccess = immutable, Transient)
		%FORMAT Serialization format identifier (e.g., "json", "xml")
		Format(1,1)		string
	end

	properties (GetAccess = public, SetAccess = protected, Transient)
		%OPTIONS Serialization options object
		%   Can be EncodingOptions or DecodingOptions depending on the
		%   specific serializer implementation
		Options
	end

	methods (Static, Access = public)
		function reset
			%RESET Reset the internal class metadata cache
			%   SERIALIZER.RESET() clears all cached class metadata,
			%   forcing re-analysis of classes on next use
			io.serialization.Class.reset();
		end
	end

	methods
		function this = serializer (format, options)
			%SERIALIZER Construct a new serializer
			%   OBJ = SERIALIZER(FORMAT, OPTIONS) creates a new serializer
			%   with the specified format and options
			%
			%   Input arguments:
			%   - FORMAT: String identifying the serialization format
			%   - OPTIONS: Serialization options object
			this.Format = format;
			this.Options = options;
		end
	end

	methods (Access = protected, Sealed)
		function [classInfo, property] = getClass (~, className)
			%GETCLASS Get metadata for a class
			%   [INFO, PROPS] = GETCLASS(OBJ, CLASSNAME) retrieves the
			%   class metadata and its serializable properties
			%
			%   Input arguments:
			%   - CLASSNAME: Name of the class to analyze
			%
			%   Output arguments:
			%   - INFO: Class metadata object
			%   - PROPS: Array of enabled property metadata
			classInfo = io.serialization.Class.find(className);
			property = enabledProperties(classInfo);
		end
	end
end

