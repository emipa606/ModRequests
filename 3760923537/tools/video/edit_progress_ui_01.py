import argparse
import json
import os
import shutil
import subprocess
import sys
from fractions import Fraction
from pathlib import Path


VIDEO_ID = "ui_01"
RAW_VIDEO_NAME = "ui_01_raw.mp4"
COVER_NAME = "ui_01_cover.png"
ASS_NAME = "progress_ui_01_subtitles.ass"
PLAN_NAME = "progress_ui_01_edit_plan.json"
PREVIEW_NAME = "progress_ui_01_preview_720p.mp4"
FINAL_NAME = "progress_ui_01_final_1080p.mp4"

MASTER_SIZE = (1920, 1080)
PREVIEW_SIZE = (1280, 720)
FPS = 30
AUDIO_RATE = 48000
INTRO_SECONDS = 18.0
FADE_SECONDS = 0.5


def parse_args():
    default_root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(
        description="Render the RimWorld shuttle UI progress video."
    )
    parser.add_argument("--project-root", default=str(default_root))
    parser.add_argument("--source-video", default=None)
    parser.add_argument("--cover-image", default=None)
    parser.add_argument("--output-dir", default=None)
    parser.add_argument("--ffmpeg", default=None)
    parser.add_argument("--ffprobe", default=None)
    parser.add_argument("--keep-tmp", action="store_true")
    return parser.parse_args()


def resolve_project_path(project_root, value):
    if value is None:
        return None
    path = Path(value)
    if path.is_absolute():
        return path
    return (project_root / path).resolve()


def candidate_tool_paths(project_root, name):
    return [
        project_root / "_DevMedia" / "ProgressVideos" / VIDEO_ID / "tmp" / "ffmpeg" / "bin" / (name + ".exe"),
        project_root / "tools" / "ffmpeg" / "bin" / (name + ".exe"),
    ]


def require_tool(name, explicit_path, project_root):
    if explicit_path:
        path = Path(explicit_path)
        if path.exists():
            return str(path)
        raise RuntimeError("Explicit {0} path does not exist: {1}".format(name, path))
    found = shutil.which(name)
    if found:
        return found
    for candidate in candidate_tool_paths(project_root, name):
        if candidate.exists():
            return str(candidate)
    raise RuntimeError(
        "{0} was not found. Install FFmpeg and make sure {0}.exe is on PATH, "
        "pass --{0}, or place it under _DevMedia/ProgressVideos/{1}/tmp/ffmpeg/bin.".format(
            name,
            VIDEO_ID,
        )
    )


def run_command(args):
    printable = " ".join(quote_arg(arg) for arg in args)
    print(printable)
    subprocess.run(args, check=True)


def quote_arg(value):
    text = str(value)
    if " " in text or "\t" in text:
        return '"' + text + '"'
    return text


