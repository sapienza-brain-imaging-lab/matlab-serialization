classdef TimeTest < matlab.unittest.TestCase
	methods (Test)
		function fractionsOfSecondAreKept (testCase)
			value = test.Times;
			value.Date = [datetime(2020,1,2,3,4,5.678), datetime(2021,2,3)];
			value.Duration = [seconds(1.5), hours(30)];
			verifyRoundTrip(testCase, value);
		end

		function wholeSecondsKeepTheirFormat (testCase)
			value = test.Times;
			value.Date = datetime(2020,1,2,3,4,5);
			value.Duration = seconds(90);
			verifyRoundTrip(testCase, value);
			testCase.verifySubstring(jsonencode(value), string(value.Date));
		end
	end

	methods
		function verifyRoundTrip (testCase, value)
			for copy = [io.jsondecode(jsonencode(value), "test.Times"), xmldecode(xmlencode(value), "test.Times")]
				testCase.verifyLessThan(abs(copy.Date - value.Date), milliseconds(1e-3));
				testCase.verifyLessThan(abs(copy.Duration - value.Duration), milliseconds(1e-3));
			end
		end
	end
end
