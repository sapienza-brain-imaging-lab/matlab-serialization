classdef Dictionary < handle
	properties (Access = private)
		classDictionary = configureDictionary("string", "io.serialization.Class")
		encoders
		decoders
	end

	properties (Access = private, Constant)
		instance = io.serialization.Dictionary
	end

	methods (Access = private)
		function this = Dictionary
		end
	end

	methods (Static, Access = ?io.serializer)
		function reset
			this = io.serialization.Dictionary.instance;
			this.classDictionary = configureDictionary("string", "io.serialization.Class");
			this.encoders(:) = [];
			this.decoders(:) = [];
		end

		function encoder = getEncoder (format)
			arguments
				format(1,1)		string
			end

			this = io.serialization.Dictionary.instance;
			if isempty(this.encoders)
				P = meta.package.fromName('io.serialization');
				C = P.ClassList;
				C = C(arrayfun(@(x)any(strcmp({x.SuperclassList.Name}, 'io.serialization.Encoder')), C));
				this.encoders = arrayfun(@(x)feval(x.Name), C, 'UniformOutput', false);
				this.encoders = cat(2, this.encoders{:});
			end
			if isempty(this.encoders)
				error('Unknown serialization format "%s".', format);				
			end
			encoder = this.encoders(string([this.encoders.Format]) == format);
			if isempty(encoder)
				error('Unknown serialization format "%s".', format);
			end
		end

		function decoder = getDecoder (format)
			arguments
				format(1,1)		string
			end

			this = io.serialization.Dictionary.instance;
			if isempty(this.decoders)
				P = meta.package.fromName('io.serialization');
				C = P.ClassList;
				C = C(arrayfun(@(x)any(strcmp({x.SuperclassList.Name}, 'io.serialization.Decoder')), C));
				this.decoders = arrayfun(@(x)feval(x.Name), C, 'UniformOutput', false);
				this.decoders = cat(2, this.decoders{:});
			end
			if isempty(this.decoders)
				error('Unknown serialization format "%s".', format);				
			end
			decoder = this.decoders(string([this.decoders.Format]) == format);
			if isempty(decoder)
				error('Unknown serialization format "%s".', format);
			end
		end
	end

	methods (Static, Access = {?io.serialization.Encoder, ?io.serialization.Decoder})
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