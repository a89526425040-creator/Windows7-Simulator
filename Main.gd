extends Control

const TASKBAR_H := 48.0
var desktop: Control
var taskbar: Panel
var start_menu: Panel
var windows: Array[Control] = []
var window_count := 0
var clock_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_desktop()
	_build_taskbar()
	_build_start_menu()
	_open_window("Welcome Center", "welcome")
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_update_clock)
	add_child(timer)
	timer.start()
	_update_clock()

func _build_desktop() -> void:
	desktop = Control.new()
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0878b9")
	desktop.add_child(bg)
	var glow := ColorRect.new()
	glow.position = Vector2(0, 0)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.set_color(0, Color("#126ca8"))
	grad.add_point(0.55, Color("#3d9acb"))
	grad.set_color(1, Color("#082f69"))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# A layered blue backdrop keeps the project self-contained; wallpaper can be replaced later.
	var lower := ColorRect.new()
	lower.anchor_top = 0.55
	lower.anchor_right = 1.0
	lower.anchor_bottom = 1.0
	lower.color = Color("#064477")
	lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop.add_child(lower)
	var title := Label.new()
	title.text = "Windows 7"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1, 1, 1, 0.72))
	title.position = Vector2(28, 24)
	desktop.add_child(title)
	_add_desktop_icon("Computer", "computer", Vector2(28, 100))
	_add_desktop_icon("Recycle Bin", "recycle", Vector2(28, 190))
	_add_desktop_icon("Control Panel", "control", Vector2(28, 280))
	_add_desktop_icon("Notepad", "notepad", Vector2(28, 370))

func _add_desktop_icon(caption: String, kind: String, pos: Vector2) -> void:
	var holder := VBoxContainer.new()
	holder.position = pos
	holder.custom_minimum_size = Vector2(84, 76)
	holder.add_theme_constant_override("separation", 3)
	desktop.add_child(holder)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(54, 48)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.text = _icon_text(kind)
	btn.add_theme_font_size_override("font_size", 25)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _flat_style(Color(0.08, 0.28, 0.48, 0.35), 8, Color(0.55, 0.8, 1, 0.45)))
	btn.add_theme_stylebox_override("hover", _flat_style(Color(0.2, 0.55, 0.82, 0.65), 8, Color(0.8, 0.94, 1, 0.9)))
	holder.add_child(btn)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_font_size_override("font_size", 12)
	holder.add_child(label)
	btn.pressed.connect(func(): _launch_kind(kind))

func _build_taskbar() -> void:
	taskbar = Panel.new()
	taskbar.anchor_top = 1.0
	taskbar.anchor_right = 1.0
	taskbar.anchor_bottom = 1.0
	taskbar.offset_top = -TASKBAR_H
	taskbar.add_theme_stylebox_override("panel", _flat_style(Color(0.035, 0.12, 0.22, 0.88), 0, Color(0.48, 0.76, 0.95, 0.8)))
	add_child(taskbar)
	var start := Button.new()
	start.text = "⊞"
	start.position = Vector2(8, 3)
	start.size = Vector2(58, 42)
	start.add_theme_font_size_override("font_size", 30)
	start.add_theme_color_override("font_color", Color.WHITE)
	start.add_theme_stylebox_override("normal", _flat_style(Color(0.12, 0.42, 0.66, 0.55), 20, Color(0.65, 0.9, 1, 0.8)))
	start.add_theme_stylebox_override("hover", _flat_style(Color(0.25, 0.65, 0.88, 0.9), 20, Color.WHITE))
	taskbar.add_child(start)
	start.pressed.connect(_toggle_start_menu)
	clock_label = Label.new()
	clock_label.anchor_left = 1.0
	clock_label.anchor_right = 1.0
	clock_label.offset_left = -92
	clock_label.offset_right = -12
	clock_label.offset_top = 7
	clock_label.offset_bottom = 40
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.add_theme_color_override("font_color", Color.WHITE)
	clock_label.add_theme_font_size_override("font_size", 13)
	taskbar.add_child(clock_label)

