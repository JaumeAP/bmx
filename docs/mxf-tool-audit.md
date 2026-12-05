# MXF delivery audit: standards against MediaInfo and FFmpeg

Audit of 2026-12-05. MXF files written by `dolby_e_delivery.sh` (JaumeAP/bmx-broadcast-delivery,
`main` at `4aa4e71b`) for every profile, read with MediaInfo (MediaInfoLib v26.10) and ffprobe
(FFmpeg 9.1). All input is synthetic: bmx test essence for the picture, and 24-bit WAVE files whose
marked pairs carry an ST 337 burst preamble (Pa `0x6F872`, Pb `0x54E1F`, Pc data type 28 Dolby E,
Pd `0x2000`, 20-bit words in the upper bits) at every frame start with a zero payload. No real Dolby E
was used.

## Files

1. `hd_R`, `rtve_hd`, `op1a_hd`, `rtve_uhd`, `xavc_hd`, `ard_hdf`, `as11`, `audio` (with `-s`),
   `ed2_AES1` and `ed2_AES2`, `mca` (four mono tracks: `chM1`/`sgM`/`ggAPg`, `chADSSdc`/`sgADSS`/
   `ggAD`, `chL` and `chR` in `sgST`/`ggME`).
2. Controls, written by `raw2bmx` without the script: RDD 9 with PCM only, RDD 9 with the synthetic
   bursts, OP1a audio-only with PCM only.

## What the tools report

1. Container and timecode: both tools report OP1a (UL `0d010201.01010900`) for every profile and
   OP-Atom (UL `0d010201.10000000`) for ED2, with start timecode 00:00:00:00, as each profile
   requires.
2. Colour: both tools report BT.709 for HD and BT.2020 with HLG (`arib-std-b67`, `bt2020nc`) for
   `rtve-uhd`. The RDD 9 control written without the script has colour primaries `None` in
   MediaInfo: the script's explicit colour descriptors are needed.
3. AS-11: MediaInfo recognises the AS-11 Core, Segmentation and UKDPP sets. ffprobe does not show
   them.
4. Dolby E in ffprobe: every audio stream, marked or not, is `pcm_s24le`. FFmpeg ignores the Dolby E
   label and the ST 337 bursts: its MXF muxer has the Dolby E label commented out (`mxf.c:81`), so it
   reports `pcm_s24le`.
5. Dolby E in MediaInfo:
   1. The bursts are detected: `MuxingMode: SMPTE ST 337`, 20 bits, `Frame (AES)`, or `Clip (AES)`
      for ED2.
   2. Each AES pair is reported as one stream (`StreamOrder '3 / 4'`), so `rtve-uhd` lists 15 audio
      streams for 16 tracks. The file carries 16 tracks; this is display only.
   3. The format is reported as `AC-3`, not Dolby E, although Pc carries data type 28 (Dolby E in
      ST 338). Whether MediaInfo or the synthetic generator is at fault cannot be decided with a zero
      payload. Not verified.
6. MCA labels: MediaInfo names `L` and `R` but shows `chM1` and `chADSSdc` as raw UL fragments
   (`03020120`, `0D010801`). This matches `mca_labels_format.md` in bmx-broadcast-delivery: the
   SMPTE names are kept.
7. MediaInfo does not finish within 40 s on `hd_R`, `rtve_hd`, `ard_hdf` and `audio`. Controls: the
   RDD 9 file with PCM only finishes; the RDD 9 file with the synthetic bursts does not; OP1a with
   bursts (`op1a_hd`) finishes. The hang needs RDD 9 or audio-only OP1a together with zero-payload
   bursts. Whether real Dolby E triggers it is not shown.
8. ffprobe warnings (`Invalid frame dimensions 0x0`, `corrupted macroblock`) come from the synthetic
   test essence, not from bmx. The `rtve_uhd` picture is 1920x1080 because the test essence is
   1080: UHD resolution was not exercised.

## Decisions taken

1. The ARD CRC is computed MSB-first, as MediaInfo expects (`83 00 04`, CRC `0x39`); every other
   profile follows ST 337 and EBU Tech 3250.
2. The Dolby E essence label is written only with `-s`, `ard-hdf` and `ed2`; the other profiles use
   the PCM label with ST 337 bursts.
3. At 50p, Dolby E runs at 25 (2:1, RDD 19). `-e` above 30 is refused (RDD 33 Table 2).
4. The RTVE profiles imply `-R`, require a fixed track count (8 HD, 16 UHD) and marks in whole AES
   pairs (3-8 HD, 3-4 UHD).
5. MCA labels keep the SMPTE names even where MediaInfo does not translate them.
6. Broadcaster profiles are split: the Dolby E side lives in JaumeAP/dolby-e
   (`docs/standards/<broadcaster>/profiles`), the MXF side in this repository
   (`meta/dolby_e_delivery/profiles`).

## Verified and not verified

1. Run: the bmx CMake tests `delivery_rtve` and `delivery_audio`, the profile `wrap` commands, and
   the 11 MXF files plus 3 controls above through MediaInfo 26.10 and ffprobe.
2. Read from source only, not run: FFmpeg's uncompressed picture UL (byte 13 `0x00` against bmx
   `0x01`), the absence of MaxCLL/MaxFALL ULs, FFmpeg's `signal_standard` range 1-6
   (`ul_comparison_mediainfo_ffmpeg.md` in bmx-broadcast-delivery).
3. Open, needs a real Dolby E file: whether MediaInfo names it Dolby E rather than `AC-3`, and
   whether the RDD 9 hang repeats.