def ffprobe_json(ffprobe, path):
    result = subprocess.run(
        [
            ffprobe,
            "-v",
            "error",
            "-print_format",
            "json",
            "-show_format",
            "-show_streams",
            str(path),
        ],
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    return json.loads(result.stdout)


def read_probe_summary(probe):
    video_stream = None
    audio_streams = []
    for stream in probe.get("streams", []):
        codec_type = stream.get("codec_type")
        if codec_type == "video" and video_stream is None:
            video_stream = stream
        elif codec_type == "audio":
            audio_streams.append(stream)

    if video_stream is None:
        raise RuntimeError("Source video has no video stream.")

    duration = None
    if "duration" in video_stream:
        duration = float(video_stream["duration"])
    elif probe.get("format", {}).get("duration"):
        duration = float(probe["format"]["duration"])
    if duration is None:
        raise RuntimeError("Unable to determine source video duration.")

    fps_text = video_stream.get("avg_frame_rate") or video_stream.get("r_frame_rate")
    fps_value = None
    if fps_text and fps_text != "0/0":
        fps_value = float(Fraction(fps_text))

    return {
        "width": int(video_stream.get("width", 0)),
        "height": int(video_stream.get("height", 0)),
        "duration": duration,
        "frame_rate": fps_text,
        "frame_rate_float": fps_value,
        "video_codec": video_stream.get("codec_name"),
        "audio_stream_count": len(audio_streams),
        "audio_codecs": [stream.get("codec_name") for stream in audio_streams],
        "has_audio": len(audio_streams) > 0,
    }


def ensure_dirs(root):
    raw_dir = root / "_DevMedia" / "ProgressVideos" / VIDEO_ID / "raw"
    output_dir = root / "_DevMedia" / "ProgressVideos" / VIDEO_ID / "output"
    tmp_dir = root / "_DevMedia" / "ProgressVideos" / VIDEO_ID / "tmp"
    raw_dir.mkdir(parents=True, exist_ok=True)
    output_dir.mkdir(parents=True, exist_ok=True)
    tmp_dir.mkdir(parents=True, exist_ok=True)
    return raw_dir, output_dir, tmp_dir


def copy_input(source, destination):
    if source is None:
        if destination.exists():
            return destination
        raise RuntimeError("Missing input source and no existing raw file: {0}".format(destination))
    if not source.exists():
        raise RuntimeError("Input does not exist: {0}".format(source))
    if source.resolve() == destination.resolve():
        return destination
    shutil.copy2(str(source), str(destination))
    return destination


def find_chinese_font():
    windir = Path(os.environ.get("WINDIR", "C:\\Windows"))
    font_dir = windir / "Fonts"
    candidates = [
        ("Microsoft YaHei", ["msyh.ttc", "msyh.ttf", "msyhbd.ttc"]),
        ("SimHei", ["simhei.ttf"]),
        ("Noto Sans CJK SC", ["NotoSansCJKsc-Regular.otf", "NotoSansSC-Regular.otf"]),
    ]

    for family, names in candidates:
        for name in names:
            if (font_dir / name).exists():
                return {
                    "family": family,
                    "file": str(font_dir / name),
                    "fonts_dir": str(font_dir),
                }

    return None


def ass_time(seconds):
    if seconds < 0:
        seconds = 0
    centiseconds = int(round(seconds * 100.0))
    cs = centiseconds % 100
    total_seconds = centiseconds // 100
    s = total_seconds % 60
    total_minutes = total_seconds // 60
    m = total_minutes % 60
    h = total_minutes // 60
    return "{0}:{1:02d}:{2:02d}.{3:02d}".format(h, m, s, cs)


def escape_ass_text(text):
    return text.replace("\n", r"\N")


def bgr(rgb):
    red, green, blue = rgb
    return "&H{0:02X}{1:02X}{2:02X}&".format(blue, green, red)


def make_ass(path, font_family, subtitles, badges):
    white = bgr((245, 248, 250))
    black_alpha = "&H92000000&"

    lines = [
        "[Script Info]",
        "ScriptType: v4.00+",
        "WrapStyle: 0",
        "ScaledBorderAndShadow: yes",
        "PlayResX: 1920",
        "PlayResY: 1080",
        "",
        "[V4+ Styles]",
        "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding",
        "Style: IntroCard,{0},38,{1},{1},&H00000000,{2},0,0,0,0,100,100,0,0,3,10,0,1,72,72,82,1".format(font_family, white, black_alpha),
        "Style: InfoCard,{0},46,{1},{1},&H00000000,{2},0,0,0,0,100,100,0,0,3,10,0,1,72,72,74,1".format(font_family, white, black_alpha),
        "Style: Badge,{0},32,{1},{1},&H00000000,{2},0,0,0,0,100,100,0,0,3,8,0,9,72,72,72,1".format(font_family, white, black_alpha),
        "",
        "[Events]",
        "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text",
    ]

    for entry in subtitles:
        start = ass_time(entry["start"])
        end = ass_time(entry["end"])
        text = escape_ass_text(entry["text"])
        style = entry.get("style", "InfoCard")
        lines.append("Dialogue: 1,{0},{1},{2},,0,0,0,,{3}".format(start, end, style, text))

    for badge in badges:
        lines.append(
            "Dialogue: 3,{0},{1},Badge,,0,0,0,,{2}".format(
                ass_time(badge["start"]),
                ass_time(badge["end"]),
                escape_ass_text(badge["text"]),
            )
        )

    path.write_text("\n".join(lines) + "\n", encoding="utf-8-sig")


def ffmpeg_filter_path(path):
    text = str(path).replace("\\", "/")
    text = text.replace(":", r"\:")
    text = text.replace("'", r"\'")
    return text


def scale_filter(width, height):
    return (
        "scale={0}:{1}:force_original_aspect_ratio=decrease,"
        "pad={0}:{1}:(ow-iw)/2:(oh-ih)/2:color=black,"
        "setsar=1,fps={2},format=yuv420p"
    ).format(width, height, FPS)


def clip_video_filter(width, height, speed, mask_dev):
    filters = []
    if abs(speed - 1.0) > 0.001:
        filters.append("setpts=PTS/{0:g}".format(speed))
    filters.append(scale_filter(width, height))
    return ",".join(filters)


def audio_filter(speed, has_audio):
    parts = []
    if has_audio and abs(speed - 1.0) > 0.001:
        remaining = speed
        while remaining > 2.0001:
            parts.append("atempo=2.0")
            remaining = remaining / 2.0
        if remaining < 0.5:
            parts.append("atempo=0.5")
        elif abs(remaining - 1.0) > 0.001:
            parts.append("atempo={0:g}".format(remaining))
    parts.append("aresample={0}".format(AUDIO_RATE))
    return ",".join(parts)


def render_intro(ffmpeg, cover, output):
    width, height = MASTER_SIZE
    vf = (
        "scale={0}:{1}:force_original_aspect_ratio=increase,"
        "crop={0}:{1},setsar=1,"
        "zoompan=z='min(1+on*0.00018,1.08)':d=1:s={0}x{1}:fps={2},"
        "drawbox=x=0:y=0:w=iw:h=ih:color=black@0.55:t=fill,"
        "format=yuv420p"
    ).format(width, height, FPS)
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-loop",
            "1",
            "-framerate",
            str(FPS),
            "-i",
            str(cover),
            "-f",
            "lavfi",
            "-t",
            "{0:.3f}".format(INTRO_SECONDS),
            "-i",
            "anullsrc=channel_layout=stereo:sample_rate={0}".format(AUDIO_RATE),
            "-filter_complex",
            "[0:v]{0}[v]".format(vf),
            "-map",
            "[v]",
            "-map",
            "1:a",
            "-t",
            "{0:.3f}".format(INTRO_SECONDS),
            "-shortest",
            "-c:v",
            "libx264",
            "-preset",
            "veryfast",
            "-crf",
            "18",
            "-c:a",
            "aac",
            "-b:a",
            "160k",
            "-r",
            str(FPS),
            "-pix_fmt",
            "yuv420p",
            str(output),
        ]
    )


