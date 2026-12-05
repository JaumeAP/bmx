# Requirements matrix

This page lists, for each standard or delivery specification this fork implements, the requirement in our own words,
the code that applies it, the test that checks it and the status. It quotes no specification text; the documents are
kept outside the repository. It complements [broadcaster-delivery-profiles.md](broadcaster-delivery-profiles.md) and
[dolby_e_delivery.md](dolby_e_delivery.md), which explain the rules; this page answers "is it enforced, and is it
tested".

Status values:

1. **Tested**: a test fails if the behaviour changes.
2. **Untested**: the code applies the rule, no test checks it.
3. **Not implemented**: the rule is known and not applied; the caller must supply it.
4. **Not read**: the document was not available, so the row is unverified.

Test names are the `ctest` names without the `bmx_` prefix. Code locations name the file and symbol, not line numbers.
Tests that live in pull requests not yet merged are marked with the pull request number.

## AES3 non-audio mark (SMPTE ST 337, ST 382, EBU Tech 3250)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 1 | Channel status byte 0 is `0x83` locked or `0xA3` unlocked (professional, non-audio, 48 kHz) | `OP1APCMTrack`, `RDD9PCMTrack`, `WaveMXFDescriptorHelper` | `aes3_non_audio_raw2bmx_op1a`, `aes3_non_audio_raw2bmx_rdd9`; `--locked false` in `raw2bmx_op1a` | Tested |
| 2 | Byte 2 gives the word length (16, 20, 24 bits) and byte 23 the CRCC (EBU Tech 3250 Appendix 1) | same | `aes3_non_audio_raw2bmx_op1a` (three lengths and the unlocked CRCC) | Tested |
| 3 | Channel Status Mode is FIXED, one entry per channel | same | `aes3_non_audio_raw2bmx_op1a`, `aes3_non_audio_bmxtranswrap` | Tested |
| 4 | Sound Essence Coding label written for non-PCM sound, OP-1A only | `raw2bmx --sound-coding`, `OP1APCMTrack` | `aes3_non_audio_sound_coding`, `opatom_aes3_non_audio` | Tested |
| 5 | Element type `03h` frame-wrapped, `04h` clip-wrapped AES3 | `OP1APCMTrack` | `opatom_aes3_non_audio`, `aes3_non_audio_delivery_audio` | Tested |
| 6 | The reader decodes the mark from byte 0 and byte 2 | `MXFFileReader`, `MXFSoundTrackInfo::aes3_non_audio` | `aes3_non_audio_bmxtranswrap` (a rewrap keeps the mark) | Tested |
| 7 | Clip types that cannot carry the mark refuse the option or warn | `ClipWriterTrack::SetAES3NonAudio`, `bmxtranswrap` | `aes3_non_audio_bmxtranswrap` (WAVE warning); refusal cases in `aes3_non_audio_refusals` (PR #56) | Warning tested; refusals pending PR #56 |
| 8 | A track that merges inputs with different marks is refused; an AS-11 file does not take the mark | `bmxtranswrap` | `aes3_non_audio_bmxtranswrap` (PR #58) | Pending PR #58 |

## SMPTE RDD 9 (MXF for Sony MPEG Long GOP)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 9 | 2, 4 or 8 audio tracks | library warning; `dolby_e_delivery.sh` refusal | `aes3_non_audio_delivery_refusals` (PR #56) | Untested on main |
| 10 | Frame rates 23.98p, 25p, 29.97p, 50i, 59.94i | script rate check | `aes3_non_audio_delivery_refusals` (PR #56) | Untested on main |
| 11 | PCM tracks carry channel status `0x85`, mode MINIMUM | `RDD9PCMTrack` | `aes3_non_audio_raw2bmx_rdd9` | Tested |
| 12 | Audio trimmed to the video duration | `raw2bmx` | none that compares a longer audio input with the video duration | Untested |

## SMPTE RDD 32 (XAVC in MXF), OP-1A structure

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 13 | KAG 512 and a CP system item in every content package | `OP1AFile` (`SetAddSystemItem`), `OP1AContentPackage` | `aes3_non_audio_raw2bmx_op1a_rdd32` | Tested |
| 14 | System Metadata Pack bitmap, rate, continuity count, timecode | `OP1AContentPackage` | `aes3_non_audio_raw2bmx_op1a_rdd32` | Tested |
| 15 | Field mark on the second frame of a pair above 30 Hz | `OP1AFile::SetFieldMark` | `aes3_non_audio_raw2bmx_op1a_rdd32_50p` | Tested |
| 16 | Package Metadata Set with the Body UMID | `OP1AFile` (`mAddBodyUMID`) | `aes3_non_audio_raw2bmx_op1a_rdd32` | Tested |
| 17 | Annex B channel status on every AES3 descriptor (`--aes-3`) | `OP1APCMTrack` | `aes3_non_audio_raw2bmx_op1a_rdd32` | Tested |
| 18 | XAVC Intra CBG: padded frames, CBE index with an empty entry array, essence in the header partition | `raw2bmx --xavc-intra-cbg`, libMXF `forceWriteEmptyIndexEntryArray` | `aes3_non_audio_raw2bmx_op1a_xavc_cbg` | Tested; no real Sony file compared |
| 19 | Coded frame sizes of the CBG operating points | the caller gives the size (`--xavc-intra-cbg <size>`, script `-g`) | none | Not implemented (size is not derived) |

## SMPTE ST 390 (OP-Atom)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 20 | OP-Atom label, closed and complete partitions, index in header and footer, one essence track | `OP1A_OP_ATOM_FLAVOUR`, `OP1AFile` | `opatom_pcm`, `opatom_aes3_non_audio` | Tested |
| 21 | Timecode tracks run at the timecode rate | `OP1AFile` | `aes3_non_audio_raw2bmx_opatom_timecode` | Tested |
| 22 | Incompatible options are refused | `raw2bmx`, `OP1AFile` | `opatom_refusals` (messages: PR #56) | Tested; messages pending PR #56 |

## ARD_ZDF_HDF01a / HDF01b (IRT)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 23 | Channel Status Mode 2 STANDARD; PCM `85 00 04 … 60`, Dolby E `83 00 04 … 39` | `RDD9PCMTrack`, `--ard-zdf-hdf` | `aes3_non_audio_raw2bmx_rdd9_ard_zdf_hdf`, `aes3_non_audio_delivery_ard` | Tested |
| 24 | Dolby E label written in this RDD 9 profile | `--ard-zdf-hdf` | `aes3_non_audio_raw2bmx_rdd9_ard_zdf_hdf` | Tested |
| 25 | 8 or 16 tracks, 25 fps, BT.709 | `dolby_e_delivery.sh` `ard-hdf` | `aes3_non_audio_delivery_ard` | Tested |
| 26 | Video bit rate 50 Mbit/s and GOP rules | none | none | Not implemented |
| 27 | Track allocation of the ARD/ZDF/ORF guideline | none | none | Not implemented |

## ARD_ZDF_XDF01 (IRT)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 28 | The whole specification | `--ard-zdf-xdf`, `ard-xdf` profile | `aes3_non_audio_delivery_ard` runs the profile | Not read: only the profile list was used |

## AMWA AS-11 UK DPP HD

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 29 | `as11op1a`, AVC-Intra Class 100 1080i/25, 4 or 16 PCM tracks, 24 bits | `as11-dpp` profile | `aes3_non_audio_delivery_as11`, `as11_avci` | Tested |
| 30 | Core, UK DPP and segmentation metadata, ShimName `UK DPP HD` | the script requires `-A`, `-U`, `-S` | `aes3_non_audio_delivery_as11` reads it back with `mxf2raw --as11` | Tested for presence |
| 31 | Metadata content and the audio layout against `AudioTrackLayout` | none | none | Not implemented |
| 32 | Channel 4 programme delivery document | none | none | Not read |

## RTVE technical specification (07/07/2026)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 33 | HD: RDD 9, 25 fps, 8 tracks, Dolby E on 5-8 or 3-8 at 20 bits and `-e 25` | `rtve-hd` | `aes3_non_audio_delivery_rtve` (refusals and both layouts) | Tested |
| 34 | UHD: 50 fps, 16 tracks, Dolby E on 3-4, BT.2020 and HLG | `rtve-uhd` | `aes3_non_audio_delivery_rtve` | Tested |
| 35 | Timecode from 00:00:00:00 | script `-t` check | `aes3_non_audio_delivery_rtve` | Tested |
| 36 | Loudness -23 LUFS, -1 dBTP; Dolby E metadata; 2 s and 10 s blacks; file names; video bit rate | none | none | Not implemented (outside bmx) |
| 37 | UHD video: XAVC Intra 300 CBG | `rtve-uhd` writes Intra VBR without `-g` | none | Open decision, see below |

## CBC, BSkyB and TV 2 Denmark

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 38 | CBC section 8.4: `hd -R`, 2 tracks, 24 bits, BT.709 | `hd` profile | none end to end; refusals in `aes3_non_audio_delivery_refusals` (PR #56) | Untested on main |
| 39 | BSkyB: `op1a-hd`, 12-track layout, Dolby E on 3-10 | `op1a-hd` profile | none | Untested |
| 40 | TV 2 Denmark 5.2: `xavc-hd`, 10 tracks, 25 or 50 fps, `-g` required | `xavc-hd` profile | refusals in `aes3_non_audio_delivery_refusals` (PR #56); no success path | Untested on main |
| 41 | BSkyB: SMPTE 436 ancillary track | `raw2bmx --anc` exists, the script does not pass it | none | Not implemented |
| 42 | TV 2 Denmark and CBC: package timecode tracks | `-t` sets the start | none | Untested |

## Group reader (this fork's addition, no standard)

| # | Requirement | Code | Test | Status |
|---|---|---|---|---|
| 43 | Sound at an integer fraction of the picture rate is split into group frames at the 48 kHz sequence | `MXFGroupReader::SplitMemberFrames` | `aes3_non_audio_group_split` (sound first, `--start 1`) | Tested |
| 44 | Each split part carries its own group position | `MXFGroupReader::SplitMemberFrames` | none (`mxf2raw` cannot show it) | Untested (PR #59) |

## Gaps found

Ordered by what a delivery would suffer.

1. **Rows 38-40 and 42:** the CBC, BSkyB and TV 2 Denmark profiles (`hd`, `op1a-hd`, `xavc-hd`) have no test that writes a file. A change to the script or to `raw2bmx` could break them without a test failing. Fix: one success-path case per profile in `test_aes3_non_audio.cmake`, checking the clip type, track count, rate and colour flags in the written file.
2. **Row 19:** the CBG coded frame size is not derived, so `xavc-hd` and a conforming `rtve-uhd` depend on a caller-supplied size. RDD 32 Tables C.2 and C.3 give the sizes; adding them needs those tables.
3. **Row 37:** `rtve-uhd` writes Intra VBR; RTVE does not say whether Class 300 must be CBG. A decision, not a bug.
4. **Rows 28 and 32:** two documents were never read (ARD_ZDF_XDF01, the Channel 4 delivery document). Those rows stay unverified until the documents are supplied.
5. **Row 12:** the trimming of audio to the video duration has no test.
6. **Rows 26, 27, 31, 36, 41:** known rules the script cannot see (bit rate, GOP, track content, loudness, metadata content, VANC). They are the caller's to supply; the profile documents say so.
7. **Row 44:** the per-part position of split frames has no test.
