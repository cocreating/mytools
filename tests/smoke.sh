#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
for script in "$ROOT"/scripts/* "$ROOT"/scripts/lib/common.sh "$ROOT"/install.sh; do
  [ -f "$script" ] && bash -n "$script"
done
for command in img2webp ytdl vidglue videoglue vid2webm vid2gif videoWithoutAudio vidoptim vidglitch videoglitch vidcuts videocuts videoeffects vidfx videorandfram vidrandfram vid2audio wav2mp3 wav2tempo wavreverse wavpitch wavnorm wavfade wavtrim wavfx media-info thumloc webloc2md mytools mytools-guide mytools-doctor mytools-config; do
  bash "$ROOT/scripts/$command" --help >/dev/null
done
TEMP_CONFIG="$(mktemp -d)/config"
MYTOOLS_CONFIG_DIR="$(dirname "$TEMP_CONFIG")" MYTOOLS_CONFIG_FILE="$TEMP_CONFIG" bash "$ROOT/scripts/mytools-config" --init >/dev/null
[ -f "$TEMP_CONFIG" ]

# Test Short Code Sheets (mytools cs / cheatsheet) and guide output
CS_ALL="$(bash "$ROOT/scripts/mytools" cs)"
echo "$CS_ALL" | grep -q "SHORT CODE SHEET"
echo "$CS_ALL" | grep -q "wavnorm -m"

CS_AUDIO="$(bash "$ROOT/scripts/mytools-guide" cheatsheet audio)"
echo "$CS_AUDIO" | grep -q "AUDIO, WAV DSP & MP3 WORKFLOWS"

GUIDE_WAVNORM="$(bash "$ROOT/scripts/mytools" help wavnorm)"
echo "$GUIDE_WAVNORM" | grep -q "\-\-mp3"

if command -v ffmpeg >/dev/null 2>&1; then
  # Test locale decimal formatting in wav2tempo
  TEST_WAV="$(mktemp "${TMPDIR:-/tmp}/test_smoke_XXXXXX.wav")"
  TEST_IMG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/test_img2webp_XXXXXX")"
  TEST_VID="$(mktemp "${TMPDIR:-/tmp}/test_smoke_vid_XXXXXX.mp4")"
  TEST_VID_MUTE="$(mktemp "${TMPDIR:-/tmp}/test_smoke_mute_XXXXXX.mp4")"
  TEST_OUT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/test_out_XXXXXX")"
  trap 'rm -f "$TEST_WAV" "$TEST_VID" "$TEST_VID_MUTE"; rm -rf "$TEST_IMG_DIR" "$TEST_OUT_DIR"' EXIT

  ffmpeg -y -f lavfi -i "sine=frequency=440:duration=1" "$TEST_WAV" >/dev/null 2>&1
  DRY_OUTPUT="$(LC_ALL=de_DE.UTF-8 bash "$ROOT/scripts/wav2tempo" --bpm 116.20 -t 80 -n "$TEST_WAV")"
  echo "$DRY_OUTPUT" | grep -q "factor: 0.68846816"

  # Dry-run smoke tests for audio tools
  PITCH_OUT="$(bash "$ROOT/scripts/wavpitch" -s +2 -n "$TEST_WAV")"
  echo "$PITCH_OUT" | grep -q "Would create:"

  NORM_OUT="$(bash "$ROOT/scripts/wavnorm" -l -14 -n "$TEST_WAV")"
  echo "$NORM_OUT" | grep -q "Would create:"

  FADE_OUT_TXT="$(bash "$ROOT/scripts/wavfade" -i 0.1 -o 0.2 -n "$TEST_WAV")"
  echo "$FADE_OUT_TXT" | grep -q "Would create:"

  TRIM_OUT="$(bash "$ROOT/scripts/wavtrim" -t -50 -n "$TEST_WAV")"
  echo "$TRIM_OUT" | grep -q "Would create:"

  FX_OUT="$(bash "$ROOT/scripts/wavfx" --reverb room -n "$TEST_WAV")"
  echo "$FX_OUT" | grep -q "Would create:"

  # Dry-run and execution tests for mp3 output option across wav tools
  TEMPO_MP3="$(bash "$ROOT/scripts/wav2tempo" --bpm 120 -t 128 -m -n "$TEST_WAV")"
  echo "$TEMPO_MP3" | grep -q "\.mp3"

  REV_MP3="$(bash "$ROOT/scripts/wavreverse" -m -n "$TEST_WAV")"
  echo "$REV_MP3" | grep -q "\.mp3"

  PITCH_MP3="$(bash "$ROOT/scripts/wavpitch" -s +2 -m -n "$TEST_WAV")"
  echo "$PITCH_MP3" | grep -q "\.mp3"

  NORM_MP3="$(bash "$ROOT/scripts/wavnorm" -l -14 -m -n "$TEST_WAV")"
  echo "$NORM_MP3" | grep -q "\.mp3"

  FADE_MP3="$(bash "$ROOT/scripts/wavfade" -i 0.1 -o 0.2 -m -n "$TEST_WAV")"
  echo "$FADE_MP3" | grep -q "\.mp3"

  TRIM_MP3="$(bash "$ROOT/scripts/wavtrim" -t -50 -m -n "$TEST_WAV")"
  echo "$TRIM_MP3" | grep -q "\.mp3"

  FX_MP3="$(bash "$ROOT/scripts/wavfx" --reverb room -m -n "$TEST_WAV")"
  echo "$FX_MP3" | grep -q "\.mp3"

  # Actual execution test for MP3 creation with bitrate flag
  bash "$ROOT/scripts/wavpitch" -s +2 -m -b 256 -o "$TEST_OUT_DIR" "$TEST_WAV" >/dev/null
  [ -f "$TEST_OUT_DIR/$(basename "${TEST_WAV%.*}")-pitch+2semi.mp3" ]

  bash "$ROOT/scripts/wavreverse" --format mp3 -o "$TEST_OUT_DIR" "$TEST_WAV" >/dev/null
  [ -f "$TEST_OUT_DIR/$(basename "${TEST_WAV%.*}")-reversed.mp3" ]

  # Test M4A and AAC conversion to MP3 via wav2mp3 and mytools aliases
  TEST_AUDIO_DIR="$(mktemp -d "${TMPDIR:-/tmp}/test_audio_XXXXXX")"
  ffmpeg -y -f lavfi -i "sine=frequency=440:duration=1" -c:a aac -b:a 128k "$TEST_AUDIO_DIR/sample.m4a" >/dev/null 2>&1
  ffmpeg -y -f lavfi -i "sine=frequency=660:duration=1" -c:a aac -b:a 128k "$TEST_AUDIO_DIR/sample_clip.aac" >/dev/null 2>&1

  bash "$ROOT/scripts/wav2mp3" -b 192 -o "$TEST_OUT_DIR" "$TEST_AUDIO_DIR/sample.m4a" "$TEST_AUDIO_DIR/sample_clip.aac" >/dev/null
  [ -f "$TEST_OUT_DIR/sample.mp3" ]
  [ -f "$TEST_OUT_DIR/sample_clip.mp3" ]

  ALL_DRY="$(cd "$TEST_AUDIO_DIR" && bash "$ROOT/scripts/wav2mp3" -a -n)"
  echo "$ALL_DRY" | grep -q "sample.mp3"
  echo "$ALL_DRY" | grep -q "sample_clip.mp3"

  M4A_ALIAS_DRY="$(bash "$ROOT/scripts/mytools" m4a2mp3 -n "$TEST_AUDIO_DIR/sample.m4a")"
  echo "$M4A_ALIAS_DRY" | grep -q "sample.mp3"

  AAC_ALIAS_DRY="$(bash "$ROOT/scripts/mytools" aac2mp3 -n "$TEST_AUDIO_DIR/sample_clip.aac")"
  echo "$AAC_ALIAS_DRY" | grep -q "sample_clip.mp3"
  rm -rf "$TEST_AUDIO_DIR"

  if command -v cwebp >/dev/null 2>&1; then
    # Dry-run smoke test for img2webp with -width, -q, and -a
    ffmpeg -y -f lavfi -i color=c=blue:s=100x100:d=1 -vframes 1 "$TEST_IMG_DIR/test.png" >/dev/null 2>&1
    IMG_OUT="$(cd "$TEST_IMG_DIR" && bash "$ROOT/scripts/img2webp" -width 80 -q 90 -a -n)"
    echo "$IMG_OUT" | grep -q "test.png → .*test.webp"
    FWD_OUT="$(cd "$TEST_IMG_DIR" && bash "$ROOT/scripts/mytools" img2web -a -n 2>&1)"
    echo "$FWD_OUT" | grep -q "test.png → .*test.webp"
  fi

  # Create 1s test videos (one with audio, one muted with different dimensions)
  ffmpeg -y -f lavfi -i testsrc=duration=1:size=120x120:rate=15 -f lavfi -i sine=frequency=440:duration=1 -c:v libx264 -pix_fmt yuv420p -c:a aac "$TEST_VID" >/dev/null 2>&1
  ffmpeg -y -f lavfi -i testsrc=duration=1:size=80x120:rate=15 -c:v libx264 -pix_fmt yuv420p -an "$TEST_VID_MUTE" >/dev/null 2>&1

  # Smoke tests for vidglue (mixed audio + muted, blur fit, transition, layout)
  GLUE_OUT="$TEST_OUT_DIR/glued_blur.mp4"
  bash "$ROOT/scripts/vidglue" --reencode --fit blur -o "$GLUE_OUT" "$TEST_VID" "$TEST_VID_MUTE" >/dev/null
  [ -f "$GLUE_OUT" ]

  XFADE_OUT="$TEST_OUT_DIR/glued_xfade.mp4"
  bash "$ROOT/scripts/vidglue" -t fade --transition-duration 0.3 -o "$XFADE_OUT" "$TEST_VID" "$TEST_VID_MUTE" >/dev/null
  [ -f "$XFADE_OUT" ]

  LAYOUT_OUT="$TEST_OUT_DIR/glued_hstack.mp4"
  bash "$ROOT/scripts/vidglue" --layout hstack -o "$LAYOUT_OUT" "$TEST_VID" "$TEST_VID_MUTE" >/dev/null
  [ -f "$LAYOUT_OUT" ]

  # Smoke tests for vidglitch (presets, intensity, organic-burst, audio-glitch, osd)
  GLITCH_OUT="$(bash "$ROOT/scripts/vidglitch" --preset datamosh -I high --organic-burst --audio-glitch --osd -o "$TEST_OUT_DIR" "$TEST_VID")"
  echo "$GLITCH_OUT" | grep -q "Done: 1 video(s) glitched"

  # Smoke tests for vidcuts (freeze mode + film-burn + scratches + super8)
  CUT_OUT="$(bash "$ROOT/scripts/vidcuts" -p 25 --mode freeze --film-burn --scratches --super8 -o "$TEST_OUT_DIR" "$TEST_VID")"
  echo "$CUT_OUT" | grep -q "Done: 1 video(s) cut"

  # Smoke tests for videoeffects / vidfx
  VFX_OUT="$(bash "$ROOT/scripts/videoeffects" --preset cinema --letterbox 2.35 --bloom --mirror quad --speed 1.5 --fade-in 0.2 -o "$TEST_OUT_DIR" "$TEST_VID")"
  echo "$VFX_OUT" | grep -q "Done: 1 video(s) processed"

  VFX_ALIAS_OUT="$(bash "$ROOT/scripts/vidfx" --preset thermal --reverse -n "$TEST_VID")"
  echo "$VFX_ALIAS_OUT" | grep -q "Would create:"

  # Smoke tests for videorandfram / vidrandfram
  VRF_OUT="$(bash "$ROOT/scripts/videorandfram" -p jitter --rgb-split 6 --flash -o "$TEST_OUT_DIR" "$TEST_VID")"
  echo "$VRF_OUT" | grep -q "Done: 1 video(s) randomized"

  VRF_ALIAS_OUT="$(bash "$ROOT/scripts/vidrandfram" -p burst --audio stutter -n "$TEST_VID")"
  echo "$VRF_ALIAS_OUT" | grep -q "Would create:"

  # Test live media preview helper in common.sh
  PREVIEW_OUT="$(bash "$ROOT/scripts/lib/common.sh" --preview "$TEST_VID")"
  echo "$PREVIEW_OUT" | grep -q "Video Stream:"
fi

echo 'Smoke tests passed.'
