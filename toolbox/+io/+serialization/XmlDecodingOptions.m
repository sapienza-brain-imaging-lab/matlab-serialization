%XMLDECODINGOPTIONS Configuration options for XML decoding
%   RootName        - Give an error if the first element does not have this name
%   AttributeSuffix - Added to the name of attributes, to make the fields of a structure
%   TextContentName - Field for the text of an element that also has attributes
%
%   See also IO.SERIALIZATION.DECODINGOPTIONS, XMLDECODE
classdef XmlDecodingOptions < io.serialization.DecodingOptions
	properties (Access = public)
		RootName(1,1)			string = missing
		AttributeSuffix(1,1)	string = "_XmlAttribute"
		TextContentName(1,1)	string = "XmlTextContent"
	end

	methods
		function this = XmlDecodingOptions (options)
			arguments
				options.?io.serialization.XmlDecodingOptions
			end

			this.ReferenceFolder = pwd;
			fn = fieldnames(options);
			for i=1:length(fn)
				this.(fn{i}) = options.(fn{i});
			end
		end
	end
end