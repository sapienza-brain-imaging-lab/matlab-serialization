classdef TreeNodeTest < matlab.unittest.TestCase
	properties (GetAccess = public, SetAccess = immutable)
		dataFolder = fullfile(fileparts(fileparts(mfilename("fullpath"))), "data")
	end

	methods (Test)
		function books (testCase)
			[value, node] = io.deserialize(fullfile(testCase.dataFolder, "books.xml"));
			txt = io.serialize(node, Format="xml");
			[value2, node2] = io.deserialize(txt, Format="xml");
			txt = io.serialize(value, Format="xml", RootName=node.name);
			value3 = io.deserialize(txt, Format="xml");
			testCase.verifyEqual(value, value2);
			testCase.verifyEqual(value, value3);
			testCase.verifyEqual(node, node2);
		end

		function glossaryXml (testCase)
			S = io.deserialize(fullfile(testCase.dataFolder, "glossary.xml"));
			txt = io.serialize(S, Format="xml");
			S2 = io.deserialize(txt, Format="xml");
			testCase.verifyEqual(S, S2);
		end

		function glossaryJson (testCase)
			S = io.deserialize(fullfile(testCase.dataFolder, "glossary.json"));
			txt = io.serialize(S, Format="json");
			S2 = io.deserialize(txt, Format="json");
			testCase.verifyEqual(S, S2);
		end

		function dcm (testCase)
			if ~isempty(which('ni.dcm.Model'))
				M = ni.dcm.Model(name="Modellomio",regions=["Region1","Region2","Region3"],conditions=["faccio","provo","imito"],remap=["faccio1","faccio";"faccio2","faccio"]);
				connect(M, "Region3", "Region2");
				connect(M, "Region1", "Region2");
				drive(M, "faccio", "Region3");
				modulate(M, M.region(1), M.connection(2));
				modulate(M, "faccio", M.connection(1));

				str = jsonencode(M);
				M2 = io.jsondecode(str, 'ni.dcm.Model');
				testCase.verifyEqual(M, M2);

				str = writestruct(M);
				M2 = io.readstruct(str, 'ni.dcm.Model', FileType='xml');
				testCase.verifyEqual(M, M2);
			end
		end

		function customclass (testCase)
			obj = test.sertest;
			str = jsonencode(obj);
			obj2 = io.jsondecode(str, 'test.sertest');
			testCase.verifyEqual(obj, obj2);

			str = io.serialize(obj, Format="xml");
			obj2 = io.deserialize(str, 'test.sertest', Format="xml");
			testCase.verifyEqual(obj, obj2);
		end
	end
end