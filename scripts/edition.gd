class_name Edition
## Which version of the game this is, so that two different ones do not try to play together. It is a fingerprint of
## the scripts and scenes: a build and the project it was made from have the same one.

const STAMP := "application/config/stamp"  # written into a build by tools/stamp.gd, with its number in front

static var _mine := ""


## "11:3f2a..."; the number is 0 when you run the project itself.
static func mine() -> String:
	if _mine == "":
		_mine = ProjectSettings.get_setting(STAMP, "") if ProjectSettings.has_setting(STAMP) else "0:" + fingerprint()
	return _mine


static func fingerprint() -> String:
	var all := PackedStringArray()
	for folder in ["res://scripts/", "res://scenes/"]:
		var names := DirAccess.get_files_at(folder)
		names.sort()
		for name in names:
			if name.ends_with(".gd") or name.ends_with(".tscn"):
				all.append(name + FileAccess.get_file_as_string(folder + name).replace("\r", "").md5_text())
	return "".join(all).md5_text()


static func same(theirs: String) -> bool:
	return theirs.get_slice(":", 1) == mine().get_slice(":", 1)


## What to tell somebody whose friend has another version. A friend who says nothing is from before there was a check.
static func news(theirs: String) -> String:
	var ours := int(mine().get_slice(":", 0))
	var other := int(theirs.get_slice(":", 0))
	if theirs == "" or ours > 0 and other > 0 and other < ours:
		return "Your friend has an older version."
	if ours > 0 and other > ours:
		return "Your friend has a newer version."
	return "You two have different versions."
