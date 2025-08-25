classdef TreeNodeTest < matlab.unittest.TestCase
	methods (Test)
		function books (testCase)
			[value, node] = io.serializer.decode(fullfile(fileparts(mfilename("fullpath")), "books.xml"));
			txt = io.serializer.encode(node, Format="xml");
			[value2, node2] = io.serializer.decode(txt, Format="xml");
			txt = io.serializer.encode(value, Format="xml", RootName=node.name);
			value3 = io.serializer.decode(txt, Format="xml");
			testCase.verifyEqual(value, value2);
			testCase.verifyEqual(value, value3);
			testCase.verifyEqual(node, node2);
		end

		function glossaryXml (testCase)
			S = io.serializer.decode(fullfile(fileparts(mfilename("fullpath")), "glossary.xml"));
			txt = io.serializer.encode(S, Format="xml");
			S2 = io.serializer.decode(txt, Format="xml");
			testCase.verifyEqual(S, S2);
		end

		function glossaryJson (testCase)
			S = io.serializer.decode(fullfile(fileparts(mfilename("fullpath")), "glossary.json"));
			txt = io.serializer.encode(S, Format="json");
			S2 = io.serializer.decode(txt, Format="json");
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
	end
end