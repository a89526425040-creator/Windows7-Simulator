extends Control

const TASKBAR_H := 48.0
var desktop: Control
var taskbar: Panel
var taskbar_apps: HBoxContainer
var start_menu: Panel
var windows: Array[Control] = []
var window_count := 0
var clock_label: Label
var dragging_window: Control
var drag_offset := Vector2.ZERO
var browser_page: Control
var browser_search: LineEdit
var browser_signed_in := ""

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

func _input(event: InputEvent) -> void:
	if dragging_window == null or not is_instance_valid(dragging_window):
		return
	if event is InputEventMouseMotion:
		dragging_window.position = get_global_mouse_position() - drag_offset
		dragging_window.position.x = clampf(dragging_window.position.x, 0.0, maxf(0.0, size.x - 180.0))
		dragging_window.position.y = clampf(dragging_window.position.y, 0.0, maxf(0.0, size.y - TASKBAR_H - 42.0))
	elif event is InputEventMouseButton and not event.pressed:
		dragging_window = null

func _build_desktop() -> void:
	desktop = Control.new()
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0878b9")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop.add_child(bg)
	var glow := ColorRect.new()
	glow.anchor_top = 0.48
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	glow.color = Color("#07518a")
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop.add_child(glow)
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
	_add_desktop_icon("Internet", "internet", Vector2(28, 460))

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
	taskbar.add_theme_stylebox_override("panel", _flat_style(Color(0.035, 0.12, 0.22, 0.9), 0, Color(0.48, 0.76, 0.95, 0.8)))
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
	taskbar_apps = HBoxContainer.new()
	taskbar_apps.position = Vector2(76, 5)
	taskbar_apps.size = Vector2(850, 38)
	taskbar_apps.add_theme_constant_override("separation", 5)
	taskbar.add_child(taskbar_apps)
	clock_label = Label.new()
	clock_label.anchor_left = 1.0
	clock_label.anchor_right = 1.0
	clock_label.offset_left = -92
	clock_label.offset_right = -12
	clock_label.offset_top = 4
	clock_label.offset_bottom = 44
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.add_theme_color_override("font_color", Color.WHITE)
	clock_label.add_theme_font_size_override("font_size", 12)
	taskbar.add_child(clock_label)

func _build_start_menu() -> void:
	start_menu = Panel.new()
	start_menu.size = Vector2(370, 470)
	start_menu.visible = false
	start_menu.z_index = 100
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
		["Command Prompt", "terminal"], ["File Explorer", "explorer"], ["Internet Explorer", "internet"]
	]
	for i in range(apps.size()):
		var app_name: String = apps[i][0]
		var kind: String = apps[i][1]
		var b := Button.new()
		b.text = "   " + app_name
		b.position = Vector2(16, 54 + i * 40)
		b.size = Vector2(335, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Color("#20364a"))
		b.add_theme_stylebox_override("normal", _flat_style(Color(1, 1, 1, 0.0), 5))
		b.add_theme_stylebox_override("hover", _flat_style(Color("#c5e3f7"), 5, Color("#82b9df")))
		start_menu.add_child(b)
		b.pressed.connect(func(): start_menu.hide(); _launch_kind(kind))
	var power := Button.new()
	power.text = "Shut down"
	power.position = Vector2(225, 420)
	power.size = Vector2(125, 34)
	start_menu.add_child(power)
	power.pressed.connect(func(): _show_message("Shut Down", "This is a simulation. Your computer has not been shut down."))

func _toggle_start_menu() -> void:
	start_menu.visible = not start_menu.visible
	if start_menu.visible:
		start_menu.position = Vector2(8, size.y - TASKBAR_H - start_menu.size.y)
		start_menu.move_to_front()

func _launch_kind(kind: String) -> void:
	match kind:
		"computer", "explorer": _open_window("Computer", "computer")
		"recycle": _open_window("Recycle Bin", "recycle")
		"control": _open_window("Control Panel", "control")
		"notepad": _open_window("Untitled - Notepad", "notepad")
		"calculator": _open_window("Calculator", "calculator")
		"paint": _open_window("Paint", "paint")
		"terminal": _open_window("Command Prompt", "terminal")
		"internet": _open_window("Internet Explorer", "internet")
		_: _open_window("Welcome Center", "welcome")
	start_menu.hide()

