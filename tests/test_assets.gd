extends "res://tests/test_case.gd"
## Every third party model, font and sound has a complete row in `ASSETS.md` and its
## licence text beside it (spec 0003 AC-13).

const ASSETS_DIR := "res://assets"
const LIST_PATH := "res://ASSETS.md"
const LICENCE_FILES: Array[String] = ["LICENSE.txt", "OFL.txt"]


## Each file is listed with its maker, link and an allowed licence.
func test_every_file_has_a_row_and_a_licence() -> bool:
	var rows := _rows()
	var files := _files(ASSETS_DIR)
	expect_true(files.size() >= 15, "models, font and sounds found")
	for path in files:
		var name := path.trim_prefix("res://")
		expect_true(rows.has(name), "%s has a row in ASSETS.md" % name)
		if not rows.has(name):
			continue
		var row: PackedStringArray = rows[name]
		expect_true(not row[1].is_empty(), "%s names its maker" % name)
		expect_true(row[2].begins_with("https://"), "%s has a link" % name)
		var allowed: Array[String] = ["CC0 1.0"]
		if name.get_extension() == "ttf":
			allowed.append("OFL 1.1")
		expect_true(row[3] in allowed, "%s has an allowed licence" % name)
		var has_licence_text := LICENCE_FILES.any(
			func(file: String) -> bool:
				return FileAccess.file_exists(path.get_base_dir().path_join(file))
		)
		expect_true(has_licence_text, "%s has the licence text in its folder" % name)
	for name: String in rows:
		expect_true(FileAccess.file_exists("res://" + name), "%s in ASSETS.md exists" % name)
	return true


## The table rows of `ASSETS.md` as cells, by file path.
func _rows() -> Dictionary[String, PackedStringArray]:
	var rows: Dictionary[String, PackedStringArray] = {}
	for line in FileAccess.get_file_as_string(LIST_PATH).split("\n"):
		if not line.begins_with("| `"):
			continue
		var cells := PackedStringArray()
		for cell in line.trim_prefix("|").trim_suffix("|").split("|"):
			cells.append(cell.strip_edges().replace("`", ""))
		rows[cells[0]] = cells
	return rows


func _files(folder: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["glb", "ttf", "ogg", "wav"]:
			files.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		files.append_array(_files(folder.path_join(sub)))
	return files
