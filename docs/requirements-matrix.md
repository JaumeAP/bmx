# Requirements matrix

This page lists, for each standard or delivery specification this fork implements, the requirement in our own words,
where the requirement comes from, the code that applies it, the test that checks it and the status. It quotes no
specification text; the documents are kept outside the repository. It complements
[broadcaster-delivery-profiles.md](broadcaster-delivery-profiles.md) and [dolby_e_delivery.md](dolby_e_delivery.md),
which explain the rules; this page answers "where does the rule come from, is it enforced, and is it tested".

Every row was checked against the code and the tests of this tree (main at `7306faeb`) and, for the source column,
against public sources on 2026-12-05.

Source column. Each source carries a mark for how far it was verified:

1. **[P]** a public primary text was read.
2. **[S]** only a public secondary source (a broadcaster profile, a vendor guide, another implementation) was read.
3. **[C]** the clause is cited by this repository's own documents, from a copy read in an earlier session; it could
   not be re-verified online.
4. **[L]** a document supplied locally, not public.
5. **[N]** not found: the document is paywalled, unreadable or not public. No clause number is guessed.

Status column:

1. **Tested**: a test fails if the behaviour changes.
2. **Partly tested**: the test covers part of the row; the row says which part.
3. **Untested**: the code applies the rule, no test checks it.
4. **Not implemented**: the rule is known and not applied; the caller must supply it.
5. **Not read**: the document was not available, so the row is unverified.
6. **Pending**: the code or the test is in an open pull request, not on main.

Test names are the `ctest` names without the `bmx_` prefix. Code names the file and symbol, not line numbers.

