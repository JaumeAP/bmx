# Dolby E delivery script

`dolby_e_delivery.sh` wraps a video elementary stream and a multichannel WAVE of AES pairs into an MXF delivery
file with `raw2bmx`, marking the pairs that carry Dolby E as AES3 non-audio (`--aes3-non-audio`). Every WAVE channel
becomes one mono track, in order.

| Profile | Clip type | Video input | Audio tracks | Default rate |
|---|---|---|---|---|
| `hd` | `rdd9` (XDCAM HD422 in MXF OP1a) | `--mpeg2lg_422p_hl_1080i` | 2, 4 or 8 | 25 |
| `uhd` | `op1a` | `--avc_high_422_intra` (the XAVC Intra class) | 1...16 | 50 |

```sh
# HD: pair 1 PCM, pairs 2-4 Dolby E (20-bit), 8 tracks
dolby_e_delivery.sh hd -o hd.mxf -v video.m2v -a audio8.wav -d 2,3,4

# UHD: 16 tracks, pair 2 Dolby E, every other pair PCM
dolby_e_delivery.sh uhd -o uhd.mxf -v video.h264 -a audio16.wav -d 2

# Print the raw2bmx command only
dolby_e_delivery.sh uhd -n -o uhd.mxf -v video.h264 -a audio16.wav -d 2
```

Options: `-d` the Dolby E pairs (1-based, comma-separated), `-b` the word length for the channel status (16, 20 or
24; default 20), `-f` the frame rate, `-t` the start timecode (default `00:00:00:00`), `-c` the channel count when
the WAVE header cannot be read, `-r` the `raw2bmx` binary, `-n` dry run. The output must not exist.

The script gives `raw2bmx` the WAVE twice, plain and after `--aes3-non-audio`, and builds a `--track-map` that takes
each Dolby E track from the marked copy. In an RDD 9 file every audio track is an AES3 element: PCM pairs carry the
channel status byte `0x85` (professional, audio, 48 kHz) and Dolby E pairs `0x87` (non-audio) with the word length.
In OP1a the Dolby E pairs are AES3 elements and the PCM pairs BWF elements.

The script checks the track count against the profile and the pair numbers against the channel count; it does not
check the video or that the marked pairs really hold ST 337 data. The Dolby E frame rate stays that of the carrier
(25 or 29.97) inside a 50p or 59.94p file. Background and findings: [docs/dolby_e_delivery.md](../../docs/dolby_e_delivery.md).
