#!/bin/sh
# Wraps a video elementary stream and a multichannel WAVE of AES pairs into an MXF delivery file with raw2bmx,
# marking the pairs that carry Dolby E (or other SMPTE ST 337 data) as AES3 non-audio. Two profiles:
#
#   hd   RDD 9 (Sony XDCAM HD422 in MXF OP1a): MPEG-2 422P@HL 1080i video, 2, 4 or 8 audio tracks, 25 fps default.
#   uhd  MXF OP1a: AVC High 4:2:2 Intra video (the XAVC Intra class), up to 16 audio tracks, 50 fps default.
#
# Every WAVE channel becomes one mono track, in order. See docs/dolby_e_delivery.md.
set -eu

usage() {
    cat <<'EOF'
usage: dolby_e_delivery.sh hd|uhd -o OUTPUT.mxf -v VIDEO -a AUDIO.wav [options]

  hd|uhd              hd: raw2bmx -t rdd9 with --mpeg2lg_422p_hl_1080i video
                      uhd: raw2bmx -t op1a with --avc_high_422_intra video
  -o OUTPUT.mxf       output file (must not exist)
  -v VIDEO            raw video elementary stream for the profile
  -a AUDIO.wav        24-bit 48 kHz WAVE; channel N is track N
  -d PAIRS            comma-separated AES pairs (1-based) that carry Dolby E, e.g. 2 or 2,3,4 (default: none)
  -b BITS             Dolby E word length for the channel status: 16, 20 or 24 (default 20)
  -f RATE             frame rate (default 25 for hd, 50 for uhd)
  -t TIMECODE         start timecode hh:mm:ss:ff (default 00:00:00:00)
  -c CHANNELS         channel count of AUDIO.wav when it cannot be read from a plain RIFF header (RF64, BW64)
  -r RAW2BMX          raw2bmx binary (default: raw2bmx on PATH)
  -n                  print the raw2bmx command instead of running it
EOF
    exit 2
}

fail() {
    echo "dolby_e_delivery.sh: $*" >&2
    exit 2
}

[ $# -ge 1 ] || usage
profile=$1
shift
case $profile in
    hd) clip=rdd9; videoOption=--mpeg2lg_422p_hl_1080i; rate=25 ;;
    uhd) clip=op1a; videoOption=--avc_high_422_intra; rate=50 ;;
    -h | --help) usage ;;
    *) fail "profile must be hd or uhd" ;;
esac

output=
video=
audio=
pairs=
bits=20
timecode=00:00:00:00
channels=
raw2bmx=raw2bmx
dryRun=0
while getopts o:v:a:d:b:f:t:c:r:nh option; do
    case $option in
        o) output=$OPTARG ;;
        v) video=$OPTARG ;;
        a) audio=$OPTARG ;;
        d) pairs=$OPTARG ;;
        b) bits=$OPTARG ;;
        f) rate=$OPTARG ;;
        t) timecode=$OPTARG ;;
        c) channels=$OPTARG ;;
        r) raw2bmx=$OPTARG ;;
        n) dryRun=1 ;;
        *) usage ;;
    esac
done
[ -n "$output" ] && [ -n "$video" ] && [ -n "$audio" ] || usage
[ -f "$video" ] || fail "no video file: $video"
[ -f "$audio" ] || fail "no audio file: $audio"
[ -e "$output" ] && fail "output exists: $output"
case $bits in 16 | 20 | 24) ;; *) fail "-b must be 16, 20 or 24" ;; esac

# Channel count: the fmt chunk's channel field, found by walking the chunk headers of a RIFF, RF64 or BW64 file.
if [ -z "$channels" ]; then
    magic=$(dd if="$audio" bs=1 count=4 2>/dev/null)
    case $magic in RIFF | RF64 | BW64) ;; *) fail "$audio is not a WAVE file" ;; esac
    size=$(wc -c <"$audio" | tr -d ' ')
    at=12
    while [ $((at + 8)) -le "$size" ]; do
        name=$(dd if="$audio" bs=1 skip="$at" count=4 2>/dev/null)
        length=$(od -An -tu4 -j$((at + 4)) -N4 "$audio" | tr -d ' ')
        if [ "$name" = "fmt " ]; then
            channels=$(od -An -tu2 -j$((at + 10)) -N2 "$audio" | tr -d ' ')
            break
        fi
        at=$((at + 8 + length + length % 2))
    done
    [ -n "$channels" ] || fail "cannot read the channel count of $audio; give it with -c"
fi
case $profile in
    hd) case $channels in 2 | 4 | 8) ;; *) fail "RDD 9 takes 2, 4 or 8 audio tracks, not $channels" ;; esac ;;
    uhd) [ "$channels" -ge 1 ] && [ "$channels" -le 16 ] || fail "uhd takes 1...16 audio tracks, not $channels" ;;
esac

# Each Dolby E pair must exist and appear once.
marked=" "
for pair in $(echo "$pairs" | tr ',' ' '); do
    case $pair in '' | *[!0-9]*) fail "-d takes pair numbers such as 2,3" ;; esac
    [ "$pair" -ge 1 ] && [ $((pair * 2)) -le "$channels" ] || fail "pair $pair is not in a $channels-channel file"
    case $marked in *" $pair "*) fail "pair $pair given twice" ;; esac
    marked="$marked$pair "
done

# The WAVE is given twice: plain, then after --aes3-non-audio. Channels are numbered across the inputs, so channel
# c of the second copy is channels + c. Each track takes its channel from the copy its pair calls for.
map=
channel=0
while [ "$channel" -lt "$channels" ]; do
    source=$channel
    case $marked in *" $((channel / 2 + 1)) "*) source=$((channels + channel)) ;; esac
    map="$map${map:+;}$source"
    channel=$((channel + 1))
done

set -- "$raw2bmx" -t "$clip" -f "$rate" -y "$timecode" -o "$output" --track-map "$map" "$videoOption" "$video" \
    --wave "$audio"
if [ "$marked" != " " ]; then
    set -- "$@" --aes3-non-audio "$bits" --wave "$audio"
fi
if [ "$dryRun" -eq 1 ]; then
    printf '%s\n' "$*"
else
    "$@"
fi
