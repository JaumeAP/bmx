# Broadcaster delivery profiles

This page maps the MXF delivery specifications of several broadcasters to the profiles bmx can produce. It is a
summary written for this repository: it quotes no specification text. The specifications themselves are kept
outside the repository, because they belong to their publishers.

Each row gives the rule that matters for the MXF file, whether bmx supports it today, and what is missing.

## Status

| Broadcaster and specification | Wrapper and video | Audio | Colour | bmx status |
|---|---|---|---|---|
| CBC Program Delivery, version 8 (January 2026), section 8.4 | MXF OP1a (SMPTE ST 378:2004); XDCAM HD422 50 Mbps preferred | Linear PCM, 24 bits, 48 kHz; track 1 left, track 2 right | BT.709 (HD) | Supported. `hd` profile with a two-channel WAVE and `-R`. No Dolby E is needed. |
| BSkyB Communications specification, version 1.0 | MXF OP1a; HD CAM SR tape and file delivery | 48 kHz, 24 bits. Tape: tracks 1-2 stereo, 3-4 Dolby E 5.1 main mix, 5-6 Dolby E 5.1 M&E, 7-8 Dolby E 5.1 sync sound, 9-10 Dolby E 5.1 music, 11-12 stereo narration. Dolby E dialnorm -23 dB | Not stated in the converted text | Not supported. RDD 9 (`hd`) accepts only 2, 4 or 8 tracks, so 12 tracks is refused. A 12-track XDCAM HD422 OP1a file needs a profile bmx does not have. |
| TV 2 Denmark technical specifications for delivery, 2024, section 5.1 | MXF OP1a; XAVC HD Intra class 100 CBG for HD; XDCAM HD422 long GOP allowed only by exception (interlaced is being phased out) | 24 bits. 10 discrete mono tracks in AES groups: 1-2 stereo Lt/Rt, 3-8 5.1 (or M&E on 3-4 for interlaced), 9-10 M&E. No Dolby E in this version | BT.709 (HD); HLG BT.2100 for HDR | Not supported. The `hd` and `uhd` profiles do not produce XAVC HD Intra class 100 CBG. The frame size for that class is not in the converted text. |
| Channel 4 DPP programme delivery, version 5.2 (AS-11 UK DPP) | AS-11 MXF | Not analysed | Not analysed | Out of scope of the Dolby E delivery script. bmx has an AS-11 helper (`AS11Helper`); this specification was not checked against it. |
| EBU R 123 (audio track allocation for file exchange) | Not applicable | Track allocation for 2 to 16 tracks | Not applicable | Reference only. Not read in this revision. |

## Corrections to earlier notes

1. The TV 2 Denmark 2024 specification uses discrete mono tracks in AES groups. It does not carry Dolby E. A search
   summary had said it puts Dolby E on tracks 3 and 4; that was wrong.
2. The CBC specification's audio requirement is PCM, not Dolby E. Its `hd` mapping is therefore a stereo file with
   no data tracks.

## What is missing to support the rest

1. XAVC HD Intra class 100 CBG (TV 2 Denmark): a video profile for the HD class, with its CBG frame size.
2. More than 8 audio tracks in an XDCAM HD422 OP1a file (BSkyB tape layout): RDD 9 is limited to 8, so the file must
   be OP1a without RDD 9.
3. AS-11 UK DPP (Channel 4): a separate wrapper, not the Dolby E delivery script.

Each item needs C++ work in bmx, and each needs a test file to check the output. None of them is implemented here.