## AES3 non-audio mark (SMPTE ST 337, ST 382, EBU Tech 3250)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 1 | Channel status byte 0 is `0x83` locked or `0xA3` unlocked: bit 0 professional, bit 1 non-audio, bit 5 unlocked, bits 6-7 48 kHz | Tech 3250 Fig. 5 [P]; ST 337 6.2 and ST 382 Table 5 [C] | `WaveMXFDescriptorHelper::UpdateFileDescriptor`, forwarded by `OP1APCMTrack::SetAES3NonAudio` and `RDD9PCMTrack::SetAES3NonAudio` | `aes3_non_audio_raw2bmx_op1a` (locked, and unlocked at 20 bits), `aes3_non_audio_raw2bmx_rdd9` | Partly tested: RDD 9 `--locked false` only warns and is untested |
| 2 | Byte 2 gives the word length (16, 20, 24 bits); byte 23 is the CRCC, x^8+x^4+x^3+x^2+1 preset to ones | CRCC: Tech 3250 Appendix 1 [P, title only; polynomial from a public AES3 copy, S]; byte 2 coding [N]; checked by computing the CRC, which gives `0x30`, `0xdb`, `0xb4` (and `0x60`, `0x39` of HDF01a [S]) | `WaveMXFDescriptorHelper::UpdateFileDescriptor` | `aes3_non_audio_raw2bmx_op1a` (three lengths and the unlocked CRCC `0xad`) | Tested |
| 3 | Channel Status Mode is FIXED (3) with one 24-byte entry per channel of the track | ST 382 9.3.5 Table 4 [C]; item tags 3D10 and 3D11 [S, libMXF data model]; FIXED value 3 [S, ExifTool] | `WaveMXFDescriptorHelper::UpdateFileDescriptor` | `aes3_non_audio_raw2bmx_op1a`, `aes3_non_audio_raw2bmx_rdd9`; the two-channel case in `aes3_non_audio_bmxtranswrap` (PR #58) | Partly tested: mono tracks only on main; multi-channel pending PR #58 |
| 4 | Sound Essence Compression (3D06) carries a Labels Register label for non-PCM sound: written in OP-1A (also OP-Atom) and in the ARD ZDF HDF RDD 9 profile; plain RDD 9 warns and omits it; AS-02, Avid, D10 and WAVE refuse; bmxtranswrap does not copy it | ST 382 7.2.1 [C]; item name and tag [S, libMXF]; the Dolby E label `060e2b34.04010101.04020202.03021c00` [S, HDF01a] | `raw2bmx --sound-coding`, `ClipWriterTrack::SetSoundEssenceCoding`, `WaveMXFDescriptorHelper` | `aes3_non_audio_sound_coding` (OP-1A, RDD 9 omits, no copy), `opatom_aes3_non_audio`, `aes3_non_audio_raw2bmx_rdd9_ard_zdf_hdf` | Partly tested: the refusals for AS-02, Avid, D10 and WAVE are untested |
| 5 | AES3 element type `03h` frame-wrapped, `04h` clip-wrapped | ST 382 Table 1 [C]; values [S, search summary of the key table] | `OP1APCMTrack::SetAES3Mapping`, `RDD9PCMTrack`, `WaveMXFDescriptorHelper` (container label) | `opatom_aes3_non_audio` (`04h`), `aes3_non_audio_delivery_audio` (`03h`), `aes3_non_audio_raw2bmx_op1a_rdd32` | Partly tested: `03h` in RDD 9 is not asserted |
| 6 | The reader takes the mark from byte 0 (professional and non-audio) and decodes the word length from byte 2 | Tech 3250 byte 2 coding [N]; as decoded by this fork | `MXFFileReader`, `MXFSoundTrackInfo::aes3_non_audio`, `mxf2raw -i` | `aes3_non_audio_sound_coding` (`mxf2raw -i` shows 20), `aes3_non_audio_bmxtranswrap` (16 survives a rewrap) | Partly tested: 24 bits and the ARD byte 2 are not read back |
| 7 | `--aes3-non-audio` takes 16, 20 or 24 and is refused where the clip type cannot carry it; bmxtranswrap keeps an input's mark in OP-1A and RDD 9 and warns where it cannot | this fork's behaviour | `ClipWriterTrack::SetAES3NonAudio`, `raw2bmx`, `bmxtranswrap` | warning: `aes3_non_audio_bmxtranswrap`; refusals: `aes3_non_audio_refusals` (PR #56) | Partly tested: refusals pending PR #56; an OP-1A or RDD 9 non-PCM track is silently left unmarked (untested) |
| 8 | A track that merges inputs with different marks is refused; an AS-11 output drops an input's mark with a warning (the option still sets it) | this fork's behaviour; AS-11 shims specify PCM audio [S, DPP, ITV] | `bmxtranswrap` (PR #58) | `aes3_non_audio_bmxtranswrap` (PR #58) | Pending PR #58 |
| 9 | `bmxtranswrap --aes3-non-audio` marks every output sound track | this fork's behaviour | `bmxtranswrap` | `aes3_non_audio_bmxtranswrap` | Tested |

## SMPTE RDD 9 (MXF for Sony MPEG Long GOP)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 10 | 2, 4 or 8 audio tracks | RDD 9 5.4.1.1 [C]; 2, 4 or 8 single-channel tracks [S, AWS XDCAM RDD9 profile]; RDD 9 text [N] | library warning `RDD9File`; script refuses on `hd` only (`ard-hdf` takes 8 or 16, `rtve-hd` 8) | refusal of 6 tracks in `aes3_non_audio_delivery_refusals` (PR #56) | Pending PR #56 |
| 11 | HD422 1920x1080 rates 23.98p, 25p, 29.97p, 50i, 59.94i: `-f` is 24000/1001, 25 or 30000/1001 | RDD 9 Annex C [C]; same list [S, HDF01a Signal Standard 4]; 1080 HD422 rates [S, AWS] | script rate check on `hd` | refusal of `-f 50` only (PR #56) | Pending PR #56; no success path for 24000/1001 or 30000/1001 |
| 12 | PCM tracks carry channel status byte 0 `0x85` and mode MINIMUM | RDD 9 Annex C [C]; `0x85` as byte 0 of the fixed data [S, HDF01a]; RDD 9 text [N] | `WaveMXFDescriptorHelper::UpdateFileDescriptor` (RDD 9 branch) | `aes3_non_audio_raw2bmx_rdd9` asserts `0x85`; MINIMUM is asserted only for OP-1A in `aes3_non_audio_raw2bmx_op1a_rdd32` | Partly tested: MINIMUM for RDD 9 is untested |
| 13 | The file runs for the shortest input (or `--dur`): a longer audio input is cut at the picture end | none: behaviour of `raw2bmx` | `raw2bmx` write loop | none (all tests use equal 24-frame inputs) | Untested |

## SMPTE RDD 32 (XAVC in MXF), OP-1A structure

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 14 | KAG 512 (`--kag-size-512`) and a CP system item (`--system-item`) in every content package; neither implies the other | RDD 32 7.1 [C]; RDD 32 text [N] (paywalled) | `OP1AFile`, `OP1AContentPackage` | `aes3_non_audio_raw2bmx_op1a_rdd32` (KAG in the header partition pack, 24 system items) | Tested |
| 15 | System Metadata Pack: bitmap, content package rate, continuity count, creation date, timecode | RDD 32 5.3, ST 385, ST 326 [C]; [N] | `OP1AContentPackage::WriteSystemItem`, `get_system_item_cp_rate` | `aes3_non_audio_raw2bmx_op1a_rdd32`, `..._rdd32_50p` (UL, zero creation date, first-pair timecode) | Partly tested: bitmap, rate and continuity count are not asserted |
| 16 | Field mark on the second frame of a pair above 30 Hz (hours byte bit 7 at 50 Hz, seconds byte bit 7 at 60 Hz) | RDD 32 5.3.3 [C]; [N] | `encode_smpte_timecode`, `OP1AFile::SetFieldMark` | `aes3_non_audio_raw2bmx_op1a_rdd32_50p` | Partly tested: 59.94p and 60p are untested |
| 17 | Package Metadata Set with the Body UMID (material package UMID as extended UMID, zero Source Pack); only the `--system-item` flavour writes it | RDD 32 5.3.4 [C]; ER 0998 4.5.3.3 [C]; [N] | `OP1AFile` (`mAddBodyUMID`), `OP1AContentPackage` | `aes3_non_audio_raw2bmx_op1a_rdd32` (tag `0x83`, length 64, `0x33`, zero Source Pack) | Partly tested: that the UMID is the material package's is not proved |
| 18 | `--aes-3`: Annex B channel status on every AES3 descriptor (PCM mode MINIMUM and `0x85`, marked FIXED) | RDD 32 Annex B [C]; [N] | `OP1A_AES_FLAVOUR`, `WaveMXFDescriptorHelper` | `aes3_non_audio_raw2bmx_op1a_rdd32` | Tested |
| 19 | XAVC Intra CBG: frames padded with a filler data NAL unit to the coded size; CBE index with start position and duration 0, slice count 0 and an empty entry array; essence and index in the header partition; a larger frame is refused | RDD 32 7.3.1.1, 7.4.2 [C]; filler NAL H.264 7.3.2.7 [C]; EBU R 154 asks for XAVC Class 300, CBG preferred [S]; [N] | `raw2bmx --xavc-intra-cbg`, `OP1AAVCTrack`, libMXF `forceWriteEmptyIndexEntryArray` | `aes3_non_audio_raw2bmx_op1a_xavc_cbg` | Tested; no real Sony file compared |
| 20 | Without HRD parameters AVC Maximum Bitrate is the coded frame size x rounded rate x 8 | RDD 32 Table D.4 note [C]; [N] | `AVCWriterHelper` | none | Untested |
| 21 | `--xavc-intra-cbg` needs an OP-1A clip and AVC High 10 or 4:2:2 Intra video, and not `--body-part` | this fork's behaviour | `raw2bmx` | refusals in `aes3_non_audio_refusals` (PR #56), `--body-part` in `raw2bmx_op1a_xavc_cbg` (PR #58) | Pending PR #56 and PR #58 |
| 22 | The coded frame sizes of the CBG operating points | RDD 32 Tables C.2 and C.3 [C]; [N] | the caller gives the size (`--xavc-intra-cbg <size>`, script `-g`) | none | Not implemented: the size is not derived |

## SMPTE ST 390 (OP-Atom)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 23 | OP-Atom label; closed and complete partitions; the footer repeats the index table. This fork writes the recommended CBR layout: index table in the header, one body partition with the clip-wrapped essence, index repeated in the footer | ST 390 6, 8.2.4, 9.1 [C]; the footer index is required and the header index optional in the CBR layout [S, EG 377-3 summary]; ST 390 text [N] | `OP1A_OP_ATOM_FLAVOUR`, `OP1AFile` | `opatom_pcm`, `opatom_aes3_non_audio` (`check_opatom`) | Tested |
| 24 | Timecode tracks run at the timecode frame rate, with duration and origin converted | ST 377-1 timecode component [C] | `get_timecode_edit_rate`, `convert_timecode_track_value` in `OP1AFile` | `aes3_non_audio_raw2bmx_opatom_timecode` (also `--no-tc-track`) | Tested |
| 25 | Incompatible options are refused (rdd9, `--body-part`, `--part`, two sound tracks, then `--min-part`, `--index-follows`, `--system-item`, ARD, AS-11, IMF, a picture track) | this fork's behaviour | `raw2bmx`, `OP1AFile` | `opatom_refusals`: four cases on main, each checking only a non-zero exit code; all cases with messages in PR #56 | Partly tested; pending PR #56 |
| 26 | A single-pass OP-Atom write needs a known duration | this fork's behaviour | `OP1AFile` | none | Untested |

## ARD_ZDF_HDF01a / HDF01b (IRT)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 27 | Channel Status Mode 2 STANDARD with one entry; PCM `85 00 04 … 60`, Dolby E `83 00 04 … 39` | HDF01a v1.1 (June 2015) section 3, footnote 3 [S, a public copy]; IRT page unreachable | `WaveMXFDescriptorHelper` (ARD branch), `--ard-zdf-hdf` | `aes3_non_audio_raw2bmx_rdd9_ard_zdf_hdf`, `aes3_non_audio_delivery_ard` | Tested |
| 28 | The Dolby E label is written on marked tracks in this RDD 9 profile | HDF01a lists the label [S] | `--ard-zdf-hdf`, script forces the label on `ard-hdf` | `aes3_non_audio_raw2bmx_rdd9_ard_zdf_hdf`, `aes3_non_audio_delivery_ard` | Tested |
| 29 | 1080i/25, 8 tracks (HDF01a) or 16 (HDF01b), 24 bits, BT.709 | HDF01a section 3 [S]; HDF01b from the IRT page [N] | `ard-hdf` profile | `aes3_non_audio_delivery_ard` (tracks, rate refusal) | Partly tested: BT.709 is untested |
| 30 | 50 Mbit/s video, KAG 512, closed and complete body partitions of at most 240 frames, full index in the footer | HDF01a section 3 [S] | `--ard-zdf-hdf` (KAG, partitions); the bit rate is not checked | none | Untested; bit rate not implemented |
| 31 | Track allocation of the ARD/ZDF/ORF guideline | [N] | none | none | Not implemented |

## ARD_ZDF_XDF01 (IRT)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 32 | The whole specification. The profile requires 16 PCM tracks: not confirmed (the only vendor profile found, XDF01a, has 8 mono tracks, XAVC Long GOP 50 Mbit/s 1080p50, 24-bit) | no public text; IRT closed at the end of 2020 [N]; vendor preset [S, Vidinet] | `--ard-zdf-xdf`, `ard-xdf` profile (50 fps, 16 tracks, no `-m`, no `-R`) | `aes3_non_audio_delivery_ard`: dry-run command line and refusals only, no file is written | Not read; the 16-track rule is unverified and may be wrong |

## AMWA AS-11 UK DPP HD

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 33 | `as11op1a`, AVC-Intra Class 100 1080i/25, 4 or 16 PCM tracks, 48 kHz, 24 bits | DPP011 [S, thedpp.com]; ITV delivery v6.5 [S]; AMWA primary text [N] | `as11-dpp` profile | `aes3_non_audio_delivery_as11` (4 tracks, refusals for rate, 2 tracks, `-m`), `as11_avci` | Partly tested: 16 tracks and the 24-bit refusal are untested |
| 34 | AS-11 Core, UK DPP and segmentation metadata present; ShimName `UK DPP HD` | NRK delivery standard names the shim [S]; the split into Core, UK DPP and segmentation [N] | the script requires `-A`, `-U`, `-S` and greps the shim | `aes3_non_audio_delivery_as11` reads back shim, version and the UK DPP production number | Partly tested: segmentation is not read back |
| 35 | Metadata content and the audio layout against `AudioTrackLayout` (EBU R 123 codes) | EBU R 123 [S, codes seen in ITV and NRK; table text [N]] | none | none | Not implemented |
| 36 | Channel 4 programme delivery document | [N] | none | none | Not read |

## RTVE technical specification (07/07/2026)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 37 | HD: RDD 9, 25 fps, 8 tracks, Dolby E on 5-8 or 3-8 at 20 bits and `-e 25`, BT.709 | sections 1.1-1.3, 1.2 [L: the PDF of 07/07/2026 is not public; the public 2021 RTVE text found does not match it [S]] | `rtve-hd` profile | `aes3_non_audio_delivery_rtve`: both layouts write `status20`; clip type, rate and BT.709 are asserted on the dry-run command line only | Tested; colour and clip type not read from the file |
| 38 | UHD: 50 fps, 16 tracks, Dolby E on 3-4, BT.2020 and HLG | sections 2.1-2.3 [L] | `rtve-uhd` profile (`op1a --aes-3 --kag-size-512 --system-item`) | `aes3_non_audio_delivery_rtve` (AVC High 4:2:2 Intra, 16 tracks, `status20`); colour on the dry-run command line only | Tested; colour not read from the file |
| 39 | Timecode starts at 00:00:00:00 | 1.1, 2.1 [L] | script `-t` default and refusal, passed as `raw2bmx -y` | refusals for `10:00:00:00` and `01:00:00:00` | Partly tested: that the start is written to the file is unverified |
| 40 | Loudness -23 LUFS, -1 dBTP; Dolby E metadata; 2 s and 10 s blacks; file names; video bit rate | 1.1, 1.3, 1.4, 2.3, 2.4 [L] | none | none | Not implemented (outside bmx) |
| 41 | UHD video XAVC Intra 300 (CBG or not is not stated), Long GOP 200 or ProRes | 2.2 [L] | `rtve-uhd` writes Intra VBR without `-g`; `-g` is accepted | none | Untested; whether Class 300 must be CBG is an open question to RTVE |

## CBC, BSkyB and TV 2 Denmark

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 42 | CBC: 24-bit linear PCM 48 kHz, one channel per MXF track, audio channel allocation (stereo). The script accepts 2, 4 or 8 tracks on `hd` and does not enforce exactly 2 | CBC program delivery v8.0 (January 2026) section 8.4 "Audio Channel Allocation" [S, snippets; the PDF would not open] | `hd -R` profile | none end to end; the `-R` 16-bit refusal in `aes3_non_audio_delivery_refusals` (PR #56) | Untested on main |
| 43 | BSkyB v1.0 (21-12-10): the 12-track layout is the HD Cam tape layout (1-2 stereo, 3-10 four Dolby E 5.1 pairs, 11-12 narration); metadata in a SMPTE 436 track. The current Sky specification asks for EBU R 123 16c | BSkyB Technical Specifications for the Commissioning of Content v1.0, "Track Requirements", printed page 19, no section numbers [P]; current Sky specification [S] | `op1a-hd` profile accepts any track count; 12 tracks and `-m 3-10` are the caller's | none | Untested |
| 44 | TV 2 Denmark 2024, 5.2: XAVC HD Intra class 100 CBG, 1920x1080, 25 or 50 fps, 24-bit 48 kHz PCM, 10 tracks (AES1-5); the specification rejects a delivery that is not 2 or 10 tracks, and the script requires 10 | TV 2 Danmark delivery specification 2024, English, section 5.2 [P] | `xavc-hd` profile: `-g` required, 10 tracks, 25 or 50 fps, BT.709 | refusals in `aes3_non_audio_delivery_refusals` (PR #56); no success path | Untested on main; the 2-track delivery is refused by the script and allowed by the specification |
| 45 | BSkyB SMPTE 436 ancillary track | BSkyB v1.0 [P] | `raw2bmx --anc` exists; the script does not pass it | none | Not implemented |
| 46 | CBC and TV 2 Denmark: package timecode tracks | TV 2 Danmark 5.2 [P]; CBC [N] | `-t` becomes `raw2bmx -y` | none | Untested; timecode track presence in the file is unverified |

## Delivery script rules without a broadcaster

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 47 | 48 kHz WAVE for every profile; 24-bit for `op1a-hd`, `xavc-hd`, `ard-hdf`, `ard-xdf`, `as11-dpp`, `-R` and both RTVE profiles; the file must be RIFF, RF64 or BW64 | the profiles' own specifications | `dolby_e_delivery.sh` | `aes3_non_audio_delivery_*` refusals (16-bit, 44.1 kHz, not a WAVE: PR #56) | Pending PR #56 |
| 48 | `-m` needs `-b` 16, 20 or 24 and the reverse; marked tracks exist and appear once | this fork's behaviour | `dolby_e_delivery.sh` | `aes3_non_audio_delivery_refusals` (PR #56) | Pending PR #56 |
| 49 | `-e` needs `-m`; the data rate equals the video rate or is twice it at 50, 59.94 or 60; at most 30; the `audio` profile needs the same rate | Dolby E rates and video alignment: RDD 33 Tables 2 and 4, RDD 19 [C]; RDD 19 title and data type 28 [S]; clauses [N] | `dolby_e_delivery.sh` | `aes3_non_audio_delivery_audio`, `aes3_non_audio_delivery_rtve`; the rest in PR #56 | Partly tested; pending PR #56 |
| 50 | Option guards: `-s` on `audio` only, `-g` on `uhd`, `rtve-uhd` and `xavc-hd`, `-R` refused on profiles that fix their colour, `-A -U -S` on `as11-dpp` only, an existing output refused | this fork's behaviour | `dolby_e_delivery.sh` | `aes3_non_audio_delivery_audio` (`-v`, `-R`, `-s`); the rest in PR #56 | Partly tested; pending PR #56 |
| 51 | `uhd` and `rtve-uhd` always pass `--aes-3 --kag-size-512 --system-item` | RDD 32 structure [C] | `dolby_e_delivery.sh` | `aes3_non_audio_delivery_rtve` dry run (`rtve-uhd` only) | Partly tested: `uhd` itself is untested |
| 52 | `ed2`: a 4-channel WAVE becomes two OP-Atom files of 2-channel AES3 non-audio | this fork; no specification covers ED2 in MXF | `ed2` profile | `aes3_non_audio_delivery_ed2` | Tested |

## Group reader (this fork's addition, no standard)

| # | Requirement | Source | Code | Test | Status |
|---|---|---|---|---|---|
| 53 | Frame-wrapped 48 kHz PCM sound at an integer fraction of the picture rate is split into group frames following the 48 kHz sample sequence of the picture rate | none: this fork's behaviour; sequences per ST 382 6.2 [C] | `MXFGroupReader` (`CanSplitMember`, `SplitMemberFrames`) | `aes3_non_audio_group_split` (25 Hz sound with 50p video: sound equal sample for sample, 24 frames); a non-integer group is refused in `aes3_non_audio_bmxtranswrap` | Partly tested: only factor 2 at 50 Hz; the 59.94 sequence and larger factors are untested |
| 54 | A read starting inside a sound frame drops its leading parts; the group position comes from a member that is not split | none | `MXFGroupReader::Read`, `GetPosition` | `aes3_non_audio_group_split` (sound listed first, `--start 1`) | Tested |
| 55 | Each split part carries its own group position, and a member with a sequence offset other than 0 is not split | none | `SplitMemberFrames`, `CanSplitMember` (PR #59) | none | Not implemented on main; fixed in PR #59 without a test |

## Gaps found

Ordered by what a delivery would suffer.

1. **Rows 42-44 and 46:** the CBC, BSkyB and TV 2 Denmark profiles (`hd`, `op1a-hd`, `xavc-hd`) have no test that writes a file; PR #56 adds only refusals. A change to the script or to `raw2bmx` could break them without a test failing.
2. **Row 44:** TV 2 Denmark accepts 2-track deliveries; `xavc-hd` refuses them. A decision: allow 2 tracks, or keep 10 and document it.
3. **Row 32:** the `ard-xdf` rule of 16 tracks is not confirmed by any source; the one vendor profile found has 8. The profile may be wrong until the IRT document is supplied.
4. **Row 42:** `docs/broadcaster-delivery-profiles.md` listed "2 tracks" among the CBC checks; the script accepts 2, 4 or 8.
5. **Rows 3, 7, 8, 10, 11, 21, 25, 47-50:** the tests exist only in #56 or #58; until they merge, those rows are not enforced on main.
6. **Row 22:** the CBG coded frame sizes are not derived.
7. **Row 41:** `rtve-uhd` writes Intra VBR; RTVE does not say whether Class 300 must be CBG.
8. **Rows 37-39:** the colour flags, clip type and start timecode of the RTVE profiles are verified on the command line only; `mxf2raw -i` does not print them.
9. **Rows 36 and 40:** the Channel 4 document was never read, and the RTVE document of 07/07/2026 has no public copy to re-verify.
10. **Rows 13, 20, 26, 55 and the partly tested rows:** untested behaviour listed in each row.
11. **Sources:** the clauses marked [C] come from this repository's documents, not from a re-read of the standards (ST 337, ST 338, ST 382, ST 390, RDD 9, RDD 19, RDD 32 and RDD 33 are paywalled). Nobody read byte 2 of Tech 3250 online; the CRC conventions were checked by computing them.
12. **Not implemented by design:** rows 30 (bit rate), 31, 35, 40 and 45 are rules the script cannot see; the caller supplies them.
