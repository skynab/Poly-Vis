## Built-in composition presets shipped with Poly-Vis (Prompt 6.1).
##
## Each entry is a CompositionIO-compatible Dictionary.  Load via:
##   CompositionIO.apply(BuiltInPresets.PRESETS["Crystal Lattice"], manager, camera)
##
## Colormap encoding: {"preset": N, "offsets": [], "colors": []}
##   N matches GradientColormap.Preset: CUSTOM=0 VIRIDIS=1 PINK_RED_WHITE=2
##                                       PURPLE_YELLOW=3 GREEN_TEAL=4
class_name BuiltInPresets

## How PresetBrowser arranges the presets. Add new presets here too; any that are missing
## show up under "More".
const GROUPS := {
	"Body & Dance": [
		"Body of Light", "Spirit Dancer", "Tunnel Dancer", "Light Painting",
		"Smoke Signals", "Brush Dance", "Time Echoes", "Liquid Chrome", "Lava Dancer",
		"Crystal Knight", "Star Body", "Overgrown", "Angel Wings", "Phoenix"],
	"Two Dancers": [
		"Energy Bond", "Silk Threads", "Merging Bodies"],
	"Low-Poly Forms": ["Default", "Crystal Lattice", "Void Sphere", "Petal Storm", "Lava Flow",
		"Shatter", "Cinematic"],
	"Cloth & Grass": ["Draped Silk", "Sculpted Drape", "Glacier Drape", "Dune Drape", "Wildgrass"],
	"Particles & Rain": ["Neon Rain", "Muted Rain", "Aurora", "Ember Haze", "Drifting Nebula",
		"Particle Sculpt", "Kaleidoscope", "Murmuration"],
	"Lines & Light": ["Ribbon Chase", "Comet Swarm", "Constellation", "Arc Storm", "Signal Wall"],
	"Fluid & Ink": ["Ink Flow", "Sumi Ink", "Ink Mandala", "Dye Pool", "Ripple Pool",
		"Merging Blobs", "Lava Lamp"],
	"Slime Mold": ["Slime Mold", "Rival Colonies", "Frost Veins"],
	"Tunnels": ["Neon Tunnel", "Fractal Corridor", "Bone Cathedral", "Warp Swarm"],
	"Black Holes": ["Black Hole", "Event Horizon", "Gravity Lens"],
	"Sound Reactive": ["Music Sphere", "Mic Pulse", "Beat Tunnel"],
}