def render_clip(ffmpeg, raw_video, output, start, end, speed, has_audio, mask_dev):
    width, height = MASTER_SIZE
    duration = end - start
    filter_complex = "[0:v]{0}[v]".format(clip_video_filter(width, height, speed, mask_dev))
    command = [
        ffmpeg,
        "-hide_banner",
        "-y",
        "-ss",
        "{0:.3f}".format(start),
        "-t",
        "{0:.3f}".format(duration),
        "-i",
        str(raw_video),
    ]
    if has_audio:
        filter_complex += ";[0:a]{0}[a]".format(audio_filter(speed, has_audio))
        command += [
            "-filter_complex",
            filter_complex,
            "-map",
            "[v]",
            "-map",
            "[a]",
        ]
    else:
        command += [
            "-f",
            "lavfi",
            "-t",
            "{0:.3f}".format(duration / speed),
            "-i",
            "anullsrc=channel_layout=stereo:sample_rate={0}".format(AUDIO_RATE),
            "-filter_complex",
            filter_complex,
            "-map",
            "[v]",
            "-map",
            "1:a",
            "-shortest",
        ]
    command += [
        "-c:v",
        "libx264",
        "-preset",
        "veryfast",
        "-crf",
        "18",
        "-c:a",
        "aac",
        "-b:a",
        "160k",
        "-r",
        str(FPS),
        "-pix_fmt",
        "yuv420p",
        str(output),
    ]
    run_command(command)


def render_freeze(ffmpeg, raw_video, tmp_dir, output, source_time, duration, name):
    frame_path = tmp_dir / "{0}.png".format(name)
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-ss",
            "{0:.3f}".format(source_time),
            "-i",
            str(raw_video),
            "-frames:v",
            "1",
            str(frame_path),
        ]
    )
    width, height = MASTER_SIZE
    vf = scale_filter(width, height)
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-loop",
            "1",
            "-framerate",
            str(FPS),
            "-i",
            str(frame_path),
            "-f",
            "lavfi",
            "-t",
            "{0:.3f}".format(duration),
            "-i",
            "anullsrc=channel_layout=stereo:sample_rate={0}".format(AUDIO_RATE),
            "-filter_complex",
            "[0:v]{0}[v]".format(vf),
            "-map",
            "[v]",
            "-map",
            "1:a",
            "-t",
            "{0:.3f}".format(duration),
            "-shortest",
            "-c:v",
            "libx264",
            "-preset",
            "veryfast",
            "-crf",
            "18",
            "-c:a",
            "aac",
            "-b:a",
            "160k",
            "-r",
            str(FPS),
            "-pix_fmt",
            "yuv420p",
            str(output),
        ]
    )


