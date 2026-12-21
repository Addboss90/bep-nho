extends SceneTree
## Vẽ màn hình chờ 1080x1920: nền xanh đêm, icon nồi, chữ BẾP NHỎ + dòng phụ. Chỉ dùng icon.svg của dự án + phông mặc định Godot.
func _initialize() -> void:
    var vp := SubViewport.new()
    vp.size = Vector2i(1080, 1920)
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.transparent_bg = false
    root.add_child(vp)
    var bg := ColorRect.new()
    bg.color = Color("#14202e")
    bg.size = Vector2(1080, 1920)
    vp.add_child(bg)
    # vầng sáng ấm phía sau nồi
    for i in 6:
        var glow := Panel.new()
        var sb := StyleBoxFlat.new()
        var r := 420 - i * 55
        sb.bg_color = Color(0.95, 0.72, 0.36, 0.035 + i * 0.012)
        sb.set_corner_radius_all(r)
        glow.add_theme_stylebox_override("panel", sb)
        glow.size = Vector2(r * 2, r * 2)
        glow.position = Vector2(540 - r, 760 - r)
        vp.add_child(glow)
    var img := Image.new()
    img.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"), 1.0)
    var tex := TextureRect.new()
    tex.texture = ImageTexture.create_from_image(img)
    tex.size = Vector2(512, 512)
    tex.position = Vector2(284, 504)
    vp.add_child(tex)
    var title := Label.new()
    title.text = "BẾP NHỎ"
    title.add_theme_font_size_override("font_size", 132)
    title.add_theme_color_override("font_color", Color("#ffe4a3"))
    title.add_theme_color_override("font_outline_color", Color("#7a4a1c"))
    title.add_theme_constant_override("outline_size", 18)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.size = Vector2(1080, 170)
    title.position = Vector2(0, 1080)
    vp.add_child(title)
    var sub := Label.new()
    sub.text = "Ghép nguyên liệu · Nấu món ngon · Đãi khách"
    sub.add_theme_font_size_override("font_size", 46)
    sub.add_theme_color_override("font_color", Color("#a8c4d6"))
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.size = Vector2(1080, 70)
    sub.position = Vector2(0, 1270)
    vp.add_child(sub)
    for k in 4:
        await process_frame
    await RenderingServer.frame_post_draw
    var out := vp.get_texture().get_image()
    out.save_png(OS.get_cmdline_user_args()[0])
    print("ok ", out.get_size()); quit()
