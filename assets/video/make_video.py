# Monte la vidéo promotionnelle avec l'éditeur vidéo de Blender (aucun autre logiciel).
#
# Entrées : montage.json (les plans filmés et leurs légendes), music.wav (make_music.py),
# titles/<langue>/ (make_titles.py). Chaque plan est recadré (crop : pixels retirés à gauche,
# en haut, à droite, en bas, pour enlever l'interface de Studio), agrandi pour remplir le 16:9,
# fondu avec le suivant, et sa légende apparaît en bas. L'image de fin termine la vidéo.
#
# Lancer depuis la racine du projet :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/video/make_video.py
#   ... -- en          (une seule langue)
#   ... -- en montage_test.json   (autre fichier de montage)
# Produit : assets/video/out/promo_<langue>.mp4 (1920 x 1080, H.264, AAC).

import json
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
W, H = 1920, 1080
FADE = 6  # images de fondu entre deux plans


def strips(ed):
    return ed.strips if hasattr(ed, "strips") else ed.sequences


def setup(fps, frames):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.resolution_percentage = 100
    sc.render.fps = fps
    sc.frame_start, sc.frame_end = 1, frames
    st = sc.render.image_settings
    if hasattr(st, "media_type"):
        st.media_type = "VIDEO"
    st.file_format = "FFMPEG"
    ff = sc.render.ffmpeg
    ff.format = "MPEG4"
    ff.codec = "H264"
    ff.constant_rate_factor = "NONE"  # débit fixe : Roblox conseille 15 Mb/s (100 Mo et 60 s au plus)
    ff.video_bitrate = 15000
    ff.minrate, ff.maxrate, ff.buffersize = 0, 16000, 2000
    ff.ffmpeg_preset = "GOOD"
    ff.gopsize = fps
    ff.audio_codec = "AAC"
    ff.audio_bitrate = 192
    ff.audio_channels = "STEREO"
    sc.view_settings.view_transform = "Standard"
    sc.sequence_editor_create()
    return sc


def fit(strip, crop, sw, sh, mode="fill"):
    """Recadre le plan, puis l'agrandit pour remplir 1920 x 1080 (fill : les bords trop larges
    sont coupés) ou pour y tenir en entier (contain : bandes noires, discrètes sur l'espace)."""
    l, t, r, b = crop
    strip.crop.min_x, strip.crop.max_x, strip.crop.max_y, strip.crop.min_y = l, r, t, b
    vw, vh = sw - l - r, sh - t - b
    s = (min if mode == "contain" else max)(W / vw, H / vh)
    strip.transform.scale_x = strip.transform.scale_y = s
    strip.transform.offset_x = -(l - r) / 2 * s
    strip.transform.offset_y = -(b - t) / 2 * s


def key_alpha(strip, pairs):
    for frame, value in pairs:
        strip.blend_alpha = value
        strip.keyframe_insert("blend_alpha", frame=frame)


def build(plan, lang, name):
    fps = plan["fps"]
    shots = plan["shots"]
    lengths = [round(s["duration"] * fps) for s in shots]
    end_len = round(plan["end_seconds"] * fps)
    total = sum(lengths) - FADE * (len(shots) - 1) + end_len
    sc = setup(fps, total)
    ed = sc.sequence_editor
    S = strips(ed)
    clips = Path(plan["clips_dir"])
    at = 1
    for k, (shot, n) in enumerate(zip(shots, lengths)):
        path = Path(shot["file"]) if Path(shot["file"]).is_absolute() else clips / shot["file"]
        ch = 1 + k % 2
        mv = S.new_movie(f"shot{k}", str(path), ch, at - round(shot["start"] * fps))
        src_fps = mv.fps if getattr(mv, "fps", 0) else fps
        mv.frame_offset_start = round(shot["start"] * fps)
        mv.frame_final_duration = n
        mv.frame_start = at - mv.frame_offset_start
        if abs(src_fps - fps) > 0.5:
            print(f"attention : {path.name} est à {src_fps:.0f} images/s (montage à {fps})")
        el = mv.elements[0] if hasattr(mv, "elements") and len(mv.elements) else None
        sw = el.orig_width if el and el.orig_width else W
        sh = el.orig_height if el and el.orig_height else H
        fit(mv, plan["crop"], sw, sh, plan.get("fit", "fill"))
        if k > 0:
            key_alpha(mv, [(at, 0.0), (at + FADE, 1.0)])
        vol = plan.get("game_audio", 0)
        if vol > 0:
            try:
                snd = S.new_sound(f"audio{k}", str(path), 5 + k % 2, int(at - mv.frame_offset_start))
                snd.frame_offset_start = mv.frame_offset_start
                snd.frame_final_duration = n
                snd.frame_start = mv.frame_start
                snd.volume = vol
            except RuntimeError:
                pass
        cap = HERE / "titles" / lang / f"cap_{k}.png"
        if shot.get("caption") and cap.exists():
            im = S.new_image(f"cap{k}", str(cap), 3, at + 4)
            im.frame_final_duration = n - 10
            im.blend_type = "ALPHA_OVER"
            key_alpha(im, [(at + 4, 0.0), (at + 10, 1.0), (at + n - 10, 1.0), (at + n - 6, 0.0)])
        at += n - FADE
    at += FADE
    endimg = S.new_image("end", str(HERE / "titles" / lang / "end.png"), 4, at - FADE)
    endimg.frame_final_duration = end_len + FADE
    key_alpha(endimg, [(at - FADE, 0.0), (at, 1.0)])
    music = S.new_sound("music", str(HERE / "music.wav"), 7, 1)
    music.volume = 0.8
    music.frame_final_duration = total
    for f, v in ((total - fps, 0.8), (total, 0.0)):
        music.volume = v
        music.keyframe_insert("volume", frame=f)
    out = HERE / "out"
    out.mkdir(exist_ok=True)
    sc.render.filepath = str(out / f"{name}.mp4")
    bpy.ops.render.render(animation=True)
    print(f"vidéo écrite : {out / name}.mp4 ({total / fps:.1f} s)")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    langs = [a for a in args if a in ("en", "fr")] or ["en", "fr"]
    files = [a for a in args if a.endswith(".json")]
    plan = json.loads((HERE / (files[0] if files else "montage.json")).read_text(encoding="utf-8"))
    for lang in langs:
        build(plan, lang, plan.get("name", "promo") + f"_{lang}")


main()
