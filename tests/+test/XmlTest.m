classdef XmlTest < matlab.unittest.TestCase
	methods (Test)
		function numbersKeepAllTheirDigits (testCase)
			value = struct(a=pi, b=[1/3, 1e300, -2.5e-9], c_XmlAttribute=0.1 + 0.2, d=[NaN, Inf, -Inf, 1]);
			testCase.verifyEqual(xmldecode(xmlencode(value)), value);
			value = single(pi);
			testCase.verifyEqual(single(xmldecode(xmlencode(value))), value);
			testCase.verifySubstring(xmlencode(struct(a=0.1)), "<a>0.1</a>");
		end

		function matricesAreRefused (testCase)
			testCase.verifyError(@() xmlencode(struct(a=magic(3))), "io:xmlencoder:matrix");
		end

		function emptyStringsAreMissing (testCase)
			value = xmldecode(xmlencode(struct(a="", b=["x", missing, "y"], c=NaT, d_XmlAttribute="")));
			testCase.verifyTrue(ismissing(value.a));
			testCase.verifyEqual(value.b, ["x", missing, "y"]);
			testCase.verifyTrue(ismissing(value.c));
			testCase.verifyTrue(strlength(value.d_XmlAttribute) == 0);
			testCase.verifySubstring(xmlencode(struct(a="")), "<a/>");
		end
	end
end
