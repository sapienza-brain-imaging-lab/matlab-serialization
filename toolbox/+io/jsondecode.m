function value = jsondecode (text, className, options)
    % JSONDECODE Function to decode a JSON string into a specified class
    %
    % Input Arguments:
    %     text - JSON string to be decoded
    %     className - optional class name to decode into (default is missing)
    %     options - decoding options for the JSON decoder
    %
    % Output Arguments:
    %     value - decoded value from the JSON string

    arguments
        text(1,1)            string
        className(1,1)      string = string(missing)
        options.?io.serialization.JsonDecodingOptions
	end

    % Create a JsonDecodingOptions object from the options
    options = namedargs2cell(options);
    options = io.serialization.JsonDecodingOptions(options{:});

	% Decode the JSON string using the specified options
    decoder = io.serialization.JsonDecoder.decode(text, options);
   
	% Retrieve the value from the decoder for the specified class
    value = getValue(decoder, className);
end