def render_black_tail(ffmpeg, output, duration):
    width, height = MASTER_SIZE
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-f",
            "lavfi",
            "-t",
            "{0:.3f}".format(duration),
            "-i",
            "color=c=black:s={0}x{1}:r={2}".format(width, height, FPS),
            "-f",
            "lavfi",
            "-t",
            "{0:.3f}".format(duration),
            "-i",
            "anullsrc=channel_layout=stereo:sample_rate={0}".format(AUDIO_RATE),
            "-map",
            "0:v",
            "-map",
            "1:a",
            "-c:v",
            "libx264",
            "-preset",
            "veryfast",
            "-crf",
            "18",
            "-c:a",
            "aac",
            "-b:a",
            "160k",
            "-pix_fmt",
            "yuv420p",
            str(output),
        ]
    )


def concatenate_segments(ffmpeg, tmp_dir, files, output):
    concat_list = tmp_dir / "concat_ui_01.txt"
    rows = []
    for file_path in files:
        normalized = str(file_path.resolve()).replace("\\", "/").replace("'", "'\\''")
        rows.append("file '{0}'".format(normalized))
    concat_list.write_text("\n".join(rows) + "\n", encoding="utf-8")
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-f",
            "concat",
            "-safe",
            "0",
            "-i",
            str(concat_list),
            "-c",
            "copy",
            str(output),
        ]
    )


def render_output(ffmpeg, master, ass_path, output, size, total_duration, is_final):
    width, height = size
    subtitle_path = ffmpeg_filter_path(ass_path)
    vf = (
        "{0},subtitles='{1}',"
        "fade=t=in:st=0:d={2:.3f},"
        "fade=t=out:st={3:.3f}:d={2:.3f},"
        "format=yuv420p"
    ).format(
        scale_filter(width, height),
        subtitle_path,
        FADE_SECONDS,
        max(total_duration - FADE_SECONDS, 0.0),
    )
    af = "volume=0.7,afade=t=in:st=0:d={0:.3f},afade=t=out:st={1:.3f}:d={0:.3f}".format(
        FADE_SECONDS,
        max(total_duration - FADE_SECONDS, 0.0),
    )
    crf = "18" if is_final else "21"
    bitrate = "192k" if is_final else "160k"
    run_command(
        [
            ffmpeg,
            "-hide_banner",
            "-y",
            "-i",
            str(master),
            "-vf",
            vf,
            "-af",
            af,
            "-c:v",
            "libx264",
            "-preset",
            "medium",
            "-crf",
            crf,
            "-c:a",
            "aac",
            "-b:a",
            bitrate,
            "-r",
            str(FPS),
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            str(output),
        ]
    )


def add_subtitle(subtitles, start, end, text, accent_prefix=None, style="InfoCard"):
    if end - start < 3.0:
        end = start + 3.0
    subtitles.append(
        {
            "start": round(start, 3),
            "end": round(end, 3),
            "text": text,
            "accent_prefix": accent_prefix,
            "style": style,
        }
    )


