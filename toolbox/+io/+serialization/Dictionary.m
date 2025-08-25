classdef Dictionary < handle
	properties (Access = private)
		classDictionary = configureDictionary("string", "io.serialization.Class")
		formatters
	end

	properties (Access = private, Constant)
		instance = io.serialization.Dictionary
	end

	methods (Access = private)
		function this = Dictionary
		end
	end

	methods (Static, Access = {?io.serializer, ?io.serialization.ObjectEncoder})
		function reset
			this = io.serialization.Dictionary.instance;
			this.classDictionary = configureDictionary("string", "io.serialization.Class");
			this.formatters(:) = [];
		end

		function serializer = getFormatter (format)
			arguments
				format(1,1)		string
			end

			this = io.serialization.Dictionary.instance;
			if isempty(this.formatters)
				P = meta.package.fromName('io.serialization');
				C = P.ClassList;
				C = C(arrayfun(@(x)any(strcmp({x.SuperclassList.Name}, 'io.serialization.Formatter')), C));
				this.formatters = arrayfun(@(x)feval(x.Name), C, 'UniformOutput', false);
				this.formatters = cat(2, this.formatters{:});
			end
			if isempty(this.formatters)
				error('io:serialization:unknownformat', 'Unknown serialization format "%s".', format);				
			end
			serializer = this.formatters([this.formatters.Format] == format);
			if isempty(serializer)
				error('io:serialization:unknownformat', 'Unknown serialization format "%s".', format);
			end
		end

		function [classInfo, classTree] = getClass (className)
			arguments
				className(1,:)	string
			end

			this = io.serialization.Dictionary.instance;
			classInfo = getClassInfo(this, className);

			classTree = io.serialization.Class.empty;
			if ~isempty(classInfo)
				for i=1:length(classInfo.ClassTree)
					classTree(i) = getClassInfo(this, classInfo.ClassTree(i));
				end
			end
		end
	end

	methods (Access = private)
		function s = getClassInfo (this, className)
			if isKey(this.classDictionary, className)
				s = this.classDictionary(className);
			else
				s = io.serialization.Class(className);
				if ~isempty(s)
					if s.Customized
						io.serializer.customizeSerialization(s);
					end
					this.classDictionary(className) = s;
				end
			end
		end
	end
end