func _open_window(title_text: String, kind: String) -> void:
	window_count += 1
	var win := Panel.new()
	win.name = "Window" + str(window_count)
	win.position = Vector2(180 + (window_count * 28) % 260, 70 + (window_count * 24) % 150)
	win.size = Vector2(650, 430)
	win.z_index = window_count
	win.add_theme_stylebox_override("panel", _flat_style(Color("#eaf3fa"), 8, Color("#4e91bd"), 2))
	desktop.add_child(win)
	windows.append(win)
	win.set_meta("normal_position", win.position)
	win.set_meta("normal_size", win.size)
	win.set_meta("maximized", false)
	var header := Panel.new()
	header.position = Vector2(3, 3)
	header.size = Vector2(644, 38)
	header.add_theme_stylebox_override("panel", _flat_style(Color(0.72, 0.87, 0.96, 0.94), 7, Color("#8ab8d5")))
	win.add_child(header)
	var title := Label.new()
	title.text = title_text
	title.position = Vector2(12, 4)
	title.size = Vector2(450, 30)
	title.add_theme_color_override("font_color", Color("#18364c"))
	title.add_theme_font_size_override("font_size", 15)
	header.add_child(title)
	var minimize := Button.new()
	minimize.text = "—"
	minimize.position = Vector2(536, 2)
	minimize.size = Vector2(32, 28)
	header.add_child(minimize)
	minimize.pressed.connect(func(): _minimize_window(win))
	var maximize := Button.new()
	maximize.text = "□"
	maximize.position = Vector2(570, 2)
	maximize.size = Vector2(32, 28)
	header.add_child(maximize)
	maximize.pressed.connect(func(): _toggle_maximize(win))
	var close := Button.new()
	close.text = "×"
	close.position = Vector2(605, 1)
	close.size = Vector2(34, 30)
	close.add_theme_font_size_override("font_size", 21)
	close.add_theme_color_override("font_color", Color.WHITE)
	close.add_theme_stylebox_override("normal", _flat_style(Color("#b83b35"), 5))
	close.add_theme_stylebox_override("hover", _flat_style(Color("#e04b42"), 5))
	header.add_child(close)
	close.pressed.connect(func(): _close_window(win))
	header.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not bool(win.get_meta("maximized")):
				dragging_window = win
				drag_offset = get_global_mouse_position() - win.position
			win.move_to_front()
	)
	win.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			win.move_to_front()
	)
	var body := Control.new()
	body.position = Vector2(12, 52)
	body.size = Vector2(626, 365)
	win.add_child(body)
	_build_window_content(body, kind)
	_add_taskbar_button(win, title_text)

func _add_taskbar_button(win: Control, title_text: String) -> void:
	var b := Button.new()
	b.text = title_text
	b.custom_minimum_size = Vector2(112, 32)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _flat_style(Color(0.12, 0.32, 0.48, 0.8), 4, Color("#6a9fc1")))
	b.add_theme_stylebox_override("hover", _flat_style(Color(0.2, 0.48, 0.68, 0.95), 4, Color.WHITE))
	taskbar_apps.add_child(b)
	b.pressed.connect(func():
		if not is_instance_valid(win):
			return
		if win.visible:
			_minimize_window(win)
		else:
			win.show()
			win.move_to_front()
	)

func _minimize_window(win: Control) -> void:
	win.hide()

func _toggle_maximize(win: Control) -> void:
	if bool(win.get_meta("maximized")):
		win.position = win.get_meta("normal_position")
		win.size = win.get_meta("normal_size")
		win.set_meta("maximized", false)
	else:
		win.set_meta("normal_position", win.position)
		win.set_meta("normal_size", win.size)
		win.position = Vector2.ZERO
		win.size = Vector2(size.x, size.y - TASKBAR_H)
		win.set_meta("maximized", true)
	win.move_to_front()

func _close_window(win: Control) -> void:
	windows.erase(win)
	for child in taskbar_apps.get_children():
		if child is Button and child.text == _window_title(win):
			child.queue_free()
	win.queue_free()

func _window_title(win: Control) -> String:
	for child in win.get_children():
		if child is Panel:
			for item in child.get_children():
				if item is Label:
					return item.text
	return ""