const PRESETS: Dictionary = {
	"Default": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 3,
					"radius": 1.5,
					"noise_amplitude": 0.35,
					"noise_frequency": 0.8,
					"noise_seed": 0,
					"render_mode": 0,
					"base_color": [0.85, 0.2, 0.45, 1.0],
					"surface_roughness": 0.7,
					"surface_metallic": 0.0,
					"color_source": 0,
					"color_min": -1.8,
					"color_max": 1.8,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.0,
					"brightness": 1.0,
					"rim_strength": 0.0,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"edge_radius": 0.012,
					"node_radius": 0.03,
					"edge_color": [0.75, 0.76, 0.8, 1.0],
					"node_color": [0.92, 0.96, 1.0, 1.0],
					"node_glow": 0.8,
					"lattice_opacity": 1.0,
					"edge_facets": 4,
					"animate": false,
					"anim_amplitude": 0.25,
					"anim_frequency": 1.2,
					"anim_speed": 0.6
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	"Neon Rain": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 5000,
					"particle_lifetime": 11.0,
					"emitter_shape": 2,
					"emitter_extents": [6.0, 6.0, 6.0],
					"emitter_size": 1.9,
					"particle_shape": 3,
					"particle_size": 0.09,
					"particle_size_curve": false,
					"particle_rotation_speed": 0.6,
					"direction": [0.0, -1.0, 0.0],
					"initial_speed": 0.3,
					"spread": 0.6,
					"gravity": [0.0, -0.12, 0.0],
					"flow_scale": 0.5,
					"flow_speed": 0.25,
					"turbulence": 1.5,
					"drag": 0.6,
					"flow_seed": 11,
					"palette_enable_1": true, "palette_color_1": [1.0, 0.2, 0.5, 1.0],
					"palette_enable_2": true, "palette_color_2": [1.0, 0.75, 0.2, 1.0],
					"palette_enable_3": true, "palette_color_3": [0.3, 1.0, 0.6, 1.0],
					"palette_enable_4": true, "palette_color_4": [0.2, 0.7, 1.0, 1.0],
					"palette_enable_5": true, "palette_color_5": [0.8, 0.3, 1.0, 1.0],
					"particle_brightness": 2.0
				}
			},
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 1400,
					"particle_lifetime": 3.0,
					"emitter_shape": 1,
					"emitter_extents": [0.3, 0.3, 0.3],
					"emitter_size": 1.0,
					"particle_shape": 4,
					"particle_size": 0.06,
					"particle_size_curve": true,
					"particle_rotation_speed": 2.0,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 4.0,
					"spread": 0.35,
					"gravity": [0.0, -1.5, 0.0],
					"flow_scale": 0.8,
					"flow_speed": 0.5,
					"turbulence": 2.0,
					"drag": 0.3,
					"flow_seed": 5,
					"follow_influence": true,
					"palette_enable_1": true, "palette_color_1": [1.0, 0.95, 0.6, 1.0],
					"palette_enable_2": true, "palette_color_2": [1.0, 0.5, 0.9, 1.0],
					"palette_enable_3": true, "palette_color_3": [0.6, 0.85, 1.0, 1.0],
					"particle_brightness": 2.2
				}
			},
			{
				"type": "PolyParticles",
				"position": [0.0, 5.0, 0.0],
				"params": {
					"count": 2000,
					"particle_lifetime": 5.0,
					"emitter_shape": 2,
					"emitter_extents": [7.0, 0.5, 7.0],
					"emitter_size": 1.0,
					"particle_shape": 5,
					"particle_size": 0.13,
					"particle_size_curve": false,
					"particle_rotation_speed": 0.0,
					"direction": [0.0, -1.0, 0.0],
					"initial_speed": 2.0,
					"spread": 0.04,
					"gravity": [0.0, -3.0, 0.0],
					"flow_scale": 0.3,
					"flow_speed": 0.2,
					"turbulence": 0.4,
					"drag": 0.1,
					"flow_seed": 21,
					"palette_enable_1": true, "palette_color_1": [1.0, 0.3, 0.5, 1.0],
					"palette_enable_2": true, "palette_color_2": [0.3, 1.0, 0.7, 1.0],
					"palette_enable_3": true, "palette_color_3": [0.3, 0.6, 1.0, 1.0],
					"palette_enable_4": true, "palette_color_4": [1.0, 0.9, 0.4, 1.0],
					"particle_brightness": 2.0
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.0,
					"strength": 3.0,
					"influence_color": [0.2, 0.9, 1.0, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.0
		}
	},

	"Muted Rain": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 9000,
					"particle_lifetime": 12.0,
					"emitter_shape": 2,
					"emitter_extents": [6.0, 6.0, 6.0],
					"emitter_size": 1.9,
					"particle_shape": 3,
					"particle_size": 0.045,
					"particle_size_curve": false,
					"particle_rotation_speed": 0.5,
					"direction": [0.0, -1.0, 0.0],
					"initial_speed": 0.3,
					"spread": 0.6,
					"gravity": [0.0, -0.12, 0.0],
					"flow_scale": 0.95,
					"flow_speed": 0.25,
					"turbulence": 1.8,
					"drag": 0.6,
					"flow_seed": 11,
					"palette_enable_1": true, "palette_color_1": [0.72, 0.5, 0.55, 1.0],
					"palette_enable_2": true, "palette_color_2": [0.74, 0.68, 0.55, 1.0],
					"palette_enable_3": true, "palette_color_3": [0.55, 0.66, 0.6, 1.0],
					"palette_enable_4": true, "palette_color_4": [0.52, 0.6, 0.7, 1.0],
					"palette_enable_5": true, "palette_color_5": [0.62, 0.55, 0.66, 1.0],
					"particle_brightness": 1.1
				}
			},
			{
				"type": "PolyTrails",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"strand_count": 16,
					"segments": 100,
					"sample_hz": 60.0,
					"width": 0.06,
					"spread": 1.4,
					"seed": 13,
					"colormap": {"preset": 0, "offsets": [0.0, 0.55, 1.0], "colors": [[0.42, 0.44, 0.5, 1.0], [0.66, 0.6, 0.62, 1.0], [0.82, 0.76, 0.68, 1.0]]},
					"brightness": 1.3,
					"opacity": 0.9,
					"fade": 2.1,
					"base_color": [0.72, 0.68, 0.64, 1.0],
					"influence_tint": 0.7,
					"speed_width_amount": 1.3,
					"speed_brightness_amount": 1.0,
					"speed_smoothing": 0.5
				}
			},
			{
				"type": "PolyParticles",
				"position": [0.0, 5.0, 0.0],
				"params": {
					"count": 3500,
					"particle_lifetime": 5.0,
					"emitter_shape": 2,
					"emitter_extents": [7.0, 0.5, 7.0],
					"emitter_size": 1.0,
					"particle_shape": 5,
					"particle_size": 0.07,
					"particle_size_curve": false,
					"particle_rotation_speed": 0.0,
					"direction": [0.0, -1.0, 0.0],
					"initial_speed": 2.0,
					"spread": 0.04,
					"gravity": [0.0, -3.0, 0.0],
					"flow_scale": 0.4,
					"flow_speed": 0.2,
					"turbulence": 0.5,
					"drag": 0.1,
					"flow_seed": 21,
					"palette_enable_1": true, "palette_color_1": [0.68, 0.5, 0.54, 1.0],
					"palette_enable_2": true, "palette_color_2": [0.55, 0.66, 0.6, 1.0],
					"palette_enable_3": true, "palette_color_3": [0.55, 0.6, 0.7, 1.0],
					"palette_enable_4": true, "palette_color_4": [0.72, 0.67, 0.55, 1.0],
					"particle_brightness": 1.1
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.0,
					"strength": 3.0,
					"influence_color": [0.5, 0.6, 0.65, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.05, 0.05, 0.07, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.2
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.0
		}
	},

	"Petal Storm": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 4,
					"radius": 2.2,
					"noise_amplitude": 1.5,
					"noise_frequency": 0.32,
					"noise_seed": 17,
					"render_mode": 0,
					"base_color": [0.85, 0.2, 0.45, 1.0],
					"surface_roughness": 0.85,
					"surface_metallic": 0.0,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.2,
					"brightness": 1.1,
					"rim_strength": 0.0,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"edge_radius": 0.012,
					"node_radius": 0.03,
					"edge_color": [0.75, 0.76, 0.8, 1.0],
					"node_color": [0.92, 0.96, 1.0, 1.0],
					"node_glow": 0.8,
					"lattice_opacity": 1.0,
					"edge_facets": 4,
					"animate": true,
					"anim_amplitude": 0.55,
					"anim_frequency": 0.48,
					"anim_speed": 0.28
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 3.2
		}
	},

	"Draped Silk": {
		"version": 1,
		"objects": [
			{
				"type": "PolyCloth",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"extent": 7.0,
					"resolution": 110,
					"amplitude": 1.6,
					"amplitude_variance": 0.5,
					"amplitude_variance_scale": 0.08,
					"frequency": 0.13,
					"warp": 1.1,
					"fold": 0.35,
					"noise_seed": 3,
					"curvature_amount": 0.5,
					"curvature_complexity": 4,
					"shape_seed": 41,
					"curl_amount": 0.85,
					"curl_axis": 0,
					"surface_roughness": 0.85,
					"surface_metallic": 0.0,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.1,
					"brightness": 1.05,
					"cool_color": [0.6, 0.65, 0.98, 1.0],
					"cool_strength": 0.85,
					"cool_dir": [0.2, 1.0, 0.15],
					"rim_strength": 0.25,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"animate": true,
					"anim_amplitude": 0.1,
					"anim_frequency": 0.5,
					"anim_speed": 0.3
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 9.5
		}
	},

	"Sculpted Drape": {
		"version": 1,
		"objects": [
			{
				"type": "PolyCloth",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"extent": 7.5,
					"resolution": 150,
					"amplitude": 4.0,
					"amplitude_variance": 0.92,
					"amplitude_variance_scale": 0.055,
					"frequency": 0.14,
					"warp": 1.9,
					"fold": 0.6,
					"noise_seed": 21,
					"curvature_amount": 5.0,
					"curvature_complexity": 7,
					"shape_seed": 137,
					"curl_amount": 0.6,
					"curl_axis": 0,
					"hole_amount": 0.4,
					"hole_scale": 0.22,
					"surface_roughness": 0.82,
					"surface_metallic": 0.0,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.25,
					"brightness": 1.05,
					"cool_color": [0.6, 0.62, 0.98, 1.0],
					"cool_strength": 0.8,
					"cool_dir": [0.25, 1.0, 0.2],
					"rim_strength": 0.3,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"animate": true,
					"anim_amplitude": 0.1,
					"anim_frequency": 0.5,
					"anim_speed": 0.3
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 12.0
		}
	},

	"Glacier Drape": {
		"version": 1,
		"objects": [
			{
				"type": "PolyCloth",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"extent": 7.0,
					"resolution": 110,
					"amplitude": 2.5,
					"amplitude_variance": 0.6,
					"amplitude_variance_scale": 0.08,
					"frequency": 0.14,
					"warp": 1.3,
					"fold": 0.4,
					"noise_seed": 64,
					"curvature_amount": 3.0,
					"curvature_complexity": 5,
					"shape_seed": 308,
					"curl_amount": 0.65,
					"curl_axis": 0,
					"surface_roughness": 0.8,
					"surface_metallic": 0.0,
					"colormap": {"preset": 4, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.1,
					"brightness": 1.05,
					"cool_color": [1.0, 0.72, 0.42, 1.0],
					"cool_strength": 0.7,
					"cool_dir": [0.2, 1.0, 0.25],
					"rim_strength": 0.3,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"animate": true,
					"anim_amplitude": 0.1,
					"anim_frequency": 0.5,
					"anim_speed": 0.3
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 12.0
		}
	},

	"Dune Drape": {
		"version": 1,
		"objects": [
			{
				"type": "PolyCloth",
				"position": [0.0, 0.0, 0.0],
				"rotation": [0.0, 0.0, 0.0],
				"params": {
					"extent": 8.0,
					"resolution": 120,
					"amplitude": 2.8,
					"amplitude_variance": 0.65,
					"amplitude_variance_scale": 0.06,
					"frequency": 0.11,
					"warp": 1.2,
					"fold": 0.4,
					"noise_seed": 88,
					"curvature_amount": 2.2,
					"curvature_complexity": 4,
					"shape_seed": 512,
					"curl_amount": 0.5,
					"curl_axis": 0,
					"surface_roughness": 0.85,
					"surface_metallic": 0.0,
					"colormap": {"preset": 3, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.15,
					"brightness": 1.05,
					"cool_color": [0.45, 0.55, 1.0, 1.0],
					"cool_strength": 0.8,
					"cool_dir": [0.15, 1.0, 0.3],
					"rim_strength": 0.3,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"animate": true,
					"anim_amplitude": 0.1,
					"anim_frequency": 0.5,
					"anim_speed": 0.3
				}
			},
			{
				"type": "PolyCloth",
				"position": [0.0, 1.5, -2.0],
				"rotation": [80.0, 0.0, 0.0],
				"params": {
					"extent": 8.0,
					"resolution": 120,
					"amplitude": 3.0,
					"amplitude_variance": 0.7,
					"amplitude_variance_scale": 0.06,
					"frequency": 0.12,
					"warp": 1.3,
					"fold": 0.45,
					"noise_seed": 173,
					"curvature_amount": 2.8,
					"curvature_complexity": 5,
					"shape_seed": 921,
					"curl_amount": 0.5,
					"curl_axis": 0,
					"surface_roughness": 0.85,
					"surface_metallic": 0.0,
					"colormap": {"preset": 3, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.15,
					"brightness": 1.05,
					"cool_color": [0.45, 0.55, 1.0, 1.0],
					"cool_strength": 0.8,
					"cool_dir": [0.15, 1.0, 0.3],
					"rim_strength": 0.3,
					"rim_power": 2.5,
					"rim_color": [1.0, 1.0, 1.0, 1.0],
					"translucency": 0.0,
					"animate": true,
					"anim_amplitude": 0.1,
					"anim_frequency": 0.5,
					"anim_speed": 0.3
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 14.0
		}
	},

	"Crystal Lattice": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 3,
					"radius": 1.5,
					"noise_amplitude": 0.28,
					"noise_frequency": 1.4,
					"noise_seed": 42,
					"render_mode": 2,
					"base_color": [0.2, 0.5, 0.9, 1.0],
					"surface_roughness": 0.12,
					"surface_metallic": 0.9,
					"colormap": {"preset": 1, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": 0.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 8,
					"rim_strength": 1.6,
					"rim_power": 4.5,
					"rim_color": [0.4, 0.85, 1.0, 1.0],
					"translucency": 0.12,
					"edge_radius": 0.012,
					"node_radius": 0.026,
					"edge_color": [0.7, 0.88, 1.0, 1.0],
					"node_color": [0.9, 0.97, 1.0, 1.0],
					"node_glow": 2.0,
					"lattice_opacity": 0.85,
					"edge_facets": 4,
					"animate": true,
					"animate_lattice": true,
					"anim_amplitude": 0.14,
					"anim_frequency": 1.5,
					"anim_speed": 0.55
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	"Lava Flow": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 3,
					"radius": 1.5,
					"noise_amplitude": 0.5,
					"noise_frequency": 0.8,
					"noise_seed": 7,
					"render_mode": 0,
					"base_color": [0.9, 0.15, 0.02, 1.0],
					"surface_roughness": 0.75,
					"surface_metallic": 0.0,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 3,
					"color_min": 0.0,
					"color_max": 1.0,
					"posterize": true,
					"posterize_steps": 6,
					"rim_strength": 0.9,
					"rim_power": 2.0,
					"rim_color": [1.0, 0.35, 0.0, 1.0],
					"translucency": 0.35,
					"edge_radius": 0.008,
					"node_radius": 0.018,
					"edge_color": [1.0, 0.55, 0.0, 1.0],
					"node_color": [1.0, 0.85, 0.2, 1.0],
					"node_glow": 1.8,
					"lattice_opacity": 1.0,
					"edge_facets": 4,
					"animate": true,
					"anim_amplitude": 0.42,
					"anim_frequency": 0.75,
					"anim_speed": 1.3
				}
			},
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 2000,
					"particle_lifetime": 4.0,
					"emitter_shape": 1,
					"emitter_extents": [1.8, 1.8, 1.8],
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 1.2,
					"spread": 0.75,
					"gravity": [0.0, -0.25, 0.0],
					"flow_scale": 1.1,
					"flow_speed": 1.4,
					"turbulence": 2.5,
					"drag": 1.2,
					"flow_seed": 3,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": 0.0,
					"color_max": 1.0,
					"color_a": [1.0, 0.35, 0.0, 1.0],
					"color_b": [1.0, 0.95, 0.7, 1.0]
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	"Aurora": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 8000,
					"particle_lifetime": 9.0,
					"emitter_shape": 1,
					"emitter_extents": [3.5, 3.5, 3.5],
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.4,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.55,
					"flow_speed": 0.35,
					"turbulence": 7.0,
					"drag": 0.45,
					"flow_seed": 123,
					"colormap": {"preset": 4, "offsets": [], "colors": []},
					"color_source": 0,
					"color_min": -2.5,
					"color_max": 2.5,
					"color_a": [0.0, 0.85, 0.45, 1.0],
					"color_b": [0.75, 1.0, 0.35, 1.0],
					"particle_brightness": 2.6
				}
			}
		],
		"scene": {
			"background_mode": 3,
			"bg_color": [0.0, 0.01, 0.03, 1.0],
			"bg_color2": [0.1, 0.95, 0.45, 1.0],
			"noise_scale": 1.0,
			"noise_speed": 0.12,
			"noise_contrast": 1.6,
			"bloom_enabled": true,
			"bloom_intensity": 0.9
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 9.0
		}
	},

	"Void Sphere": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 4,
					"radius": 1.8,
					"noise_amplitude": 0.22,
					"noise_frequency": 2.1,
					"noise_seed": 99,
					"render_mode": 0,
					"base_color": [0.04, 0.0, 0.09, 1.0],
					"surface_roughness": 0.28,
					"surface_metallic": 0.5,
					"colormap": {"preset": 3, "offsets": [], "colors": []},
					"color_source": 1,
					"color_min": 0.0,
					"color_max": 1.0,
					"posterize": false,
					"posterize_steps": 8,
					"rim_strength": 2.0,
					"rim_power": 5.5,
					"rim_color": [0.65, 0.0, 1.0, 1.0],
					"translucency": 0.0,
					"edge_radius": 0.008,
					"node_radius": 0.018,
					"edge_color": [0.45, 0.0, 0.75, 1.0],
					"node_color": [0.75, 0.1, 1.0, 1.0],
					"node_glow": 2.5,
					"lattice_opacity": 1.0,
					"edge_facets": 4,
					"animate": true,
					"anim_amplitude": 0.07,
					"anim_frequency": 2.6,
					"anim_speed": 0.28
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 2.5],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 2.6,
					"strength": 4.0,
					"influence_color": [0.7, 0.0, 1.0, 1.0],
					"follow_mouse": true
				}
			}
		],
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.5
		}
	},

	"Ribbon Chase": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTrails",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"strand_count": 10,
					"segments": 90,
					"sample_hz": 60.0,
					"width": 0.16,
					"spread": 0.7,
					"seed": 7,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"brightness": 2.0,
					"opacity": 1.0,
					"fade": 1.8,
					"base_color": [0.2, 0.7, 1.0, 1.0],
					"influence_tint": 0.7
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 2.5],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.0,
					"strength": 3.0,
					"influence_color": [1.0, 0.5, 0.1, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.8
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.0
		}
	},

	"Merging Blobs": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMetaballs",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"bounds": 12.0,
					"blob_radius": 1.1,
					"smoothness": 0.8,
					"quality": 112,
					"surface_eps": 0.01,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"color_source": 1,
					"color_min": 0.0,
					"color_max": 3.0,
					"base_color": [0.85, 0.2, 0.45, 1.0],
					"posterize": false,
					"posterize_steps": 5,
					"contrast": 1.0,
					"brightness": 1.3,
					"surface_roughness": 0.35,
					"surface_metallic": 0.1,
					"rim_strength": 0.6,
					"rim_power": 3.0,
					"rim_color": [1.0, 0.9, 0.8, 1.0],
					"translucency": 0.15
				}
			},
			{
				"type": "Influence",
				"position": [-1.6, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.4,
					"strength": 2.0,
					"influence_color": [1.0, 0.55, 0.1, 1.0],
					"show_visual": false,
					"follow_mouse": false
				}
			},
			{
				"type": "Influence",
				"position": [1.6, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.4,
					"strength": 2.0,
					"influence_color": [0.2, 0.6, 1.0, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.06, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.0
		}
	},

	"Murmuration": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBoids",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 6000,
					"particle_lifetime": 24.0,
					"emitter_shape": 1,
					"emitter_extents": [5.0, 4.0, 5.0],
					"emitter_size": 1.4,
					"particle_shape": 2,
					"particle_size": 0.055,
					"particle_size_curve": false,
					"direction": [1.0, 0.0, 0.0],
					"initial_speed": 3.0,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"neighbor_radius": 2.6,
					"separation": 1.3,
					"alignment": 2.2,
					"cohesion": 1.5,
					"max_speed": 6.5,
					"wander_speed": 0.7,
					"drag": 0.12,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"color_source": 3,
					"color_min": 0.0,
					"color_max": 6.5,
					"particle_brightness": 2.2
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 3.2,
					"strength": 6.0,
					"influence_color": [1.0, 0.3, 0.2, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.03, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 12.0
		}
	},

	"Wildgrass": {
		"version": 1,
		"objects": [
			{
				"type": "PolyStrands",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"density": 9000,
					"extent": 12.0,
					"blade_length": 2.0,
					"blade_width": 0.045,
					"blade_curve": 0.55,
					"seed": 7,
					"stiffness": 1.1,
					"sway_amount": 0.4,
					"sway_speed": 1.1,
					"surface_roughness": 0.9,
					"surface_metallic": 0.0,
					"colormap": {"preset": 4, "offsets": [], "colors": []},
					"base_color": [0.1, 0.3, 0.12, 1.0],
					"tip_color": [0.7, 0.9, 0.35, 1.0],
					"brightness": 1.15,
					"contrast": 1.1,
					"posterize": false,
					"posterize_steps": 5.0,
					"rim_strength": 0.4,
					"rim_power": 3.0,
					"rim_color": [0.9, 1.0, 0.7, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.5, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 4.0,
					"strength": 3.5,
					"influence_color": [1.0, 0.9, 0.4, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.5, 0.7, 0.85, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.25
		},
		"camera": {
			"target": [0.0, 0.8, 0.0],
			"distance": 11.0
		}
	},

	"Shatter": {
		"version": 1,
		"objects": [
			{
				"type": "PolyVoronoi",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 3,
					"radius": 1.8,
					"noise_amplitude": 0.28,
					"noise_frequency": 1.1,
					"noise_seed": 42,
					"cell_size": 0.16,
					"shatter_amount": 2.0,
					"gap_falloff": 2.2,
					"base_color": [0.05, 0.03, 0.08, 1.0],
					"surface_roughness": 0.4,
					"surface_metallic": 0.35,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"color_source": 4,
					"color_min": 0.0,
					"color_max": 1.4,
					"posterize": false,
					"posterize_steps": 5.0,
					"contrast": 1.15,
					"brightness": 1.4,
					"rim_strength": 0.8,
					"rim_power": 3.0,
					"rim_color": [1.0, 0.5, 0.2, 1.0],
					"translucency": 0.0
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.2,
					"strength": 4.5,
					"influence_color": [1.0, 0.55, 0.15, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	"Signal Wall": {
		"version": 1,
		"objects": [
			{
				"type": "PolyLightField",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"grid_width": 56,
					"grid_height": 32,
					"cell_size": 0.18,
					"cell_fill": 0.82,
					"falloff": 2.5,
					"cell_gain": 3.5,
					"idle_brightness": 0.12,
					"shimmer_amount": 0.35,
					"shimmer_speed": 2.2,
					"tint_strength": 0.85,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"base_color": [0.02, 0.02, 0.05, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.6,
					"strength": 4.0,
					"influence_color": [1.0, 0.7, 0.2, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.0, 0.0, 0.0, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.9
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 10.0
		}
	},

	"Comet Swarm": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTrails",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"strand_count": 18,
					"segments": 110,
					"sample_hz": 60.0,
					"width": 0.09,
					"spread": 1.6,
					"seed": 13,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"brightness": 2.4,
					"opacity": 1.0,
					"fade": 2.4,
					"base_color": [1.0, 0.6, 0.2, 1.0],
					"influence_tint": 0.8,
					"speed_width_amount": 1.4,
					"speed_brightness_amount": 1.2,
					"speed_smoothing": 0.5
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 2.5],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.0,
					"strength": 3.0,
					"influence_color": [1.0, 0.85, 0.4, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.9
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 9.0
		}
	},

	"Lava Lamp": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMetaballs",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"bounds": 14.0,
					"blob_radius": 1.3,
					"smoothness": 1.6,
					"motion_stretch": 0.8,
					"quality": 120,
					"surface_eps": 0.01,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"color_source": 0,
					"color_min": -3.0,
					"color_max": 3.0,
					"base_color": [1.0, 0.35, 0.05, 1.0],
					"posterize": false,
					"posterize_steps": 5.0,
					"contrast": 1.1,
					"brightness": 1.4,
					"surface_roughness": 0.5,
					"surface_metallic": 0.0,
					"rim_strength": 0.8,
					"rim_power": 2.5,
					"rim_color": [1.0, 0.5, 0.1, 1.0],
					"translucency": 0.4
				}
			},
			{
				"type": "Influence",
				"position": [0.0, -2.2, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.6,
					"strength": 2.2,
					"influence_color": [1.0, 0.6, 0.1, 1.0],
					"show_visual": false,
					"follow_mouse": false
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 2.2, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.6,
					"strength": 2.2,
					"influence_color": [1.0, 0.8, 0.2, 1.0],
					"show_visual": false,
					"follow_mouse": true
				}
			}
		],
		"scene": {
			"bg_color": [0.04, 0.01, 0.0, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 9.0
		}
	},

	"Music Sphere": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 4,
					"radius": 1.7,
					"noise_amplitude": 0.45,
					"noise_frequency": 0.85,
					"noise_seed": 5,
					"render_mode": 0,
					"base_color": [0.15, 0.45, 1.0, 1.0],
					"surface_roughness": 0.35,
					"surface_metallic": 0.25,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": -1.0,
					"color_max": 1.0,
					"contrast": 1.1,
					"brightness": 1.7,
					"rim_strength": 1.4,
					"rim_power": 3.0,
					"rim_color": [0.5, 0.85, 1.0, 1.0],
					"translucency": 0.15,
					"animate": true,
					"anim_amplitude": 0.35,
					"anim_frequency": 1.0,
					"anim_speed": 0.8
				}
			},
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 4000,
					"particle_lifetime": 5.0,
					"emitter_shape": 1,
					"emitter_extents": [3.2, 3.2, 3.2],
					"emitter_size": 1.0,
					"particle_shape": 4,
					"particle_size": 0.05,
					"particle_size_curve": true,
					"particle_rotation_speed": 1.0,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.2,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.6,
					"flow_speed": 0.35,
					"turbulence": 2.0,
					"drag": 0.5,
					"flow_seed": 9,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"color_source": 1,
					"color_min": 0.0,
					"color_max": 4.0,
					"particle_brightness": 1.4,
					"brightness_audio_band": 1,
					"brightness_audio_amount": 3.0
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7,
			"beat_bloom_amount": 4.0
		},
		"audio": {
			"enabled": true,
			"input_source": 0,
			"smoothing": 0.8,
			"bass_gain": 1.5,
			"mid_gain": 1.0,
			"treble_gain": 1.0,
			"beat_sensitivity": 1.25
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	"Mic Pulse": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 7000,
					"particle_lifetime": 6.0,
					"emitter_shape": 1,
					"emitter_extents": [3.0, 3.0, 3.0],
					"emitter_size": 1.2,
					"particle_shape": 0,
					"particle_size": 0.055,
					"particle_size_curve": false,
					"particle_rotation_speed": 0.5,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.3,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.7,
					"flow_speed": 0.45,
					"turbulence": 3.0,
					"drag": 0.4,
					"flow_seed": 17,
					"colormap": {"preset": 9, "offsets": [], "colors": []},
					"color_source": 2,
					"color_min": 0.0,
					"color_max": 1.0,
					"particle_brightness": 1.1,
					"brightness_audio_band": 2,
					"brightness_audio_amount": 3.2
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6,
			"beat_bloom_amount": 2.0
		},
		"audio": {
			"enabled": true,
			"input_source": 0,
			"smoothing": 0.65,
			"bass_gain": 1.0,
			"mid_gain": 1.7,
			"treble_gain": 1.3,
			"beat_sensitivity": 1.3
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 7.0
		}
	},

	# Post-processing showcase: depth of field, film grain, chromatic aberration,
	# vignette and a warm color grade over a single animating mesh, plus a HUD logo
	# watermark (the only preset that ships a "postfx" or "hud" block).
	"Cinematic": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMesh",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"subdivisions": 4,
					"radius": 1.7,
					"noise_amplitude": 0.4,
					"noise_frequency": 1.1,
					"noise_seed": 12,
					"render_mode": 0,
					"base_color": [0.5, 0.12, 0.08, 1.0],
					"surface_roughness": 0.4,
					"surface_metallic": 0.3,
					"colormap": {"preset": 2, "offsets": [], "colors": []},
					"color_source": 1,
					"color_min": 0.0,
					"color_max": 1.0,
					"contrast": 1.1,
					"brightness": 1.3,
					"rim_strength": 1.2,
					"rim_power": 3.5,
					"rim_color": [1.0, 0.7, 0.5, 1.0],
					"translucency": 0.1,
					"animate": true,
					"anim_amplitude": 0.28,
					"anim_frequency": 1.2,
					"anim_speed": 0.5
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 2.5],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 2.4,
					"strength": 3.0,
					"influence_color": [1.0, 0.55, 0.3, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7
		},
		"postfx": {
			"enabled": true,
			"vignette_amount": 0.45,
			"vignette_softness": 0.5,
			"dof_amount": 0.5,
			"focus_distance": 6.5,
			"focus_range": 2.5,
			"mb_amount": 0.0,
			"aberration_amount": 0.15,
			"grain_amount": 0.08,
			"grain_speed": 1.0,
			"color_grade_enabled": true,
			"grade_contrast": 1.12,
			"grade_saturation": 1.15,
			"grade_tint": [1.0, 0.96, 0.9, 1.0]
		},
		"hud": {
			"enabled": true,
			"logo": 0,
			"corner": 3,
			"size_scale": 0.12,
			"opacity": 0.85,
			"margin": 24.0,
			"shadow_enabled": true,
			"shadow_color": [0.0, 0.0, 0.0, 0.5],
			"shadow_offset_x": 6.0,
			"shadow_offset_y": 6.0,
			"shadow_blur": 4.0
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.5
		}
	},

	# Volumetric fog showcase: a self-lit warm haze (fog_emission) over a dark room
	# with rising embers blooming through it (the only preset that enables fog).
	"Ember Haze": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, -2.0, 0.0],
				"params": {
					"count": 5000,
					"particle_lifetime": 7.0,
					"emitter_shape": 2,
					"emitter_extents": [4.0, 0.3, 4.0],
					"emitter_size": 1.0,
					"particle_shape": 0,
					"particle_size": 0.045,
					"particle_size_curve": true,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.5,
					"spread": 0.4,
					"gravity": [0.0, 0.15, 0.0],
					"flow_scale": 0.5,
					"flow_speed": 0.3,
					"turbulence": 2.5,
					"drag": 0.3,
					"flow_seed": 21,
					"colormap": {"preset": 0,
						"offsets": [0.0, 0.5, 1.0],
						"colors": [[0.25, 0.03, 0.0, 1.0], [1.0, 0.35, 0.05, 1.0], [1.0, 0.85, 0.45, 1.0]]},
					"color_source": 1,
					"color_min": 0.0,
					"color_max": 4.0,
					"particle_brightness": 2.4
				}
			}
		],
		"scene": {
			"bg_color": [0.03, 0.015, 0.01, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.9,
			"fog_enabled": true,
			"fog_density": 0.06,
			"fog_albedo": [0.25, 0.12, 0.06, 1.0],
			"fog_emission": [0.35, 0.12, 0.04, 1.0],
			"fog_length": 40.0,
			"fog_gi_inject": 0.0
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.0
		}
	},

	# Animated fractal-noise sky showcase (background_mode = Noise) with drifting
	# glowing dust in front — the only preset that uses a procedural sky background.
	"Drifting Nebula": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 4000,
					"particle_lifetime": 10.0,
					"emitter_shape": 1,
					"emitter_extents": [5.0, 5.0, 5.0],
					"emitter_size": 1.0,
					"particle_shape": 0,
					"particle_size": 0.04,
					"particle_size_curve": true,
					"direction": [0.0, 0.0, 0.0],
					"initial_speed": 0.1,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.35,
					"flow_speed": 0.2,
					"turbulence": 1.5,
					"drag": 0.6,
					"flow_seed": 42,
					"colormap": {"preset": 0,
						"offsets": [0.0, 0.5, 1.0],
						"colors": [[0.35, 0.12, 0.7, 1.0], [0.85, 0.35, 0.95, 1.0], [0.55, 0.8, 1.0, 1.0]]},
					"color_source": 2,
					"color_min": 0.0,
					"color_max": 1.0,
					"particle_brightness": 1.8
				}
			}
		],
		"scene": {
			"background_mode": 1,
			"bg_color": [0.04, 0.01, 0.12, 1.0],
			"bg_color2": [0.5, 0.12, 0.6, 1.0],
			"noise_scale": 2.5,
			"noise_speed": 0.07,
			"noise_contrast": 1.9,
			"bloom_enabled": true,
			"bloom_intensity": 0.8
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 9.0
		}
	},

	# PolyPlexus showcase: a drifting constellation network over a dark room with
	# bloom. A hidden follow-mouse influence gathers the nodes as you drag the cursor
	# through the web (attract), the links tinting toward the influence color.
	"Constellation": {
		"version": 1,
		"objects": [
			{
				"type": "PolyPlexus",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"node_count": 130,
					"extent": 6.0,
					"seed": 3,
					"speed": 0.5,
					"influence_response": 5.0,
					"link_distance": 2.6,
					"link_width": 0.022,
					"node_size": 0.06,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"brightness": 1.7,
					"opacity": 0.95,
					"base_color": [0.4, 0.7, 1.0, 1.0],
					"influence_tint": 0.85
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 2.5],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 3.0,
					"strength": 4.0,
					"influence_color": [1.0, 0.55, 0.85, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.02, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.9
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 10.0
		}
	},

	# PolyFluid showcase: a living Gray-Scott reaction-diffusion "dye pool" (magma
	# colors) on a dark, bloomed backdrop, facing the camera head-on. A hidden
	# follow-mouse influence splats dye wherever the cursor goes (attract) — drag to
	# paint into the pattern and watch the reaction carry it. A central seed keeps it
	# alive when idle. Coral pattern by default.
	"Dye Pool": {
		"version": 1,
		"objects": [
			{
				"type": "PolyFluid",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"resolution": 256,
					"size": 6.0,
					"pattern": 0,
					"feed": 0.0545,
					"kill": 0.062,
					"diffusion_u": 1.0,
					"diffusion_v": 0.5,
					"time_scale": 1.0,
					"inject_amount": 1.0,
					"seed_radius": 0.06,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"dye_gain": 2.8,
					"brightness": 1.35,
					"contrast": 1.0,
					"posterize": false,
					"posterize_steps": 5.0,
					"base_color": [0.01, 0.005, 0.02, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.1,
					"strength": 4.0,
					"influence_color": [1.0, 0.8, 0.4, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.005, 0.02, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.8
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 7.0
		}
	},

	# PolyRipple showcase: a lit, metallic-blue water plane over a dark bloomed room.
	# A hidden follow-mouse influence drops a wake wherever the cursor goes (attract),
	# the interference ripples spreading and reflecting across the toroidal surface.
	# Viewed at the default 3/4 angle so the waves read across the plane.
	"Ripple Pool": {
		"version": 1,
		"objects": [
			{
				"type": "PolyRipple",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"resolution": 256,
					"size": 10.0,
					"mesh_detail": 220,
					"propagation": 0.42,
					"damping": 0.997,
					"inject_amount": 0.22,
					"height_scale": 0.45,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"color_range": 0.8,
					"brightness": 1.1,
					"surface_roughness": 0.1,
					"surface_metallic": 0.55,
					"base_color": [0.08, 0.35, 0.65, 1.0],
					"rim_strength": 0.45,
					"rim_power": 3.0,
					"rim_color": [0.75, 0.9, 1.0, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.7,
					"strength": 4.0,
					"influence_color": [0.8, 0.95, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.03, 0.06, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 12.0
		}
	},

	# PolyInk showcase: rainbow ink in a dark tank. A hidden follow-mouse influence
	# drags the fluid and trails colour; left alone, the idle brushes keep it moving.
	# The field is rotated to face the default camera (yaw 0.6, pitch 0.5) so the ink
	# appears exactly under the cursor.
	"Ink Flow": {
		"version": 1,
		"objects": [
			{
				"type": "PolyInk",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 10.6,
					"height": 6.0,
					"flow_resolution": 192,
					"ink_resolution": 768,
					"pressure_passes": 20,
					"time_scale": 1.0,
					"swirl": 0.18,
					"drag": 0.25,
					"push": 1.0,
					"ink_amount": 0.6,
					"still_ink": 0.1,
					"fade": 0.3,
					"brush_size": 0.45,
					"idle_stir": 0.6,
					"ink_color": 0,
					"colormap": {"preset": 9, "offsets": [], "colors": []},
					"cycle_speed": 0.15,
					"base_color": [0.02, 0.02, 0.05, 1.0],
					"brightness": 1.2,
					"contrast": 1.0,
					"relief": 0.3
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [0.4, 0.8, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyPhysarum showcase: a slime mold growing out of a ring into a restless web of
	# glowing veins. The hidden follow-mouse influence is food the colony crawls toward;
	# switch it to Repel to poison it. Rotated to face the default camera like Ink Flow.
	"Slime Mold": {
		"version": 1,
		"objects": [
			{
				"type": "PolyPhysarum",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 10.6,
					"height": 6.0,
					"resolution": 720,
					"agents": 250,
					"start_shape": 0,
					"species": 1,
					"rivalry": 1.0,
					"speed": 1.2,
					"sensor_distance": 14.0,
					"sensor_angle": 45.0,
					"turn_angle": 25.0,
					"restlessness": 0.8,
					"renewal": 0.4,
					"evaporation": 3.0,
					"blur": 0.3,
					"influence_response": 1.0,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"gain": 0.3,
					"brightness": 1.2,
					"contrast": 1.0,
					"base_color": [0.01, 0.01, 0.02, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.0,
					"strength": 4.0,
					"influence_color": [1.0, 0.8, 0.4, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.02, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyTunnel showcases: endless flythroughs whose walls bulge toward the cursor (a
	# hidden follow-mouse influence). Turn on Audio Reactivity to surge on the beat.
	"Neon Tunnel": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 0,
					"curve": 1.0,
					"twist": 0.08,
					"view_distance": 24.0,
					"quality": 64,
					"sharpness": 0.5,
					"speed": 2.5,
					"spin": 4.0,
					"beat_speed_amount": 1.0,
					"bass_glow_amount": 1.0,
					"influence_response": 1.0,
					"colormap": {"preset": 7, "offsets": [], "colors": []},
					"color_speed": 0.05,
					"glow": 1.0,
					"brightness": 1.2,
					"contrast": 1.0,
					"base_color": [0.01, 0.01, 0.03, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.5,
					"strength": 3.0,
					"influence_color": [0.4, 0.8, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	"Fractal Corridor": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 2,
					"curve": 0.4,
					"twist": 0.05,
					"view_distance": 28.0,
					"quality": 64,
					"sharpness": 0.5,
					"speed": 1.5,
					"spin": 3.0,
					"beat_speed_amount": 1.0,
					"bass_glow_amount": 1.0,
					"influence_response": 1.0,
					"colormap": {"preset": 5, "offsets": [], "colors": []},
					"color_speed": 0.05,
					"glow": 1.0,
					"brightness": 1.2,
					"contrast": 1.0,
					"base_color": [0.01, 0.01, 0.03, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.5,
					"strength": 3.0,
					"influence_color": [0.4, 0.8, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# --- Ink, slime mold and tunnel variations ---------------------------------
	# Each has a hidden follow-mouse influence. The flat fields are 17 x 9.4 m, enough to
	# fill a 16:9 view at the default angle; missing params keep the class defaults.

	# Black and indigo ink on paper: PolyInk on a light background, with slow, wide
	# strokes.
	"Sumi Ink": {
		"version": 1,
		"objects": [
			{
				"type": "PolyInk",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 17.0,
					"height": 9.4,
					"swirl": 0.12,
					"drag": 0.6,
					"push": 0.8,
					"fade": 0.07,
					"ink_amount": 0.85,
					"brush_size": 0.4,
					"idle_stir": 0.5,
					"cycle_speed": 0.05,
					"brightness": 1.0,
					"contrast": 0.75,
					"relief": 0.0,
					"base_color": [0.93, 0.9, 0.83, 1.0],
					"colormap": {"preset": 0, "offsets": [0.0, 0.7, 1.0], "colors": [[0.02, 0.02, 0.03, 1.0], [0.05, 0.06, 0.12, 1.0], [0.12, 0.16, 0.38, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.93, 0.9, 0.83, 1.0],
			"bloom_enabled": false,
			"bloom_intensity": 0.0
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyInk folded by the PostFX kaleidoscope: every stroke becomes a turning flower.
	"Ink Mandala": {
		"version": 1,
		"objects": [
			{
				"type": "PolyInk",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 17.0,
					"height": 9.4,
					"swirl": 0.2,
					"fade": 0.06,
					"drag": 0.1,
					"push": 1.4,
					"ink_amount": 0.8,
					"brush_size": 0.8,
					"idle_stir": 1.0,
					"cycle_speed": 0.25,
					"brightness": 1.2,
					"colormap": {"preset": 9, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.3,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.02, 0.05, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"postfx": {
			"enabled": true,
			"kaleido_segments": 6.0,
			"kaleido_spin": 0.08,
			"vignette_amount": 0.3
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# Three PolyPhysarum species that follow their own kind and avoid the others.
	"Rival Colonies": {
		"version": 1,
		"objects": [
			{
				"type": "PolyPhysarum",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 17.0,
					"height": 9.4,
					"resolution": 720,
					"agents": 250,
					"start_shape": 2,
					"species": 3,
					"rivalry": 1.2,
					"speed": 1.2,
					"sensor_distance": 12.0,
					"sensor_angle": 45.0,
					"restlessness": 0.7,
					"renewal": 0.2,
					"evaporation": 3.0,
					"gain": 0.35,
					"brightness": 1.0,
					"contrast": 1.4,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.0, 0.5, 1.0, 1.0], [1.0, 0.25, 0.45, 1.0], [1.0, 0.75, 0.15, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.4,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.02, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.4
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# Fine, icy PolyPhysarum threads. The cursor is poison here: it melts a hole they grow
	# back into.
	"Frost Veins": {
		"version": 1,
		"objects": [
			{
				"type": "PolyPhysarum",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 17.0,
					"height": 9.4,
					"resolution": 900,
					"agents": 300,
					"start_shape": 2,
					"species": 1,
					"speed": 1.0,
					"sensor_distance": 8.0,
					"sensor_angle": 40.0,
					"turn_angle": 35.0,
					"restlessness": 0.9,
					"renewal": 0.7,
					"evaporation": 4.0,
					"gain": 0.4,
					"brightness": 1.3,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"base_color": [0.01, 0.02, 0.06, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 1.3,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.02, 0.06, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# The Organic PolyTunnel style: a slow drift through smooth glowing chambers.
	"Bone Cathedral": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 1,
					"curve": 0.7,
					"twist": 0.04,
					"view_distance": 26.0,
					"quality": 64,
					"sharpness": 0.5,
					"speed": 1.2,
					"spin": 2.0,
					"colormap": {"preset": 4, "offsets": [], "colors": []},
					"color_speed": 0.03,
					"glow": 0.9,
					"brightness": 1.2,
					"base_color": [0.0, 0.02, 0.03, 1.0]
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.8,
					"strength": 3.0,
					"influence_color": [1.0, 0.6, 0.25, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.0, 0.02, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyTunnel as a backdrop: a PolyBoids flock flying ahead of you, fleeing the cursor.
	"Warp Swarm": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 0,
					"curve": 1.4,
					"twist": 0.15,
					"view_distance": 26.0,
					"quality": 64,
					"sharpness": 0.5,
					"speed": 5.0,
					"spin": 8.0,
					"influence_response": 0.5,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.03, 0.05, 0.3, 1.0], [0.1, 0.35, 1.0, 1.0], [0.75, 0.25, 1.0, 1.0]]},
					"color_speed": 0.08,
					"glow": 0.8,
					"brightness": 0.9
				}
			},
			{
				"type": "PolyBoids",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 2500,
					"particle_lifetime": 20.0,
					"emitter_shape": 1,
					"emitter_extents": [1.6, 1.6, 1.6],
					"particle_shape": 2,
					"particle_size": 0.1,
					"initial_speed": 1.5,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"neighbor_radius": 1.4,
					"separation": 1.0,
					"alignment": 1.6,
					"cohesion": 2.6,
					"max_speed": 2.5,
					"wander_speed": 0.6,
					"drag": 0.3,
					"colormap": {"preset": 7, "offsets": [], "colors": []},
					"color_source": 3,
					"color_min": 0.0,
					"color_max": 2.5,
					"particle_brightness": 2.0
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 1.5,
					"strength": 5.0,
					"influence_color": [0.3, 0.7, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# Audio-reactive PolyTunnel: surges on the beat, glows with the bass. Turns audio on
	# when loaded, like Music Sphere.
	"Beat Tunnel": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 0,
					"curve": 0.6,
					"twist": 0.2,
					"view_distance": 28.0,
					"quality": 64,
					"sharpness": 0.5,
					"speed": 2.0,
					"spin": 10.0,
					"beat_speed_amount": 4.0,
					"bass_glow_amount": 2.5,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.0, 0.7, 0.9, 1.0], [0.45, 0.1, 0.9, 1.0], [1.0, 0.1, 0.5, 1.0]]},
					"color_speed": 0.12,
					"glow": 0.8,
					"brightness": 1.1
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.5,
					"strength": 3.0,
					"influence_color": [1.0, 0.5, 0.9, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6,
			"beat_bloom_amount": 1.5
		},
		"audio": {
			"enabled": true,
			"input_source": 0,
			"smoothing": 0.7,
			"bass_gain": 1.5,
			"mid_gain": 1.0,
			"treble_gain": 1.0,
			"beat_sensitivity": 1.25
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# --- end variations ---

	# --- Black hole ---
	# PolyBlackHole showcase: a hole with a fiery disc adrift among stars. The stars are
	# particles, so they are bent too. It glides after the cursor.
	"Black Hole": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 9000,
					"particle_lifetime": 60.0,
					"emitter_shape": 2,
					"emitter_extents": [22.0, 14.0, 22.0],
					"particle_shape": 0,
					"particle_size": 0.035,
					"initial_speed": 0.0,
					"gravity": [0.0, 0.0, 0.0],
					"turbulence": 0.0,
					"palette_enable_1": true,
					"palette_color_1": [1.0, 1.0, 1.0, 1.0],
					"palette_enable_2": true,
					"palette_color_2": [0.65, 0.78, 1.0, 1.0],
					"palette_enable_3": true,
					"palette_color_3": [1.0, 0.8, 0.6, 1.0],
					"particle_brightness": 1.8
				}
			},
			{
				"type": "PolyBlackHole",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"hole_size": 0.5,
					"disc_tilt": -20.0,
					"disc_roll": -8.0,
					"colormap": {"preset": 0, "offsets": [0.0, 0.45, 0.8, 1.0], "colors": [[0.25, 0.03, 0.01, 1.0], [0.95, 0.32, 0.05, 1.0], [1.0, 0.72, 0.35, 1.0], [1.0, 0.95, 0.85, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.0,
					"strength": 3.0,
					"influence_color": [1.0, 0.8, 0.5, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.004, 0.005, 0.012, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.35
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyBlackHole swallowing a PolyTunnel: the neon rings wrap around the hole.
	"Event Horizon": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 0,
					"curve": 0.8,
					"twist": 0.1,
					"view_distance": 26.0,
					"quality": 56,
					"sharpness": 0.5,
					"speed": 2.0,
					"spin": 5.0,
					"influence_response": 0.0,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.02, 0.1, 0.35, 1.0], [0.0, 0.5, 0.9, 1.0], [0.45, 0.2, 0.95, 1.0]]},
					"color_speed": 0.05,
					"glow": 0.8,
					"brightness": 0.9
				}
			},
			{
				"type": "PolyBlackHole",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"hole_size": 0.42,
					"lens_reach": 8.0,
					"disc_outer": 5.0,
					"disc_tilt": -14.0,
					"disc_roll": 18.0,
					"backdrop_distance": 10.0,
					"colormap": {"preset": 7, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.0,
					"strength": 3.0,
					"influence_color": [1.0, 0.8, 0.5, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# PolyBlackHole without its disc: a clean lens over a living slime mold web, which
	# makes the bending itself the show.
	"Gravity Lens": {
		"version": 1,
		"objects": [
			{
				"type": "PolyPhysarum",
				"position": [0.0, 0.0, 0.0],
				"rotation": [-28.648, 34.377, 0.0],
				"params": {
					"width": 17.0,
					"height": 9.4,
					"resolution": 720,
					"agents": 250,
					"start_shape": 2,
					"species": 1,
					"sensor_distance": 12.0,
					"sensor_angle": 45.0,
					"restlessness": 0.8,
					"renewal": 0.4,
					"evaporation": 3.0,
					"influence_response": 0.5,
					"gain": 0.35,
					"brightness": 1.1,
					"colormap": {"preset": 4, "offsets": [], "colors": []},
					"base_color": [0.0, 0.02, 0.03, 1.0]
				}
			},
			{
				"type": "PolyBlackHole",
				"position": [0.99, 0.96, 1.45],
				"params": {
					"hole_size": 0.32,
					"lens_reach": 8.0,
					"disc_density": 0.0,
					"backdrop_distance": 4.0,
					"ring_glow": 1.0,
					"colormap": {"preset": 4, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.99, 0.96, 1.45],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.0,
					"strength": 3.0,
					"influence_color": [1.0, 0.8, 0.5, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.0, 0.02, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 6.0
		}
	},

	# --- end black hole ---

	# --- Body of light ---
	# PolyBody showcase: a golden figure that throws sparks off fast limbs and evaporates
	# while still. Shows a demo dancer until OptiTrack skeleton 1 streams.
	"Body of Light": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBody",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"colormap": {"preset": 0, "offsets": [0.0, 0.4, 0.75, 1.0], "colors": [[0.35, 0.06, 0.02, 1.0], [0.95, 0.4, 0.08, 1.0], [1.0, 0.75, 0.35, 1.0], [1.0, 0.97, 0.88, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 0.9, 0.7, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.008, 0.012, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyBody as a ghost: loose, smoky light that rises off the body.
	"Spirit Dancer": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBody",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"flutter": 0.8,
					"fill": 0.6,
					"rim_light": 0.9,
					"count": 24000,
					"spark_amount": 4.0,
					"spark_speed": 0.8,
					"spark_life": 2.2,
					"spark_gravity": -0.6,
					"spark_stretch": 0.08,
					"spark_brightness": 1.4,
					"dissolve_amount": 1.0,
					"still_delay": 0.5,
					"drift": 0.6,
					"reform_speed": 3.0,
					"brightness": 1.1,
					"colormap": {"preset": 0, "offsets": [0.0, 0.45, 0.8, 1.0], "colors": [[0.05, 0.12, 0.5, 1.0], [0.15, 0.55, 1.0, 1.0], [0.55, 0.95, 1.0, 1.0], [0.95, 0.9, 1.0, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.2,
					"strength": 4.0,
					"influence_color": [0.8, 0.6, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.005, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyBody in front of a PolyTunnel, which it seems to dance through.
	"Tunnel Dancer": {
		"version": 1,
		"objects": [
			{
				"type": "PolyTunnel",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"style": 0,
					"curve": 0.5,
					"twist": 0.06,
					"view_distance": 26.0,
					"quality": 56,
					"sharpness": 0.4,
					"speed": 4.0,
					"spin": 3.0,
					"influence_response": 0.0,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.05, 0.02, 0.25, 1.0], [0.25, 0.05, 0.7, 1.0], [0.0, 0.45, 0.8, 1.0]]},
					"color_speed": 0.05,
					"glow": 0.6,
					"brightness": 0.7
				}
			},
			{
				"type": "PolyBody",
				"position": [0.459, -1.827, 0.671],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.2,
					"keep_centered": true,
					"count": 16000,
					"brightness": 2.0,
					"spark_amount": 4.0,
					"spark_gravity": 0.0,
					"colormap": {"preset": 7, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 0.8, 0.9, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# --- end body of light ---

	# --- Light painting ---
	# PolyLightPaint showcase: hands and feet paint neon strokes in the air around a dim
	# PolyBody dancer. Both follow OptiTrack skeleton 1, or the demo dancer.
	"Light Painting": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBody",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"count": 12000,
					"brightness": 0.45,
					"rim_light": 0.9,
					"spark_amount": 0.0,
					"dissolve_amount": 0.0,
					"influence_response": 0.0,
					"colormap": {"preset": 8, "offsets": [], "colors": []}
				}
			},
			{
				"type": "PolyLightPaint",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"hang_time": 9.0,
					"brush_width": 0.045,
					"hot_core": 0.25,
					"brightness": 1.3,
					"colormap": {"preset": 0, "offsets": [0.0, 0.33, 0.66, 1.0], "colors": [[1.0, 0.12, 0.35, 1.0], [1.0, 0.5, 0.08, 1.0], [0.1, 0.75, 1.0, 1.0], [0.45, 0.2, 1.0, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.008, 0.008, 0.014, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.4
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyLightPaint alone: wide, soft strokes from the hands that change colour, waver and
	# rise like smoke.
	"Smoke Signals": {
		"version": 1,
		"objects": [
			{
				"type": "PolyLightPaint",
				"position": [0.528, -3.2, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"brush_bones": "LHand, RHand",
					"brush_width": 0.13,
					"speed_width": 0.4,
					"steadiness": 0.4,
					"hang_time": 12.0,
					"drift": 0.8,
					"rise": 0.015,
					"color_mode": 1,
					"color_speed": 0.06,
					"softness": 1.0,
					"hot_core": 0.0,
					"opacity": 0.7,
					"brightness": 1.0,
					"colormap": {"preset": 9, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 1.2,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.025, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyLightPaint as ink: crisp calligraphy strokes on paper, red where the brush is fast.
	"Brush Dance": {
		"version": 1,
		"objects": [
			{
				"type": "PolyLightPaint",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"brush_width": 0.11,
					"speed_width": 0.85,
					"flat_nib": 0.8,
					"steadiness": 0.3,
					"hang_time": 7.0,
					"drift": 0.03,
					"color_mode": 2,
					"softness": 0.0,
					"hot_core": 0.0,
					"additive": 0.0,
					"brightness": 1.0,
					"opacity": 0.95,
					"colormap": {"preset": 0, "offsets": [0.0, 0.7, 1.0], "colors": [[0.03, 0.03, 0.05, 1.0], [0.08, 0.09, 0.2, 1.0], [0.7, 0.08, 0.06, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.93, 0.9, 0.83, 1.0],
			"bloom_enabled": false,
			"bloom_intensity": 0.0
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# --- end light painting ---

	# --- Body visuals ---
	# PolyEchoes showcase: copies of the dancer peel off and drift back through the rainbow.
	"Time Echoes": {
		"version": 1,
		"objects": [
			{
				"type": "PolyEchoes",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"colormap": {"preset": 9, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.008, 0.008, 0.016, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyLiquid showcase: a mirror-like metal dancer that flings off droplets.
	"Liquid Chrome": {
		"version": 1,
		"objects": [
			{
				"type": "PolyLiquid",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"metal": 1.0,
					"tint": 0.25,
					"colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.8,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.022, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.35
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyLiquid as glowing lava; droplets rise like a lava lamp.
	"Lava Dancer": {
		"version": 1,
		"objects": [
			{
				"type": "PolyLiquid",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"metal": 0.0,
					"blend": 0.13,
					"thickness": 1.15,
					"ripple": 0.6,
					"drop_gravity": -1.2,
					"drop_size": 0.07,
					"brightness": 1.3,
					"colormap": {"preset": 5, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.8,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.03, 0.008, 0.012, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.6
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyArmor showcase: icy shards cover the dancer and burst off fast limbs.
	"Crystal Knight": {
		"version": 1,
		"objects": [
			{
				"type": "PolyArmor",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.025, 0.04, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.45
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyStarBody showcase: the dancer as a constellation whose lines re-form as it moves.
	"Star Body": {
		"version": 1,
		"objects": [
			{
				"type": "PolyStarBody",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"brightness": 1.0,
					"colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 1.0,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.006, 0.008, 0.02, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.4
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyGrowth showcase: vines and flowers cover the dancer's calm limbs and break off fast ones.
	"Overgrown": {
		"version": 1,
		"objects": [
			{
				"type": "PolyGrowth",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"colormap": {"preset": 4, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.8,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.03, 0.035, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.35
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyWings showcase: pale feathers trail behind the dancer's arms.
	"Angel Wings": {
		"version": 1,
		"objects": [
			{
				"type": "PolyWings",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"wing_length": 0.85,
					"colormap": {"preset": 0, "offsets": [0.0, 0.5, 1.0], "colors": [[0.25, 0.4, 0.75, 1.0], [0.65, 0.8, 1.0, 1.0], [1.0, 0.97, 0.9, 1.0]]}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.012, 0.015, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.4
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyWings on fire: long loose feathers in front of a drizzle of sparks from PolyBody.
	"Phoenix": {
		"version": 1,
		"objects": [
			{
				"type": "PolyWings",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"wing_length": 1.0,
					"stiffness": 6.5,
					"bounce": 0.6,
					"soft_edges": 0.9,
					"glow": 1.4,
					"show_body": false,
					"colormap": {"preset": 5, "offsets": [], "colors": []}
				}
			},
			{
				"type": "PolyBody",
				"position": [0.528, -2.101, 0.772],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.5,
					"keep_centered": true,
					"count": 16000,
					"spark_gravity": -0.6,
					"spark_amount": 4.0,
					"dissolve_amount": 0.0,
					"colormap": {"preset": 7, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.006, 0.008, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.55
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyBond showcase: lightning joins two dancers, stronger the closer they come. Tracks
	# OptiTrack skeletons 1 and 2, or two demo dancers.
	"Energy Bond": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBond",
				"position": [0.42, -1.7, 0.614],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.0,
					"keep_centered": true,
					"colormap": {"preset": 7, "offsets": [], "colors": []},
					"partner_colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.025, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.5
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyBond as calm threads: many thin strands between the dancers.
	"Silk Threads": {
		"version": 1,
		"objects": [
			{
				"type": "PolyBond",
				"position": [0.42, -1.7, 0.614],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.0,
					"keep_centered": true,
					"strands": 9,
					"jagged": 0.0,
					"sag": 0.45,
					"spread": 0.3,
					"line_width": 0.006,
					"reach": 3.5,
					"flicker": 0.0,
					"brightness": 0.7,
					"colormap": {"preset": 7, "offsets": [], "colors": []},
					"partner_colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 0,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.03, 0.015, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.35
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# PolyMerge showcase: two bodies of light swap particles and colours when they come close.
	"Merging Bodies": {
		"version": 1,
		"objects": [
			{
				"type": "PolyMerge",
				"position": [0.42, -1.7, 0.614],
				"rotation": [-24.0, 34.377, 0.0],
				"params": {
					"source": 0,
					"body_scale": 2.0,
					"keep_centered": true,
					"colormap": {"preset": 7, "offsets": [], "colors": []},
					"partner_colormap": {"preset": 6, "offsets": [], "colors": []}
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true,
					"mode": 1,
					"radius": 0.9,
					"strength": 4.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0],
					"follow_mouse": true,
					"show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.008, 0.008, 0.014, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.45
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 5.0
		}
	},

	# --- end body visuals ---

	# PolyArc showcase: crackling lightning between three (hidden) influences over a
	# near-black room with strong bloom. Two static anchors keep a bolt arcing across
	# the bottom; the third follows the mouse, so a triangle of lightning re-forms and
	# morphs as you move the cursor. The arcs glow toward their endpoint colors.
	"Arc Storm": {
		"version": 1,
		"objects": [
			{
				"type": "PolyArc",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"max_distance": 0.0,
					"segments": 22,
					"jitter": 0.32,
					"width": 0.04,
					"flicker_hz": 26.0,
					"flicker": 0.45,
					"branches": 3,
					"branch_length": 0.45,
					"seed": 5,
					"colormap": {"preset": 6, "offsets": [], "colors": []},
					"brightness": 2.4,
					"opacity": 0.95,
					"base_color": [0.7, 0.85, 1.0, 1.0],
					"influence_tint": 0.6
				}
			},
			{
				"type": "Influence",
				"position": [-2.6, -1.4, 0.0],
				"params": {
					"enabled": true, "mode": 0, "radius": 1.2, "strength": 1.0,
					"influence_color": [0.5, 0.8, 1.0, 1.0], "show_visual": false
				}
			},
			{
				"type": "Influence",
				"position": [2.6, -1.4, 0.0],
				"params": {
					"enabled": true, "mode": 0, "radius": 1.2, "strength": 1.0,
					"influence_color": [0.7, 0.6, 1.0, 1.0], "show_visual": false
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 1.8, 0.0],
				"params": {
					"enabled": true, "mode": 0, "radius": 1.2, "strength": 1.0,
					"influence_color": [1.0, 1.0, 1.0, 1.0], "follow_mouse": true, "show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.02, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 1.1
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 8.5
		}
	},

	# Particle-to-mesh morph showcase: a cloud of particles emitted from a sphere
	# volume homes onto a procedural torus (morph_amount 0.9) with short tube trails
	# streaming in. A hidden follow-mouse REPEL influence lets you carve a temporary
	# dent in the shape that reforms as you drag. Dark room + bloom.
	"Particle Sculpt": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 6000,
					"particle_lifetime": 10.0,
					"emitter_shape": 1,
					"emitter_extents": [2.6, 2.6, 2.6],
					"emitter_size": 1.0,
					"particle_shape": 0,
					"particle_size": 0.035,
					"particle_size_curve": false,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.2,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.6,
					"flow_speed": 0.3,
					"turbulence": 1.2,
					"drag": 0.4,
					"flow_seed": 3,
					"colormap": {"preset": 9, "offsets": [], "colors": []},
					"color_source": 3,
					"color_min": 0.0,
					"color_max": 3.0,
					"particle_brightness": 1.6,
					"trails_enabled": true,
					"trail_length": 0.32,
					"trail_width": 0.018,
					"morph_shape": 2,
					"morph_amount": 0.9,
					"morph_speed": 6.0,
					"morph_size": 1.9
				}
			},
			{
				"type": "Influence",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"enabled": true, "mode": 1, "radius": 2.0, "strength": 3.0,
					"influence_color": [1.0, 0.5, 0.3, 1.0], "follow_mouse": true, "show_visual": false
				}
			}
		],
		"scene": {
			"bg_color": [0.01, 0.01, 0.03, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.9
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 7.0
		}
	},

	# Kaleidoscope PostFX showcase: an ordinary turbulent particle field folded into a
	# slowly-spinning 8-way mandala by the post pass. Any scene can be turned into this
	# by raising kaleido_segments in the Post FX section.
	"Kaleidoscope": {
		"version": 1,
		"objects": [
			{
				"type": "PolyParticles",
				"position": [0.0, 0.0, 0.0],
				"params": {
					"count": 5000,
					"particle_lifetime": 7.0,
					"emitter_shape": 1,
					"emitter_extents": [3.0, 3.0, 3.0],
					"particle_shape": 3,
					"particle_size": 0.06,
					"direction": [0.0, 1.0, 0.0],
					"initial_speed": 0.3,
					"spread": 1.0,
					"gravity": [0.0, 0.0, 0.0],
					"flow_scale": 0.7,
					"flow_speed": 0.5,
					"turbulence": 3.0,
					"drag": 0.4,
					"flow_seed": 11,
					"colormap": {"preset": 9, "offsets": [], "colors": []},
					"color_source": 3,
					"color_min": 0.0,
					"color_max": 3.5,
					"particle_brightness": 1.5
				}
			}
		],
		"scene": {
			"bg_color": [0.02, 0.01, 0.04, 1.0],
			"bloom_enabled": true,
			"bloom_intensity": 0.7
		},
		"postfx": {
			"enabled": true,
			"kaleido_segments": 8.0,
			"kaleido_spin": 0.18,
			"aberration_amount": 0.15
		},
		"camera": {
			"target": [0.0, 0.0, 0.0],
			"distance": 7.0
		}
	}
}
