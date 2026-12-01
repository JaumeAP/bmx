# Dolby E in MXF deliveries

This fork adds `--aes3-non-audio <bits>` to `raw2bmx`: it marks the audio of the next input as non-PCM data
(SMPTE ST 337, such as a Dolby E carrier) in an AES3 audio descriptor, with a fixed channel status that says
professional, non-audio, 48 kHz and the given maximum word length (16, 20 or 24). It is available for the `op1a`
and `rdd9` clip types. The option applies to the input that follows it, so in a file that mixes PCM and Dolby E
only the Dolby E tracks carry the mark.

The script [meta/dolby_e_delivery](../meta/dolby_e_delivery/README.md) builds both files below (`hd` and `uhd`)
from a video stream and a multichannel WAVE. Neither the script nor this page assigns tracks: what each track
carries, and which ones are data, is the caller's choice. Track numbers in the examples are placeholders.

This page records what was found when building such files. The data tracks tested held Dolby E carriers: 24-bit
samples whose upper 20 bits hold the ST 337 bursts.

## HD: XDCAM HD422 in RDD 9 (OP1a)

```sh
raw2bmx -t rdd9 -f RATE -o out.mxf \
    --mpeg2lg_422p_hl_1080i video.m2v \
    --wave pcm.wav \
    --aes3-non-audio 20 --wave data.wav
```

* RDD 9 accepts 2, 4 or 8 audio tracks only. With 16 tracks `bmxtranswrap -t rdd9` warns
  `There are 16 audio tracks; RDD9 requires 2, 4, or 8 audio tracks`.
* RDD 9 writes every audio track as an AES3 element; only the tracks after `--aes3-non-audio` are marked
  non-audio.
* The audio is trimmed to the video duration. The last Dolby E frame is dropped when the carrier is one frame
  longer than the video; a decoder then holds back the end of the preceding frame (the last 71 samples in a
  test at 25 fps).
* `raw2bmx -t rdd9` refuses a clip with no sound track (`Require at least 1 sound track`).

## Marking some tracks of one multichannel WAVE

`--aes3-non-audio` marks a whole input. When PCM and data channels share one N-channel WAVE, the same file is given
twice, once plain and once after `--aes3-non-audio`, and `--track-map` takes each output track from the right copy.
Input channels are numbered from 0 across all inputs in order, so track k (1-based) comes from channel `k - 1` of
the first copy when it is PCM and from channel `N + k - 1` of the second copy when it is data. For example, with
N = 4 and tracks 3 and 4 as data:

```sh
raw2bmx -t op1a -f RATE -o out.mxf \
    --track-map '0;1;6;7' \
    --avc_high_422_intra video.h264 \
    --wave audio.wav \
    --aes3-non-audio 20 --wave audio.wav
```

`--dump-track-map` prints the mapping. In OP1a the marked tracks are AES3 elements (element type `0x03`) and the
others BWF (`0x01`). The same was checked with 16 tracks; `mxf2raw -i` reports no warning.

## Frame rates of the data and the video

A Dolby E carrier has a frame rate of its own: 23.976, 24, 25, 29.97 or 30. Its frames stay aligned with the
pictures when the video runs at the same rate or at twice it, so that each Dolby E frame spans one or two whole
video frames. Every other pairing puts Dolby E frame boundaries inside pictures.

| Video | Data (Dolby E) | Samples per video frame | Samples per data frame | Ratio |
|---|---|---|---|---|
| 23.976 | 23.976 | 2002 | 2002 | 1:1 |
| 24 | 24 | 2000 | 2000 | 1:1 |
| 25 (25p, 50i) | 25 | 1920 | 1920 | 1:1 |
| 29.97 (29.97p, 59.94i) | 29.97 | 1601.6 | 1601.6 | 1:1 |
| 30 | 30 | 1600 | 1600 | 1:1 |
| 47.952p | 23.976 | 1001 | 2002 | 2:1 |
| 48p | 24 | 1000 | 2000 | 2:1 |
| 50p | 25 | 960 | 1920 | 2:1 |
| 59.94p | 29.97 | 800.8 | 1601.6 | 2:1 |
| 60p | 30 | 800 | 1600 | 2:1 |

At 29.97 and 59.94 the samples per frame are not whole: the 48 kHz audio follows the five-frame sequence 1602,
1601, 1602, 1601, 1602 per 29.97 frame. `raw2bmx -f` takes the video rate; the data keeps its own rate inside the
file. The delivery script checks the pairing when given the data rate (`-e`).

Every row was wrapped with a real 5.1+2 Dolby E carrier at the data rate (4 s; `hd` for 25 and 29.97, `uhd` for all
twelve): `mxf2raw -i` reports no warning, the edit rate is the video's, the data tracks are AES3 elements, the track
`mxf2raw --ess-out` extracts equals the carrier's channel sample for sample, and the Dolby E decoded from the MXF file
equals the decode of the source WAVE, except at the end, where the file is cut to the video's duration. Whether a
2:1 pairing is accepted is for the delivery specification to say.

## UHD: OP1a with AVC High 4:2:2 Intra (XAVC Intra class)

* `raw2bmx -t op1a --avc_high_422_intra` wraps the video; any number of audio tracks may follow.
* A Dolby E carrier keeps its own frame rate inside a file of twice that rate (see the table above).
* `raw2bmx` warns `AVC support is work-in-progress`.

## Re-wrapping MXF files: bmxtranswrap

`bmxtranswrap` joins an audio-only MXF file that already carries AES3 non-audio tracks with a video MXF file
(`bmxtranswrap -t op1a --group video.mxf audio.mxf`, or `-t rdd9`):

* A track keeps the non-audio mark of its input, with the word length its channel status states, in OP-1A and
  RDD 9 output. Other clip types cannot carry it: the track is written as PCM and a warning says so.
* `--aes3-non-audio <16|20|24>` marks every output sound track instead (OP-1A and RDD 9 only; refused otherwise).
* The reader (`MXFSoundTrackInfo::aes3_non_audio`) takes the mark from the first fixed channel status of an AES3
  audio descriptor: byte 0 with professional use and non-audio set; byte 2 `0x20`, `0x28` or `0x29` for 16, 20 or
  24 bits.
* With a 50p video and 25 fps audio the clip takes the audio's edit rate and the video track is dropped
  (`edit rate 50/1 does not equals clip edit rate 25/1`, `Ignoring track 0`): for a file whose video runs at twice
  the data rate, wrap from WAVE with `raw2bmx` (or the delivery script).
* Inputs whose start timecodes differ need `--group`, otherwise it stops with
  `Timecode discontinuity between sequence track segments`.

Checked: a 16-track OP-1A audio file and an 8-track one, each with one Dolby E pair, joined with 25 fps video into
OP-1A and RDD 9 files. The Dolby E tracks keep `0x87` and the word length, the PCM tracks stay `0x85` (RDD 9) or BWF
(OP-1A), every extracted track equals its input sample for sample, `mxf2raw -i` reports no warning, and a Dolby E
decoder gives the same output as from the input file.

## Checks

* `mxf2raw -i out.mxf` lists each track's `track_number`: `0x1610 03 nn` for AES3 elements, `0x1610 01 nn` for BWF
  ones (the third byte is the element type).
* `mxf2raw --ess-out prefix out.mxf` extracts each track's samples; a Dolby E track extracted this way holds the
  carrier as written.