func _build_window_content(body: Control, kind: String) -> void:
	match kind:
		"welcome":
			_add_heading(body, "Welcome to Windows 7", "A new, simpler way to use your PC.")
			_add_info(body, "Explore the desktop, Start menu and built-in applications. This is an interactive desktop simulation, not a real operating system.")
		"computer":
			_add_heading(body, "Computer", "Hard Disk Drives")
			_add_drive(body, "Local Disk (C:)", 85, 100)
			_add_drive(body, "Data (D:)", 85, 170)
		"recycle":
			_add_heading(body, "Recycle Bin", "The Recycle Bin is empty.")
		"control":
			_add_heading(body, "Control Panel", "Adjust your computer's settings")
			_add_app_button(body, "Personalization", "Change desktop appearance", func(): _show_message("Personalization", "Theme and wallpaper settings are planned for the next update."))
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
			_add_heading(body, "Paint", "A simple white drawing area")
			var canvas := ColorRect.new()
			canvas.position = Vector2(8, 65)
			canvas.size = Vector2(580, 260)
			canvas.color = Color.WHITE
			body.add_child(canvas)
			_add_info(body, "Drawing tools are coming in a later update.")
		"internet":
			_build_browser(body)
		"terminal":
			var terminal := TextEdit.new()
			terminal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			terminal.text = "Microsoft Windows [Version 6.1.7601]\n(c) Microsoft Corporation. All rights reserved.\n\nC:\\Users\\Player>"
			terminal.add_theme_color_override("font_color", Color("#a8f0a8"))
			terminal.add_theme_color_override("background_color", Color.BLACK)
			body.add_child(terminal)

func _build_browser(parent: Control) -> void:
	var toolbar := Panel.new()
	toolbar.size = Vector2(610, 48)
	toolbar.add_theme_stylebox_override("panel", _flat_style(Color("#e8edf5"), 4, Color("#cbd5e1")))
	parent.add_child(toolbar)

	var back := Button.new()
	back.text = "←"
	back.position = Vector2(6, 7)
	back.size = Vector2(36, 32)
	toolbar.add_child(back)
	back.pressed.connect(_browser_home)

	var address := LineEdit.new()
	address.position = Vector2(48, 7)
	address.size = Vector2(455, 32)
	address.text = "https://www.google.com"
	address.editable = false
	address.add_theme_color_override("font_color", Color("#334155"))
	toolbar.add_child(address)

	var home := Button.new()
	home.text = "⌂"
	home.position = Vector2(554, 7)
	home.size = Vector2(48, 32)
	toolbar.add_child(home)
	home.pressed.connect(_browser_home)

	browser_page = Panel.new()
	browser_page.position = Vector2(0, 56)
	browser_page.size = Vector2(610, 295)
	browser_page.add_theme_stylebox_override("panel", _flat_style(Color.WHITE, 4, Color("#d6dce5")))
	parent.add_child(browser_page)
	_browser_home()