def build_timeline(source_duration):
    segments = []
    subtitles = []
    badges = []
    cursor = 0.0

    def append_segment(segment):
        nonlocal cursor
        segment["timeline_start"] = round(cursor, 3)
        cursor += segment["duration"]
        segment["timeline_end"] = round(cursor, 3)
        segments.append(segment)
        return segment

    intro = append_segment(
        {
            "id": "intro_cover",
            "type": "intro",
            "source_start": None,
            "source_end": None,
            "speed": 1.0,
            "duration": INTRO_SECONDS,
            "freeze": None,
            "mask_dev_area": False,
        }
    )
    add_subtitle(
        subtitles,
        intro["timeline_start"],
        intro["timeline_start"] + 3.0,
        "天工铸造 MKIII\n模块化武装穿梭机扩展\n当前开发进度展示：UI 与装配流程",
        style="IntroCard",
    )
    add_subtitle(
        subtitles,
        intro["timeline_start"] + 3.0,
        intro["timeline_start"] + 11.0,
        "这是天工铸造 MKIII 的穿梭机扩展。\n“鲲鹏”是天工集团研发部门下一代穿梭机计划的产物。\n它专为远程作战而打造，旨在成为一座坚不可摧的空中堡垒。\n它配备护盾系统和强大的近防武器系统，舱段与模块可以重新配置，以适应多种作战需求。",
        style="IntroCard",
    )
    add_subtitle(
        subtitles,
        intro["timeline_start"] + 11.0,
        intro["timeline_end"],
        "本 mod 支持中途加入，但不能中途删除。\n已有十多位好心的测试者在各自的 mod 环境中进行了测试，并根据他们的建议做了修改。\n目前代码开发已基本完成，等补上贴图就可以正式发布。",
        style="IntroCard",
    )

    seg1 = append_segment(
        {
            "id": "prerequisites",
            "type": "source",
            "source_start": 0.0,
            "source_end": 15.0,
            "speed": 1.0,
            "duration": 15.0,
            "freeze": {"source_time": 14.8, "duration": 0.7},
            "mask_dev_area": False,
        }
    )
    cursor += seg1["freeze"]["duration"]
    seg1["timeline_end"] = round(cursor, 3)

    append_segment(
        {
            "id": "first_console_open",
            "type": "source",
            "source_start": 15.0,
            "source_end": 35.0,
            "speed": 1.0,
            "duration": 20.0,
            "freeze": None,
            "mask_dev_area": False,
        }
    )

    seg3 = append_segment(
        {
            "id": "main_header",
            "type": "source",
            "source_start": 35.0,
            "source_end": 52.0,
            "speed": 1.0,
            "duration": 17.0,
            "freeze": {"source_time": 50.8, "duration": 0.8},
            "mask_dev_area": False,
        }
    )
    cursor += seg3["freeze"]["duration"]
    seg3["timeline_end"] = round(cursor, 3)

    append_segment(
        {
            "id": "construction_start",
            "type": "source",
            "source_start": 52.0,
            "source_end": 54.0,
            "speed": 1.0,
            "duration": 2.0,
            "freeze": None,
            "mask_dev_area": False,
        }
    )
    seg4b = append_segment(
        {
            "id": "construction_fast",
            "type": "source",
            "source_start": 54.0,
            "source_end": 91.0,
            "speed": 4.0,
            "duration": (91.0 - 54.0) / 4.0,
            "freeze": None,
            "mask_dev_area": False,
        }
    )
    badges.append(
        {
            "start": round(seg4b["timeline_start"], 3),
            "end": round(seg4b["timeline_end"], 3),
            "text": "×4 快进 / 建造过程",
        }
    )

    seg5 = append_segment(
        {
            "id": "module_slots_refresh",
            "type": "source",
            "source_start": 91.0,
            "source_end": 118.0,
            "speed": 1.0,
            "duration": 27.0,
            "freeze": {"source_time": 117.6, "duration": 0.9},
            "mask_dev_area": False,
        }
    )
    cursor += seg5["freeze"]["duration"]
    seg5["timeline_end"] = round(cursor, 3)

    segments.append(
        {
            "id": "tutorial_wait_deleted",
            "type": "deleted",
            "source_start": 118.0,
            "source_end": 121.5,
            "speed": None,
            "duration": 0.0,
            "freeze": None,
            "mask_dev_area": False,
            "timeline_start": round(cursor, 3),
            "timeline_end": round(cursor, 3),
        }
    )

    append_segment(
        {
            "id": "modules_and_cargo",
            "type": "source",
            "source_start": 121.5,
            "source_end": 162.0,
            "speed": 1.0,
            "duration": 40.5,
            "freeze": None,
            "mask_dev_area": False,
        }
    )

    settings_source_end = min(192.0, source_duration)
    settings_freeze_time = min(191.6, max(162.0, settings_source_end - 0.25))
    seg8 = append_segment(
        {
            "id": "cargo_and_settings",
            "type": "source",
            "source_start": 162.0,
            "source_end": settings_source_end,
            "speed": 1.0,
            "duration": settings_source_end - 162.0,
            "freeze": {"source_time": settings_freeze_time, "duration": 1.0},
            "mask_dev_area": False,
        }
    )
    cursor += seg8["freeze"]["duration"]
    seg8["timeline_end"] = round(cursor, 3)

    tail = append_segment(
        {
            "id": "fade_to_black",
            "type": "black",
            "source_start": None,
            "source_end": None,
            "speed": 1.0,
            "duration": 1.0,
            "freeze": None,
            "mask_dev_area": False,
        }
    )

    add_subtitle(
        subtitles,
        18.0,
        30.0,
        "前置：需要先研究对应科技，建筑入口位于奥德赛页面。",
    )
    add_subtitle(
        subtitles,
        33.0,
        39.0,
        "首次打开控制台会播放启动动画，也可以点击跳过。",
    )
    add_subtitle(
        subtitles,
        39.0,
        48.0,
        "装载、发射等常用功能被集中到顶部。",
    )
    add_subtitle(
        subtitles,
        48.0,
        65.0,
        "舱段可以按需配置，用于适应不同任务需求。",
    )
    add_subtitle(
        subtitles,
        65.0,
        73.0,
        "安装完成后，模块安装槽位会出现在右侧。",
    )
    add_subtitle(
        subtitles,
        73.0,
        84.5,
        "加速建造过程。",
    )
    add_subtitle(
        subtitles,
        85.0,
        101.0,
        "建造完成后，控制台会同步刷新舱段、槽位与系统状态。",
    )
    add_subtitle(
        subtitles,
        101.0,
        123.0,
        "模块安装会检查材料、槽位与兼容性限制。",
    )
    add_subtitle(
        subtitles,
        123.0,
        145.0,
        "主控页会集中显示装配状态与系统问题，方便快速定位缺失项。",
    )
    add_subtitle(
        subtitles,
        155.0,
        164.0,
        "可以设置某个货柜的装载方案。",
    )
    add_subtitle(
        subtitles,
        165.0,
        181.5,
        "设置页面可调节穿梭机，例如修改武器数值、改变颜色、调整数据刷新频率。",
    )

    return segments, subtitles, badges, round(tail["timeline_end"], 3)


