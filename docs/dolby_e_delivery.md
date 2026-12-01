# Dolby E in MXF deliveries

This fork adds `--aes3-non-audio <bits>` to `raw2bmx`: it marks the audio of the next input as non-PCM data
(SMPTE ST 337, such as a Dolby E carrier) in an AES3 audio descriptor, with a fixed channel status that says
professional, non-audio, 48 kHz and the given maximum word length (16, 20 or 24). It is available for the `op1a`
and `rdd9` clip types. The option applies to the input that follows it, so in a file that mixes PCM and Dolby E
only the Dolby E tracks carry the mark.

The script [meta/dolby_e_delivery](../meta/dolby_e_delivery/README.md) builds both deliveries below (`hd` and `uhd`)
from a video stream and a multichannel WAVE.

This page records what was found when building broadcast deliveries with it. The Dolby E carriers were 2-channel
24-bit WAVE files whose upper 20 bits hold the ST 337 bursts.

## HD: XDCAM HD422 in RDD 9 (OP1a)

```sh
raw2bmx -t rdd9 -f 25 -o out.mxf \
    --mpeg2lg_422p_hl_1080i video.m2v \
    --wave stereo.wav \
    --aes3-non-audio 20 --wave dolby_e_carrier.wav
```

* RDD 9 accepts 2, 4 or 8 audio tracks only. With 16 tracks `bmxtranswrap -t rdd9` warns
  `There are 16 audio tracks; RDD9 requires 2, 4, or 8 audio tracks`.
* RDD 9 writes every audio track as an AES3 element; only the tracks after `--aes3-non-audio` are marked
  non-audio.
* The audio is trimmed to the video duration. The last Dolby E frame is dropped when the carrier is one frame
  longer than the video; a decoder then holds back the end of the preceding frame (the last 71 samples in a
  test at 25 fps).
* `raw2bmx -t rdd9` refuses a clip with no sound track (`Require at least 1 sound track`).

## UHD: 16 mono tracks in OP1a with AVC High 4:2:2 Intra (XAVC Intra class)

When the AES pairs come as one 16-channel WAVE, the same file is given twice: once plain and once after
`--aes3-non-audio`. `--track-map` then takes each output track from the right copy. Input channels are numbered
across all inputs in order, so channel `n` of the second copy is `16 + n`. In this example pair 2 (tracks 3 and
4) is Dolby E and every other pair is PCM:

```sh
raw2bmx -t op1a -f 50 -o out.mxf \
    --track-map '0;1;18;19;4;5;6;7;8;9;10;11;12;13;14;15' \
    --avc_high_422_intra video.h264 \
    --wave audio16.wav \
    --aes3-non-audio 20 --wave audio16.wav
```

`--dump-track-map` prints the mapping. In the result, tracks 3 and 4 are AES3 elements (element type `0x03`) and
the others BWF (`0x01`); `mxf2raw -i` reports no warning.

* A Dolby E carrier keeps its own frame rate (here 25) inside a 50p file: Dolby E has no 50 or 60 frame rate.
  Whether a broadcaster accepts that is for its specification to say.
* `raw2bmx` warns `AVC support is work-in-progress`.

## What does not keep the mark: bmxtranswrap

Re-wrapping an audio-only MXF file that already carries AES3 non-audio tracks together with a video MXF file
(`bmxtranswrap -t op1a --group video.mxf audio.mxf`) does not give the same result:

* In OP1a the AES3 tracks come out as BWF tracks, so the non-audio mark is lost.
* With a 50p video and 25 fps audio the clip takes the audio's edit rate and the video track is dropped
  (`edit rate 50/1 does not equals clip edit rate 25/1`, `Ignoring track 0`).
* Inputs whose start timecodes differ need `--group`, otherwise it stops with
  `Timecode discontinuity between sequence track segments`.

Mark Dolby E with `raw2bmx --aes3-non-audio` from WAVE inputs instead.

## Checks

* `mxf2raw -i out.mxf` lists each track's `track_number`: `0x1610 03 nn` for AES3 elements, `0x1610 01 nn` for BWF
  ones (the third byte is the element type).
* `mxf2raw --ess-out prefix out.mxf` extracts each track's samples; a Dolby E track extracted this way holds the
  carrier as written.
