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

		function dcm (testCase)
			if ~isempty(which('ni.dcm.Model'))
				M = ni.dcm.Model(name="Modellomio",regions=["Region1","Region2","Region3"],conditions=["faccio","provo","imito"],remap=["faccio1","faccio";"faccio2","faccio"]);
				connect(M, "Region3", "Region2");
				connect(M, "Region1", "Region2");
				drive(M, "faccio", "Region3");
				modulate(M, M.region(1), M.connection(2));
				modulate(M, "faccio", M.connection(1));

				str = jsonencode(M, PrettyPrint=true)
				M2 = io.jsondecode(str, 'ni.dcm.Model');
				testCase.verifyEqual(M2, M);

				M2 = jsondecode(ni.dcm.Model.empty, str);
				testCase.verifyEqual(M2, M);

				str = xmlencode(M, PrettyPrint=true)
				M2 = xmldecode(str, 'ni.dcm.Model');
				testCase.verifyEqual(M2, M);

				M2 = xmldecode(ni.dcm.Model.empty, str);
				testCase.verifyEqual(M2, M);
			end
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