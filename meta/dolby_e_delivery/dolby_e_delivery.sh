#!/bin/sh
# Wraps a video elementary stream and a multichannel WAVE into an MXF file with raw2bmx, one mono track per WAVE
# channel in order, and marks the chosen tracks as AES3 non-audio (SMPTE ST 337 data such as Dolby E). What each
# track carries is up to the caller. Two video profiles:
#
#   hd   raw2bmx -t rdd9 (RDD 9, XDCAM HD422 in MXF OP1a) with MPEG-2 422P@HL 1080i video; RDD 9 takes 2, 4 or 8
#        audio tracks.
#   uhd  raw2bmx -t op1a with AVC High 4:2:2 Intra video (the XAVC Intra class).
#
# See docs/dolby_e_delivery.md.
set -eu

usage() {
    cat <<'EOF'
usage: dolby_e_delivery.sh hd|uhd -o OUTPUT.mxf -v VIDEO -a AUDIO.wav -f RATE [options]

  hd|uhd              hd: raw2bmx -t rdd9 with --mpeg2lg_422p_hl_1080i video (2, 4 or 8 audio tracks)
                      uhd: raw2bmx -t op1a with --avc_high_422_intra video
  -o OUTPUT.mxf       output file (must not exist)
  -v VIDEO            raw video elementary stream for the profile
  -a AUDIO.wav        24-bit 48 kHz WAVE; channel N becomes track N
  -f RATE             frame rate, as raw2bmx -f takes it
  -m TRACKS           tracks (1-based) to mark as AES3 non-audio: a comma-separated list of numbers and ranges,
                      e.g. 3,4 or 3-8 (default: none)
  -b BITS             word length for the non-audio channel status: 16, 20 or 24 (required with -m)
  -t TIMECODE         start timecode hh:mm:ss:ff (default 00:00:00:00)
  -c CHANNELS         channel count of AUDIO.wav when its header cannot be read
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
    hd) clip=rdd9; videoOption=--mpeg2lg_422p_hl_1080i ;;
    uhd) clip=op1a; videoOption=--avc_high_422_intra ;;
    -h | --help) usage ;;
    *) fail "profile must be hd or uhd" ;;
esac

output=
video=
audio=
rate=
tracks=
bits=
timecode=00:00:00:00
channels=
raw2bmx=raw2bmx
dryRun=0
while getopts o:v:a:f:m:b:t:c:r:nh option; do
    case $option in
        o) output=$OPTARG ;;
        v) video=$OPTARG ;;
        a) audio=$OPTARG ;;
        f) rate=$OPTARG ;;
        m) tracks=$OPTARG ;;
        b) bits=$OPTARG ;;
        t) timecode=$OPTARG ;;
        c) channels=$OPTARG ;;
        r) raw2bmx=$OPTARG ;;
        n) dryRun=1 ;;
        *) usage ;;
    esac
done
[ -n "$output" ] && [ -n "$video" ] && [ -n "$audio" ] && [ -n "$rate" ] || usage
[ -f "$video" ] || fail "no video file: $video"
[ -f "$audio" ] || fail "no audio file: $audio"
[ -e "$output" ] && fail "output exists: $output"
if [ -n "$tracks" ]; then
    case $bits in 16 | 20 | 24) ;; *) fail "-m needs -b 16, 20 or 24" ;; esac
elif [ -n "$bits" ]; then
    fail "-b applies only with -m"
fi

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
case $channels in '' | *[!0-9]* | 0) fail "invalid channel count: $channels" ;; esac
if [ "$profile" = hd ]; then
    case $channels in 2 | 4 | 8) ;; *) fail "RDD 9 takes 2, 4 or 8 audio tracks, not $channels" ;; esac
fi

# The marked tracks: each must exist and appear once.
marked=" "
for item in $(echo "$tracks" | tr ',' ' '); do
    case $item in
        *-*) first=${item%-*}; last=${item#*-} ;;
        *) first=$item; last=$item ;;
    esac
    case "$first$last" in '' | *[!0-9]*) fail "-m takes track numbers and ranges such as 3,4 or 3-8" ;; esac
    [ "$first" -ge 1 ] && [ "$first" -le "$last" ] && [ "$last" -le "$channels" ] ||
        fail "tracks $item are not in a $channels-channel file"
    track=$first
    while [ "$track" -le "$last" ]; do
        case $marked in *" $track "*) fail "track $track given twice" ;; esac
        marked="$marked$track "
        track=$((track + 1))
    done
done

# The WAVE is given twice: plain, then after --aes3-non-audio. Channels are numbered across the inputs, so channel
# c of the second copy is channels + c. Each track takes its channel from the copy it calls for.
map=
channel=0
while [ "$channel" -lt "$channels" ]; do
    source=$channel
    case $marked in *" $((channel + 1)) "*) source=$((channels + channel)) ;; esac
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