func _browser_home() -> void:
	if not is_instance_valid(browser_page):
		return
	for child in browser_page.get_children():
		child.queue_free()

	var sign_in := Button.new()
	sign_in.text = "Sign in" if browser_signed_in.is_empty() else browser_signed_in
	sign_in.position = Vector2(490, 12)
	sign_in.size = Vector2(105, 34)
	sign_in.add_theme_color_override("font_color", Color("#ffffff"))
	sign_in.add_theme_stylebox_override("normal", _flat_style(Color("#1a73e8"), 18))
	sign_in.add_theme_stylebox_override("hover", _flat_style(Color("#1765cc"), 18))
	browser_page.add_child(sign_in)
	sign_in.pressed.connect(func(): _browser_auth(false))

	var logo := Label.new()
	logo.text = "Google"
	logo.position = Vector2(20, 54)
	logo.size = Vector2(570, 62)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 48)
	logo.add_theme_color_override("font_color", Color("#4285f4"))
	browser_page.add_child(logo)

	var search := LineEdit.new()
	search.position = Vector2(70, 135)
	search.size = Vector2(470, 42)
	search.placeholder_text = "Search Google or type a URL"
	search.add_theme_color_override("font_color", Color("#202124"))
	search.add_theme_stylebox_override("normal", _flat_style(Color.WHITE, 22, Color("#dfe1e5")))
	search.add_theme_stylebox_override("focus", _flat_style(Color.WHITE, 22, Color("#9aa0a6")))
	browser_page.add_child(search)
	browser_search = search

	var search_button := Button.new()
	search_button.text = "Google Search"
	search_button.position = Vector2(175, 194)
	search_button.size = Vector2(125, 36)
	search_button.add_theme_color_override("font_color", Color("#3c4043"))
	search_button.add_theme_stylebox_override("normal", _flat_style(Color("#f8f9fa"), 5, Color("#f8f9fa")))
	search_button.add_theme_stylebox_override("hover", _flat_style(Color("#f1f3f4"), 5, Color("#dadce0")))
	browser_page.add_child(search_button)
	search_button.pressed.connect(func(): _google_search(search.text))
	search.text_submitted.connect(func(value: String): _google_search(value))

	var lucky := Button.new()
	lucky.text = "I'm Feeling Lucky"
	lucky.position = Vector2(310, 194)
	lucky.size = Vector2(125, 36)
	lucky.add_theme_color_override("font_color", Color("#3c4043"))
	lucky.add_theme_stylebox_override("normal", _flat_style(Color("#f8f9fa"), 5, Color("#f8f9fa")))
	lucky.add_theme_stylebox_override("hover", _flat_style(Color("#f1f3f4"), 5, Color("#dadce0")))
	browser_page.add_child(lucky)
	lucky.pressed.connect(func(): _google_search(search.text))

	var footer := Label.new()
	footer.text = "Google-style desktop demo"
	footer.position = Vector2(12, 263)
	footer.size = Vector2(586, 22)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("#70757a"))
	browser_page.add_child(footer)


func _browser_auth(show_register: bool) -> void:
	if not is_instance_valid(browser_page):
		return
	for child in browser_page.get_children():
		child.queue_free()

	var heading := Label.new()
	heading.text = "Create your account" if show_register else "Sign in"
	heading.position = Vector2(30, 18)
	heading.size = Vector2(550, 34)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color("#202124"))
	browser_page.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "This account belongs only to this simulator."
	subtitle.position = Vector2(30, 54)
	subtitle.size = Vector2(550, 24)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("#5f6368"))
	browser_page.add_child(subtitle)

	var username := LineEdit.new()
	username.position = Vector2(145, 91)
	username.size = Vector2(320, 36)
	username.placeholder_text = "Email or username"
	username.add_theme_color_override("font_color", Color("#202124"))
	browser_page.add_child(username)

	var password := LineEdit.new()
	password.position = Vector2(145, 137)
	password.size = Vector2(320, 36)
	password.placeholder_text = "Password"
	password.secret = true
	password.add_theme_color_override("font_color", Color("#202124"))
	browser_page.add_child(password)

	var confirm := LineEdit.new()
	if show_register:
		confirm.position = Vector2(145, 181)
		confirm.size = Vector2(320, 36)
		confirm.placeholder_text = "Confirm password"
		confirm.secret = true
		confirm.add_theme_color_override("font_color", Color("#202124"))
		browser_page.add_child(confirm)

	var message := Label.new()
	message.position = Vector2(30, 220)
	message.size = Vector2(550, 24)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 11)
	message.add_theme_color_override("font_color", Color("#d93025"))
	browser_page.add_child(message)

	var action := Button.new()
	action.text = "Create account" if show_register else "Next"
	action.position = Vector2(335, 250)
	action.size = Vector2(130, 34)
	action.add_theme_color_override("font_color", Color.WHITE)
	action.add_theme_stylebox_override("normal", _flat_style(Color("#1a73e8"), 5))
	browser_page.add_child(action)
	if show_register:
		action.pressed.connect(func(): _browser_register(username.text, password.text, confirm.text, message))
	else:
		action.pressed.connect(func(): _browser_login(username.text, password.text, message))

	var switch := Button.new()
	switch.text = "I already have an account" if show_register else "Create account"
	switch.position = Vector2(145, 250)
	switch.size = Vector2(180, 34)
	switch.add_theme_color_override("font_color", Color("#1a73e8"))
	switch.add_theme_stylebox_override("normal", _flat_style(Color.WHITE, 5))
	browser_page.add_child(switch)
	switch.pressed.connect(func(): _browser_auth(not show_register))