def render_timeline(ffmpeg, raw_video, cover, tmp_dir, has_audio, source_duration):
    segments, subtitles, badges, total_duration = build_timeline(source_duration)
    rendered = []
    segment_index = 0

    intro_path = tmp_dir / "segment_{0:02d}_intro.mp4".format(segment_index)
    segment_index += 1
    render_intro(ffmpeg, cover, intro_path)
    rendered.append(intro_path)

    for segment in segments:
        if segment["type"] in ("intro", "deleted"):
            continue
        if segment["type"] == "black":
            path = tmp_dir / "segment_{0:02d}_{1}.mp4".format(segment_index, segment["id"])
            segment_index += 1
            render_black_tail(ffmpeg, path, segment["duration"])
            rendered.append(path)
            continue
        if segment["type"] != "source":
            continue

        path = tmp_dir / "segment_{0:02d}_{1}.mp4".format(segment_index, segment["id"])
        segment_index += 1
        render_clip(
            ffmpeg,
            raw_video,
            path,
            segment["source_start"],
            segment["source_end"],
            segment["speed"],
            has_audio,
            segment.get("mask_dev_area", False),
        )
        rendered.append(path)

        freeze = segment.get("freeze")
        if freeze:
            freeze_path = tmp_dir / "segment_{0:02d}_{1}_freeze.mp4".format(segment_index, segment["id"])
            segment_index += 1
            render_freeze(
                ffmpeg,
                raw_video,
                tmp_dir,
                freeze_path,
                freeze["source_time"],
                freeze["duration"],
                "freeze_{0}".format(segment["id"]),
            )
            rendered.append(freeze_path)

    return rendered, segments, subtitles, badges, total_duration


