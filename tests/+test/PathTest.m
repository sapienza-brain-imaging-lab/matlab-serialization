classdef PathTest < matlab.unittest.TestCase
	methods (Test)
		function absolutePaths (testCase)
			root = fullfile(tempdir, "a", "b");
			testCase.verifyEqual(io.abspath(["c", "../c", "./c/../d", "."], root), ...
				[fullfile(root, "c"), fullfile(tempdir, "a", "c"), fullfile(root, "d"), root]);
			testCase.verifyEqual(io.abspath([root, "${TAG}/c", "https://example.com/c"], pwd), ...
				[root, "${TAG}/c", "https://example.com/c"]);
		end

		function relativePaths (testCase)
			root = fullfile(tempdir, "a", "b");
			testCase.verifyEqual(io.relpath(fullfile(tempdir, "a", ["b", "c", fullfile("b", "c")]), root), ...
				["", fullfile("..", "c"), "c"]);
			testCase.verifyEqual(io.relpath("https://example.com/c", root), "https://example.com/c");
		end
	end
end