func _build_start_menu() -> void:
	start_menu = Panel.new()
	start_menu.position = Vector2(8, -430)
	start_menu.size = Vector2(370, 420)
	start_menu.visible = false
	start_menu.add_theme_stylebox_override("panel", _flat_style(Color("#e8f1f8"), 10, Color("#6a9dc2"), 2))
	add_child(start_menu)
	var heading := Label.new()
	heading.text = "Windows 7"
	heading.position = Vector2(18, 12)
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("#23435e"))
	start_menu.add_child(heading)
	var apps := [
		["Getting Started", "welcome"], ["Computer", "computer"], ["Control Panel", "control"],
		["Notepad", "notepad"], ["Calculator", "calculator"], ["Paint", "paint"],
		["Command Prompt", "terminal"], ["File Explorer", "explorer"]
	]
	for i in range(apps.size()):
		var b := Button.new()
		b.text = "   " + apps[i][0]
		b.position = Vector2(16, 54 + i * 40)
		b.size = Vector2(335, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Color("#20364a"))
		b.add_theme_stylebox_override("normal", _flat_style(Color(1, 1, 1, 0.0), 5))
		b.add_theme_stylebox_override("hover", _flat_style(Color("#c5e3f7"), 5, Color("#82b9df")))
		start_menu.add_child(b)
		var kind: String = apps[i][1]
		b.pressed.connect(func(): start_menu.hide(); _launch_kind(kind))
	var power := Button.new()
	power.text = "Shut down"
	power.position = Vector2(225, 370)
	power.size = Vector2(125, 34)
	start_menu.add_child(power)
	power.pressed.connect(func(): _show_message("Shut Down", "It is now safe to turn off your computer."))

func _toggle_start_menu() -> void:
	start_menu.visible = not start_menu.visible
	if start_menu.visible:
		start_menu.position = Vector2(8, size.y - TASKBAR_H - start_menu.size.y)

func _launch_kind(kind: String) -> void:
	match kind:
		"computer", "explorer": _open_window("Computer", "computer")
		"recycle": _open_window("Recycle Bin", "recycle")
		"control": _open_window("Control Panel", "control")
		"notepad": _open_window("Untitled - Notepad", "notepad")
		"calculator": _open_window("Calculator", "calculator")
		"paint": _open_window("Paint", "paint")
		"terminal": _open_window("Command Prompt", "terminal")
		_: _open_window("Welcome Center", "welcome")
	start_menu.hide()

func _open_window(title_text: String, kind: String) -> void:
	window_count += 1
	var win := Panel.new()
	win.name = "Window" + str(window_count)
	win.position = Vector2(180 + (window_count * 28) % 260, 80 + (window_count * 24) % 150)
	win.size = Vector2(650, 430)
	win.add_theme_stylebox_override("panel", _flat_style(Color("#edf3f8"), 8, Color("#4e91bd"), 2))
	desktop.add_child(win)
	windows.append(win)
	var header := Panel.new()
	header.position = Vector2(3, 3)
	header.size = Vector2(644, 38)
	header.add_theme_stylebox_override("panel", _flat_style(Color("#c9e5f7"), 7, Color("#8ab8d5")))
	win.add_child(header)
	var title := Label.new()
	title.text = title_text
	title.position = Vector2(12, 4)
	title.size = Vector2(500, 30)
	title.add_theme_color_override("font_color", Color("#18364c"))
	title.add_theme_font_size_override("font_size", 15)
	header.add_child(title)
	var close := Button.new()
	close.text = "×"
	close.position = Vector2(605, 1)
	close.size = Vector2(34, 30)
	close.add_theme_font_size_override("font_size", 21)
	close.add_theme_color_override("font_color", Color.WHITE)
	close.add_theme_stylebox_override("normal", _flat_style(Color("#b83b35"), 5))
	close.add_theme_stylebox_override("hover", _flat_style(Color("#e04b42"), 5))
	header.add_child(close)
	close.pressed.connect(func(): win.queue_free(); windows.erase(win))
	var body := Control.new()
	body.position = Vector2(12, 52)
	body.size = Vector2(626, 365)
	win.add_child(body)
	_build_window_content(body, kind)
	win.gui_input.connect(func(event): 
		if event is InputEventMouseButton and event.pressed:
			win.move_to_front()
	)

