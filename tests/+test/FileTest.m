classdef FileTest < matlab.unittest.TestCase
	properties
		folder	string
	end

	methods (TestMethodSetup)
		function createFiles (testCase)
			fixture = testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
			testCase.folder = string(fixture.Folder);
			io.mkdir("data/sub");
			writelines("a", "data/a.txt");
			writelines("b", "data/sub/b.txt");
		end
	end

	methods (Test)
		function severalFilesTogether (testCase)
			names = fullfile(testCase.folder, "data", ["a.txt", fullfile("sub", "b.txt")]);
			file = setAbsolutePath(io.file(["x", "y"]), names);
			testCase.verifyEqual([file.fullName], names);

			file = setReferencePath(file, fullfile(testCase.folder, "data"));
			testCase.verifyEqual([file.relativePath], [".", "sub"]);

			file = setRelativePath(io.file(["x", "y"]), ["data/a.txt", "data/sub/b.txt"]);
			testCase.verifyEqual([file.fileName], ["a.txt", "b.txt"]);
			testCase.verifyTrue(all(isfile(file)));
		end

		function filesMoveWithTheirFolder (testCase)
			writelines(jsonencode(io.file("data/a.txt"), ReferenceFolder=testCase.folder), "file.json");
			mkdir moved
			movefile("data", "moved");
			movefile("file.json", "moved");
			file = io.jsondecode(fullfile("moved", "file.json"), "io.file");
			testCase.verifyTrue(isfile(file));
		end

		function relativeNamesAreSavedFromTheNewFolder (testCase)
			for name = ["data/a.txt", "data/sub/b.txt"]
				jsonencode(io.file(name), "data/file.json");
				xmlencode(io.file(name), "data/file.xml");
				movefile("data", "moved");
				testCase.verifyTrue(isfile(io.jsondecode("moved/file.json", "io.file")));
				testCase.verifyTrue(isfile(xmldecode("moved/file.xml", "io.file")));
				movefile("moved", "data");
			end
		end

		function tagsReplaceFolders (testCase)
			tag = "SERIALIZATION_TOOLBOX_TEST";
			testCase.addTeardown(@() io.dirtags.remove(tag));
			io.dirtags.set(tag, testCase.folder);
			testCase.verifyEqual(io.dirtags.apply("${" + tag + "}/data"), testCase.folder + "/data");
			testCase.verifyTrue(isfile(io.file("${" + tag + "}/data/a.txt")));
		end
	end
end
