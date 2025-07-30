function data = load (fileName)
	data = io.xml.decode(fileread(fileName, Encoding="UTF-8"));
end
