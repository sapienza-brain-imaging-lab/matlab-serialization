function str = timeToString (time)
	% Text that gives back the same date or duration, with its fractions of a second

	if isdatetime(time)
		if any(mod(second(time(:)), 1) > 0)
			time.Format = "uuuu-MM-dd HH:mm:ss.SSSSSSSSS";
		end
	elseif any(mod(seconds(time(:)), 1) > 0)
		time.Format = "hh:mm:ss.SSSSSSSSS";
	else
		time.Format = "hh:mm:ss";
	end
	str = string(time);
end
