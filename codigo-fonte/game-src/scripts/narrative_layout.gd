extends RefCounted
static func lines(value: String,font: Font,size: int,width: float) -> Array[String]:
	var result: Array[String]=[]
	var line=""
	for word in value.split(" "):
		var candidate=word if line.is_empty() else line+" "+word
		if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			result.append(line)
			line=word
		else: line=candidate
	if not line.is_empty(): result.append(line)
	return result