def write_edit_plan(path, plan):
    path.write_text(
        json.dumps(plan, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def file_info(ffprobe, path):
    probe = ffprobe_json(ffprobe, path)
    summary = read_probe_summary(probe)
    summary["path"] = str(path)
    summary["file_size_bytes"] = path.stat().st_size
    summary["file_size_mb"] = round(path.stat().st_size / (1024.0 * 1024.0), 2)
    return summary


def cleanup_tmp(tmp_dir):
    for child in tmp_dir.iterdir():
        if child.is_file() and child.name.startswith(("segment_", "freeze_", "concat_", "timeline_master")):
            child.unlink()


def main():
    args = parse_args()
    project_root = Path(args.project_root).resolve()
    raw_dir, default_output_dir, tmp_dir = ensure_dirs(project_root)
    output_dir = resolve_project_path(project_root, args.output_dir) or default_output_dir
    output_dir.mkdir(parents=True, exist_ok=True)

    raw_video = raw_dir / RAW_VIDEO_NAME
    raw_cover = raw_dir / COVER_NAME
    source_video = resolve_project_path(project_root, args.source_video)
    cover_image = resolve_project_path(project_root, args.cover_image) or (project_root / "About" / "preview.png")

    copy_input(source_video, raw_video)
    copy_input(cover_image, raw_cover)

    ffmpeg = require_tool("ffmpeg", args.ffmpeg, project_root)
    ffprobe = require_tool("ffprobe", args.ffprobe, project_root)

    font = find_chinese_font()
    if font is None:
        raise RuntimeError(
            "No Chinese subtitle font found. Install Microsoft YaHei, SimHei, "
            "or Noto Sans CJK SC before rendering."
        )

    source_probe = ffprobe_json(ffprobe, raw_video)
    source_summary = read_probe_summary(source_probe)
    if source_summary["duration"] < 191.5:
        raise RuntimeError(
            "Source video is shorter than the required 03:12.0 range: {0:.3f}s".format(
                source_summary["duration"]
            )
        )

    final_path = output_dir / FINAL_NAME
    preview_path = output_dir / PREVIEW_NAME
    ass_path = output_dir / ASS_NAME
    plan_path = output_dir / PLAN_NAME
    master_path = tmp_dir / "timeline_master_1080p.mp4"

    rendered, segments, subtitles, badges, total_duration = render_timeline(
        ffmpeg,
        raw_video,
        raw_cover,
        tmp_dir,
        source_summary["has_audio"],
        source_summary["duration"],
    )

    make_ass(ass_path, font["family"], subtitles, badges)
    concatenate_segments(ffmpeg, tmp_dir, rendered, master_path)
    render_output(ffmpeg, master_path, ass_path, final_path, MASTER_SIZE, total_duration, True)
    render_output(ffmpeg, master_path, ass_path, preview_path, PREVIEW_SIZE, total_duration, False)

    final_info = file_info(ffprobe, final_path)
    preview_info = file_info(ffprobe, preview_path)

    edit_plan = {
        "source_path": str(source_video) if source_video else None,
        "copied_raw_path": str(raw_video),
        "cover_path": str(raw_cover),
        "output_paths": {
            "preview_720p": str(preview_path),
            "final_1080p": str(final_path),
            "subtitles_ass": str(ass_path),
            "edit_plan_json": str(plan_path),
        },
        "ffprobe": {
            "source": source_summary,
            "preview": preview_info,
            "final": final_info,
        },
        "font": font,
        "segments": segments,
        "subtitles": subtitles,
        "badges": badges,
        "total_duration": total_duration,
        "render": {
            "video_codec": "H.264",
            "pixel_format": "yuv420p",
            "fps": FPS,
            "audio_volume": 0.7,
            "fade_in_seconds": FADE_SECONDS,
            "fade_out_seconds": FADE_SECONDS,
        },
    }
    write_edit_plan(plan_path, edit_plan)

    if not args.keep_tmp:
        cleanup_tmp(tmp_dir)

    print("")
    print("Preview: {0}".format(preview_path))
    print(
        "  resolution: {0}x{1}, duration: {2:.2f}s, size: {3:.2f} MB".format(
            preview_info["width"],
            preview_info["height"],
            preview_info["duration"],
            preview_info["file_size_mb"],
        )
    )
    print("Final: {0}".format(final_path))
    print(
        "  resolution: {0}x{1}, duration: {2:.2f}s, size: {3:.2f} MB".format(
            final_info["width"],
            final_info["height"],
            final_info["duration"],
            final_info["file_size_mb"],
        )
    )
    print("Chinese font detected: yes ({0})".format(font["family"]))
    print("ASS subtitles generated: yes ({0})".format(ass_path))


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as exc:
        print("Command failed with exit code {0}".format(exc.returncode), file=sys.stderr)
        sys.exit(exc.returncode)
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
