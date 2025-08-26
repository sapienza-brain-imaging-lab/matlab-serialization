classdef (HandleCompatible) ValueEncodingOptions
	properties (Access = public)
		Array(1,1)					logical = false
		ArrayItemName(1,1)			string {mustBeValidVariableName} = "Item"
		SerializationMode(1,1)		string {mustBeMember(SerializationMode, ["node","attribute","value"])} = "node"
		Optional(1,1)				logical = false
	end
end