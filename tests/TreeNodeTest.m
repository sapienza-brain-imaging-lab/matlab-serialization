classdef TreeNodeTest < matlab.unittest.TestCase
	methods (Test)
		function books (testCase)
			S = io.xml.decode(fileread(fullfile(fileparts(mfilename("fullpath")), "books.xml")));
			txt = io.xml.encode(S);
			S2 = io.xml.decode(txt);
			testCase.verifyEqual(S, S2);
		end

		function glossaryXml (testCase)
			S = io.xml.decode(fileread(fullfile(fileparts(mfilename("fullpath")), "glossary.xml")));
			txt = io.xml.encode(S);
			S2 = io.xml.decode(txt);
			testCase.verifyEqual(S, S2);
		end

		function glossaryJson (testCase)
			S = io.json.decode(fileread(fullfile(fileparts(mfilename("fullpath")), "glossary.json")));
			txt = io.json.encode(S);
			S2 = io.json.decode(txt);
			testCase.verifyEqual(S, S2);
		end
	end
end