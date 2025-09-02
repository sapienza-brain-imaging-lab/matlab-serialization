classdef sertest < mixin.serializable
	properties (Access = private, Constant)
		customizeEncoding = @myCustomizer
	end

	properties
		A(1,1)	string = "A"
		B(1,1)	double = 13
		C(1,1)	uint8 = 1
		D(1,1)	string = "BBB"
	end

	methods
		function obj = sertest()
			disp('Constructed')
		end
	end

	methods (Access = protected)
		function encodeObject (this, encoder)
			disp('Encoding object');
			encodeObject@mixin.serializable(this, encoder);
		end
	end

	methods (Access = protected, Static)
		function decodedObj = constructObject(decoder)
			disp('Constructing object');
			decodedObj = constructObject@mixin.serializable(decoder);
		end
	end

	methods (Access = protected)
		function this = decodeObject(this, decoder)
			disp('Decoding object');
			this = decodeObject@mixin.serializable(this, decoder);
		end
	end
end

function myCustomizer (classInfo)
	disp('Customizing encoding');
	disp(classInfo);
end