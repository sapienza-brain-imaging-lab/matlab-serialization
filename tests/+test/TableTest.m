classdef TableTest < matlab.unittest.TestCase
	methods (Test)
		function tsvFiles (testCase)
			testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
			data = table([pi; NaN], ["a"; missing], VariableNames=["number", "a name"]);
			writetsv(data, "data.tsv", missingData="n/a");
			testCase.verifySubstring(fileread("data.tsv"), "n/a");
			testCase.verifyEqual(readtsv("data.tsv", missingData="n/a"), data, AbsTol=1e-14);
		end

		function codesStayText (testCase)
			testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
			data = table(["01"; "02"], VariableNames="code");
			writetsv(data, "data.tsv");
			testCase.verifyEqual(readtsv("data.tsv", convertNumbers=false), data);
		end

		function tablesWithDifferentColumns (testCase)
			data = io.tablecat(table(1, VariableNames="a"), table("x", VariableNames="b"));
			testCase.verifyEqual(data, table([1; NaN], [missing; "x"], VariableNames=["a", "b"]));
		end
	end
end
