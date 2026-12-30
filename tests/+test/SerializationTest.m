classdef SerializationTest < matlab.unittest.TestCase
	properties (GetAccess = public, SetAccess = immutable)
		dataFolder = fullfile(fileparts(fileparts(mfilename("fullpath"))), "data")
	end

	methods (Test)
		function books (testCase)
			value = xmldecode(fullfile(testCase.dataFolder, "books.xml"));
			txt = xmlencode(value);
			value2 = xmldecode(txt);
			testCase.verifyEqual(value, value2);
		end

		function glossaryXml (testCase)
			value = xmldecode(fullfile(testCase.dataFolder, "glossary.xml"));
			txt = xmlencode(value);
			value2 = xmldecode(txt);
			testCase.verifyEqual(value2, value);
		end

		function glossaryJson (testCase)
			value = io.jsondecode(fullfile(testCase.dataFolder, "glossary.json"));
			encoder = io.serialization.JsonEncoder.encode(value);
			txt = write(encoder);
			value2 = io.jsondecode(txt);
			testCase.verifyEqual(value2, value);
		end

		function infiniteNumbersInJson (testCase)
			value = struct(a=[NaN; Inf; 1]);
			testCase.verifyEqual(io.jsondecode(io.jsonencode(value)).a, [NaN; NaN; 1]);
			testCase.verifyEqual(io.jsondecode(io.jsonencode(value, ConvertInfAndNaN=false)), value);
		end

		function dcm (testCase)
			if ~isempty(which('ni.dcm.Model'))
				M = ni.dcm.Model(regions=["Region1","Region2","Region3"],conditions=["faccio","provo","imito"]);
				connect(M, "Region3", "Region2");
				connect(M, "Region1", "Region2");
				drive(M, "faccio", "Region3");
				modulate(M, M.region(1), M.connection(2));
				modulate(M, "faccio", M.connection(1));

				str = jsonencode(M);
				M2 = io.jsondecode(str, 'ni.dcm.Model');
				testCase.verifyEqual(M2, M);

				M2 = jsondecode(ni.dcm.Model.empty, str);
				testCase.verifyEqual(M2, M);
			end
		end

		function xmlEncoding (testCase)
			value = struct(Name="Attività →");
			str = xmlencode(value, RootName="Test");
			testCase.verifySubstring(str, 'encoding="UTF-8"');
			testCase.verifyEqual(xmldecode(str), value);
		end

		function customclass (testCase)
			obj = test.sertest;
			str = jsonencode(obj);
			obj2 = io.jsondecode(str, 'test.sertest');
			testCase.verifyEqual(obj2, obj);

			str = xmlencode(obj);
			obj2 = xmldecode(str, 'test.sertest');
			testCase.verifyEqual(obj2, obj);
		end
	end
end