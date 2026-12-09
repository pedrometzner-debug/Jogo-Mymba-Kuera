extends RefCounted

## Peças visuais comuns das telas de menu (cores do protótipo: papel, tinta verde-escura, laranja e amarelo).

const TINTA := Color8(22, 52, 52)
const PAPEL := Color8(250, 243, 222)
const FUNDO := Color8(196, 222, 205)
const LARANJA := Color8(214, 88, 58)
const AMARELO := Color8(240, 196, 76)
const VERDE := Color8(47, 125, 58)
const CINZA := Color8(140, 150, 145)


static func estilo(cor: Color, borda := TINTA, largura := 3, sombra := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.shadow_color = TINTA
	s.shadow_size = 0
	s.shadow_offset = Vector2(sombra, sombra)
	s.set_content_margin_all(14)
	return s


static func rotulo(t: String, tam: int, cor := TINTA) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


static func texto(t: String, tam: int, largura: float, cor := TINTA) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(largura, 0)
	r.add_theme_font_size_override("normal_font_size", tam)
	r.add_theme_font_size_override("bold_font_size", tam)
	r.add_theme_color_override("default_color", cor)
	r.text = t
	return r


static func botao(t: String, cor := PAPEL, fonte := TINTA, tam := 22) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_stylebox_override("normal", estilo(cor))
	b.add_theme_stylebox_override("hover", estilo(cor.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", estilo(cor.darkened(0.1), TINTA, 3, 2))
	b.add_theme_stylebox_override("focus", estilo(Color(0, 0, 0, 0), AMARELO if cor != AMARELO else LARANJA, 4, 0))
	b.add_theme_stylebox_override("disabled", estilo(cor.darkened(0.25), TINTA, 3, 0))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fonte)
	b.add_theme_color_override("font_disabled_color", fonte.lerp(cor, 0.5))
	b.pressed.connect(Audio.sfx.bind("avancar", -8.0))
	return b


static func cartao(cor := PAPEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo(cor))
	return p


## Fundo verde-claro de tela cheia com a moldura escura do protótipo.
static func fundo(pai: Control) -> void:
	var f := ColorRect.new()
	f.color = FUNDO
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	pai.add_child(f)
	var moldura := Panel.new()
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = TINTA
	s.set_border_width_all(4)
	moldura.add_theme_stylebox_override("panel", s)
	moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
	moldura.offset_left = 16
	moldura.offset_top = 16
	moldura.offset_right = -16
	moldura.offset_bottom = -16
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(moldura)


## Cabeçalho: botão de voltar, uma linha pequena laranja e o título grande. Devolve o botão de voltar.
static func cabecalho(pai: Control, sobre: String, titulo: String, sub := "") -> Button:
	var volta := botao("←", PAPEL, TINTA, 24)
	volta.position = Vector2(48, 40)
	volta.custom_minimum_size = Vector2(56, 50)
	pai.add_child(volta)
	var v := VBoxContainer.new()
	v.position = Vector2(124, 34)
	v.add_theme_constant_override("separation", 2)
	pai.add_child(v)
	v.add_child(rotulo(sobre.to_upper(), 14, LARANJA))
	v.add_child(rotulo(titulo, 38, TINTA))
	if sub != "":
		v.add_child(rotulo(sub, 17, TINTA.lightened(0.25)))
	return volta


## Quadro de um personagem (primeiro quadro, de frente) ampliado.
static func retrato_agente(agente: String, escala := 6.0) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://player/skins/%s/Idle.png" % ("ara" if agente == "ara" else "sol"))
	a.region = Rect2(0, 0, 32, 32)
	var r := TextureRect.new()
	r.texture = a
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(32, 32) * escala
	return r