func _build_window_content(body: Control, kind: String) -> void:
	match kind:
		"welcome":
			_add_heading(body, "Welcome to Windows 7", "A new, simpler way to use your PC.")
			_add_info(body, "This is the first playable desktop build. Open the Start menu to explore the included apps.")
		"computer":
			_add_heading(body, "Computer", "Hard Disk Drives")
			_add_drive(body, "Local Disk (C:)", 85, 100)
			_add_drive(body, "Data (D:)", 85, 170)
		"recycle":
			_add_heading(body, "Recycle Bin", "The Recycle Bin is empty.")
		"control":
			_add_heading(body, "Control Panel", "Adjust your computer's settings")
			_add_app_button(body, "Personalization", "Change desktop appearance", func(): _show_message("Personalization", "Theme and wallpaper settings will be added next."))
			_add_app_button(body, "System and Security", "Review your computer status", func(): _show_message("System", "Windows 7 Simulator\nMemory: simulated\nSystem type: 64-bit"))
			_add_app_button(body, "User Accounts", "Manage user accounts", func(): _show_message("User Accounts", "Local game profile"))
		"notepad":
			var edit := TextEdit.new()
			edit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			edit.placeholder_text = "Type here..."
			edit.add_theme_color_override("font_color", Color("#222222"))
			edit.add_theme_color_override("font_placeholder_color", Color("#888888"))
			body.add_child(edit)
		"calculator":
			_build_calculator(body)
		"paint":
			_add_heading(body, "Paint", "Paint canvas (basic prototype)")
			var canvas := ColorRect.new()
			canvas.position = Vector2(8, 65)
			canvas.size = Vector2(580, 260)
			canvas.color = Color.WHITE
			body.add_child(canvas)
		"terminal":
			var terminal := TextEdit.new()
			terminal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			terminal.text = "Microsoft Windows [Version 6.1.7601]\n(c) Microsoft Corporation. All rights reserved.\n\nC:\\Users\\Player>"
			terminal.add_theme_color_override("font_color", Color("#a8f0a8"))
			terminal.add_theme_color_override("background_color", Color.BLACK)
			body.add_child(terminal)

func _add_heading(parent: Control, heading: String, sub: String) -> void:
	var h := Label.new()
	h.text = heading
	h.position = Vector2(8, 4)
	h.add_theme_font_size_override("font_size", 25)
	h.add_theme_color_override("font_color", Color("#244c68"))
	parent.add_child(h)
	var s := Label.new()
	s.text = sub
	s.position = Vector2(10, 42)
	s.add_theme_color_override("font_color", Color("#40596b"))
	parent.add_child(s)

func _add_info(parent: Control, message: String) -> void:
	var l := Label.new()
	l.text = message
	l.position = Vector2(10, 105)
	l.size = Vector2(580, 90)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color("#263b4b"))
	parent.add_child(l)

func _add_drive(parent: Control, drive_name: String, x: float, y: float) -> void:
	var b := Button.new()
	b.text = "▰   " + drive_name + "\n       64.0 GB free of 100 GB"
	b.position = Vector2(x, y)
	b.size = Vector2(430, 58)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", Color("#233b4d"))
	b.add_theme_stylebox_override("normal", _flat_style(Color("#f7fbff"), 5, Color("#a8c5d8")))
	b.add_theme_stylebox_override("hover", _flat_style(Color("#d8efff"), 5, Color("#77b2d8")))
	parent.add_child(b)

func _add_app_button(parent: Control, heading: String, detail: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = heading + " — " + detail
	b.position = Vector2(10, 78 + parent.get_child_count() * 48)
	b.size = Vector2(570, 40)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", Color("#23445c"))
	parent.add_child(b)
	b.pressed.connect(callback)

func _build_calculator(parent: Control) -> void:
	var display := LineEdit.new()
	display.position = Vector2(12, 12)
	display.size = Vector2(280, 44)
	display.text = "0"
	display.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	display.add_theme_color_override("font_color", Color("#222222"))
	parent.add_child(display)
	var keys := ["7","8","9","÷","4","5","6","×","1","2","3","−","0",".","C","+","="]
	for i in range(keys.size()):
		var b := Button.new()
		b.text = keys[i]
		b.position = Vector2(12 + (i % 4) * 70, 70 + int(i / 4) * 58)
		b.size = Vector2(62, 50)
		parent.add_child(b)
		b.pressed.connect(func(): _calculator_key(display, keys[i]))

func _calculator_key(display: LineEdit, key: String) -> void:
	if key == "C":
		display.text = "0"
	elif key == "=":
		display.text = "Calculator: use +, -, *, / in the next update"
	else:
		if display.text == "0": display.text = key
		else: display.text += key

func _show_message(title_text: String, message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = message
	add_child(dialog)
	dialog.confirmed.connect(func(): dialog.queue_free())
	dialog.popup_centered()

func _update_clock() -> void:
	if is_instance_valid(clock_label):
		clock_label.text = Time.get_time_string_from_system() + "\n" + Time.get_date_string_from_system()

func _icon_text(kind: String) -> String:
	match kind:
		"computer": return "▣"
		"recycle": return "♲"
		"control": return "⚙"
		"notepad": return "▤"
	return "▣"

func _flat_style(color: Color, radius: int = 0, border: Color = Color.TRANSPARENT, border_size: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = border
	style.border_width_left = border_size if border != Color.TRANSPARENT else 0
	style.border_width_right = border_size if border != Color.TRANSPARENT else 0
	style.border_width_top = border_size if border != Color.TRANSPARENT else 0
	style.border_width_bottom = border_size if border != Color.TRANSPARENT else 0
	return style
