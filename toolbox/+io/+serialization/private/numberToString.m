function str = numberToString (number)
	% The shortest text that gives back the same number

	if ~isfloat(number) || ~isreal(number)
		str = string(number);
		return
	end

	if isa(number, "single")
		formats = ["%.6g", "%.9g"];
	else
		formats = ["%.15g", "%.17g"];
	end
	str = reshape(compose(formats(1), full(number(:))), size(number));
	wrong = cast(double(str), "like", number) ~= number & ~isnan(number);
	str(wrong) = compose(formats(2), full(number(wrong)));
end