func _browser_register(username: String, password: String, confirmation: String, message: Label) -> void:
	var user := username.strip_edges().to_lower()
	if user.length() < 3 or password.length() < 6:
		message.text = "Use a username (3+ characters) and password (6+ characters)."
		return
	if password != confirmation:
		message.text = "Passwords do not match."
		return
	var accounts := ConfigFile.new()
	var path := "user://google_demo_accounts.cfg"
	var load_result := accounts.load(path)
	if load_result != OK and load_result != ERR_FILE_NOT_FOUND:
		message.text = "Could not open the local account file."
		return
	if accounts.has_section_key("accounts", user):
		message.text = "This username is already registered."
		return
	accounts.set_value("accounts", user, password.sha256_text())
	var save_result := accounts.save(path)
	if save_result != OK:
		message.text = "Could not save your account."
		return
	browser_signed_in = user
	_browser_home()


func _browser_login(username: String, password: String, message: Label) -> void:
	var user := username.strip_edges().to_lower()
	var accounts := ConfigFile.new()
	if accounts.load("user://google_demo_accounts.cfg") != OK:
		message.text = "No local account found. Create an account first."
		return
	if not accounts.has_section_key("accounts", user):
		message.text = "Account not found."
		return
	if str(accounts.get_value("accounts", user, "")) != password.sha256_text():
		message.text = "Incorrect password."
		return
	browser_signed_in = user
	_browser_home()


func _google_search(query: String) -> void:
	var cleaned := query.strip_edges()
	if cleaned.is_empty():
		return
	if not is_instance_valid(browser_page):
		return
	for child in browser_page.get_children():
		child.queue_free()
	var heading := Label.new()
	heading.text = "Google"
	heading.position = Vector2(18, 12)
	heading.size = Vector2(150, 42)
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color("#4285f4"))
	browser_page.add_child(heading)
	var query_label := Label.new()
	query_label.text = "Search: " + cleaned
	query_label.position = Vector2(20, 66)
	query_label.size = Vector2(570, 30)
	query_label.add_theme_font_size_override("font_size", 17)
	query_label.add_theme_color_override("font_color", Color("#202124"))
	browser_page.add_child(query_label)
	var info := Label.new()
	info.text = "The Google-style interface is running inside Windows 7 Simulator.\nLive Google results and real websites need an embedded browser engine; they are not connected in this build yet."
	info.position = Vector2(20, 112)
	info.size = Vector2(565, 92)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_color_override("font_color", Color("#5f6368"))
	browser_page.add_child(info)
	var back := Button.new()
	back.text = "Back to Google"
	back.position = Vector2(20, 230)
	back.size = Vector2(140, 36)
	browser_page.add_child(back)
	back.pressed.connect(_browser_home)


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
		var key: String = keys[i]
		var b := Button.new()
		b.text = key
		b.position = Vector2(12 + (i % 4) * 70, 70 + int(i / 4) * 58)
		b.size = Vector2(62, 50)
		parent.add_child(b)
		b.pressed.connect(func(): _calculator_key(display, key))

func _calculator_key(display: LineEdit, key: String) -> void:
	if key == "C":
		display.text = "0"
	elif key == "=":
		var expression_text := display.text.replace("×", "*").replace("÷", "/").replace("−", "-")
		var expression := Expression.new()
		var parse_error := expression.parse(expression_text)
		if parse_error != OK:
			display.text = "Error"
			return
		var result = expression.execute()
		if expression.has_execute_failed() or (typeof(result) != TYPE_FLOAT and typeof(result) != TYPE_INT):
			display.text = "Error"
		else:
			display.text = str(result)
	else:
		if display.text == "0" or display.text == "Error":
			display.text = key
		else:
			display.text += key

func _show_message(title_text: String, message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = message
	add_child(dialog)
	dialog.popup_centered()

func _update_clock() -> void:
	if is_instance_valid(clock_label):
		clock_label.text = Time.get_time_string_from_system() + "\n" + Time.get_date_string_from_system()

func _icon_text(kind: String) -> String:
	match kind:
		"internet": return "e"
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
