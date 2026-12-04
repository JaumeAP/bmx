# Dolby E delivery script

`dolby_e_delivery.sh` wraps a video elementary stream and a multichannel WAVE into an MXF file with `raw2bmx`: one
mono track per WAVE channel, in order, and the tracks named with `-m` marked as AES3 non-audio
(`--aes3-non-audio`), for SMPTE ST 337 data such as Dolby E. The script assigns nothing: which channel holds what,
and which tracks are data, is decided by whoever prepares the WAVE and calls it.

| Profile | Clip type | Video input | Audio tracks | Colour metadata |
|---|---|---|---|---|
| `hd` | `rdd9` (XDCAM HD422 in MXF OP1a) | `--mpeg2lg_422p_hl_1080i` | 2, 4 or 8 (RDD 9) | with `-R` only: BT.709 |
| `op1a-hd` | `op1a` (XDCAM HD422 in MXF OP1a, not RDD 9) | `--mpeg2lg_422p_hl_1080i` | as many as the WAVE has (BSkyB: 12) | with `-R` only: BT.709 |
| `uhd` | `op1a --aes-3 --kag-size-512 --system-item` (SMPTE RDD 32 structure) | `--avc_high_422_intra` (the XAVC Intra class) | as many as the WAVE has | with `-R` only: BT.2020, HLG |
| `xavc-hd` | `op1a` (XAVC HD Intra, class 100 CBG, 1920x1080) | `--avc_high_422_intra` with `-g SIZE` (required) | as many as the WAVE has (TV 2 Denmark: 10) | always: BT.709 |

`op1a-hd` and `xavc-hd` need a 24-bit WAVE; so does any profile with `-R`.

## ED2 (Dolby Atmos over Dolby E)

```sh
dolby_e_delivery.sh ed2 -o OUTPUT.mxf -a AUDIO.wav -b BITS [-r RAW2BMX] [-n]
```

`ed2` has no video. `AUDIO.wav` is a 4-channel, 48 kHz WAVE that holds the two AES3 pairs of an ED2 carrier: channels
1-2 are AES1 and channels 3-4 are AES2. The script writes two SMPTE ST 390 OP-Atom files, `OUTPUT_AES1.mxf` and
`OUTPUT_AES2.mxf` (`OUTPUT` must end in `.mxf`). ST 390 allows one essence track per OP-Atom file, so each pair goes
in its own companion file as one 2-channel sound track, marked AES3 non-audio (`--aes3-non-audio BITS`) with the
Dolby E sound coding label `urn:smpte:ul:060e2b34.04010101.04020202.03021c00` (`--sound-coding`). `-b` is required
and must not exceed the WAVE word length. `-v`, `-f`, `-m`, `-e`, `-g`, `-t` and `-R` are refused.

The Dolby ED2 technology brief says an ED2 stream has two substreams, Substream-1 on AES3 channels 1/2 and
Substream-2 on channels 3/4; this is the AES1/AES2 split the script uses. The brief says nothing about MXF, so the
choice of two OP-Atom files rests on ST 390 (one essence track per file) and on the Dolby E repository. The ED2
payload (the pairing of the substreams and its metadata) is not public. The script wraps a carrier that is already
encoded in the WAVE; it does not encode one, and it does not check that the WAVE holds ST 337 data.

MediaInfo 26.10 reads each output file as `OP-Atom`, `Dolby E`, `Clip (AES)`, 2 channels, 48 kHz, 24 bits. It reports
the timecode track's last frame as `01:03:59:24` for a 2 s file, which is the sound sample count read as frames at
25 fps; plain `raw2bmx -t op1a --clip-wrap` with a sound track shows the same, so it is not specific to `ed2`. The
timecode track's edit rate is the sound rate (48000) and its rounded timecode base is 25, so its duration of 96000 is
2 s in edit units, and `mxf2raw --info` reports 2 s; MediaInfo reads it with the base as the unit. FFmpeg 9.1 opens each
file as MXF, operational pattern OP-Atom, duration 2.000 s, timecode `00:00:00:00`, and decodes the track as
`pcm_s24le` 48 kHz 2 channels: FFmpeg does not read the sound coding label, so it does not report Dolby E.

```sh
dolby_e_delivery.sh hd|op1a-hd|uhd|xavc-hd -o OUTPUT.mxf -v VIDEO -a AUDIO.wav -f RATE [-m TRACKS -b BITS] [options]

# Print the raw2bmx command only
dolby_e_delivery.sh uhd -n -o out.mxf -v video.h264 -a audio.wav -f 50 -m 3-4 -b 20
```

Options: `-f` the video frame rate (required; `num`, `num/den`, `23976`, `2997`, `5994` or a decimal such as
`29.97`, `59.94`), `-m` the tracks to mark (1-based numbers and ranges, e.g. `3,4` or `3-8`), `-b` the
word length written in their channel status (16, 20 or 24; required with `-m`), `-e` the data's frame rate, which
must equal the video rate, or be half of it with 50, 59.94 or 60 video only (25 in 25 or 50p, 29.97 in 29.97 or
59.94p, 30 in 30 or 60p, 24 in 24p, 23.976 in 23.976p; 48p and 47.952p are refused; see the table in the docs),
`-g` (`uhd` and `xavc-hd`; required for `xavc-hd`) XAVC Intra CBG with the given coded frame size in bytes
(`raw2bmx --xavc-intra-cbg`; SMPTE RDD 32 Tables C.2 and C.3 for `uhd`, e.g. `1250304` for 4K Class 300, `1999872` for
4K Class 480; the `xavc-hd` size is not in this repository; without it the index is VBE, as for Intra VBR), `-t` the start timecode
(default `00:00:00:00`), `-c` the channel count when the WAVE header cannot be read, `-r` the `raw2bmx` binary,
`-n` dry run, `-R` RTVE MXF settings (RTVE technical specification of 07/07/2026, sections 1 and 2): colour
metadata (`hd`, `op1a-hd`: BT.709 primaries, coding equations and transfer; `uhd`: BT.2020 primaries and coding
equations, HLG transfer) and a required 24-bit WAVE. The output must not exist.

The script gives `raw2bmx` the WAVE twice, plain and after `--aes3-non-audio`, and builds a `--track-map` that takes
each marked track from the second copy. In an RDD 9 file every audio track is an AES3 element: unmarked tracks
carry the channel status byte `0x85` (professional, audio, 48 kHz) and marked ones `0x83` (non-audio, SMPTE ST 337 6.2; `0xA3` when unlocked) with the word
length. The `uhd` profile passes `--aes-3`, so the same holds there: every track is an AES3 element, PCM tracks
with `0x85` and Channel Status Mode `1` MINIMUM (RDD 32 Annex B).

To lint the script, `meta/setup-shellcheck-scratch.sh SCRATCH_DIR` installs the official ShellCheck release
binary (checked against its SHA-256) under `SCRATCH_DIR/tools` and prints its path:
`"$(meta/setup-shellcheck-scratch.sh "$SCRATCH")" meta/dolby_e_delivery/dolby_e_delivery.sh` gives no warning with
ShellCheck 0.11.0, even with `-o all`. The `ShellCheck` GitHub workflow runs the same binary with `-o all` on every
`meta/*.sh` script on each push and pull request.

The script checks the track count against RDD 9 and the track numbers against the channel count; it does not check
the video or that marked tracks really hold ST 337 data. A Dolby E carrier keeps its own frame rate inside a file of
twice that rate. Background and findings: [docs/dolby_e_delivery.md](../../docs/dolby_e_delivery.md).
