extends RefCounted
## Qualidade gráfica do modo tático e limites de quadros.
## 0 Baixo · 1 Médio (padrão) · 2 Alto · 3 Ultra. Salvo em Game.cfg ("tgfx", "vsync", "fps_max", "show_fps").

const NAMES := [["Baixo", "Low"], ["Médio", "Medium"], ["Alto", "High"], ["Ultra", "Ultra"]]
const FPS_OPTS := [0, 60, 144, 240]

static func level() -> int:
	return clampi(int(Game.cfg.get("tgfx", 1)), 0, 3)

## aplica no ambiente, no sol e na janela
static func apply(vp: Viewport, env: Environment, sun: DirectionalLight3D, g: int = -1) -> void:
	if g < 0:
		g = level()
	if env:
		env.ssao_enabled = g >= 1
		env.ssil_enabled = g >= 3
		env.sdfgi_enabled = g >= 3 and Game.arg("nogi") == ""
		env.glow_enabled = g >= 1
		env.ssr_enabled = false
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_LOW if g <= 1 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, g <= 1, 0.5, 2, 50, 300)
	if sun:
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if g <= 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = [35.0, 50.0, 70.0, 90.0][g]
		sun.shadow_blur = 1.0 if g >= 2 else 0.6
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][g], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][g])
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	if vp:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][g]
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if g <= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
		vp.use_taa = false
		# no Baixo a cena 3D é desenhada menor e ampliada com FSR (o HUD continua nítido)
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if g == 0 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 0.77 if g == 0 else 1.0
		vp.mesh_lod_threshold = 2.0 if g == 0 else 1.0
	apply_frame_limits()

static func apply_frame_limits() -> void:
	var vs: bool = bool(Game.cfg.get("vsync", false))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(Game.cfg.get("fps_max", 0)) if not vs else 0
