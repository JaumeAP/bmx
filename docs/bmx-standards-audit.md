# bmx fork audit against the standards

Audit of 2026-12-05 of JaumeAP/bmx-broadcast-delivery (`main` at `5fd87c36`, with the vendored
`deps/libMXF` and `deps/libMXFpp`) against the standards held in the private JaumeAP/normativas
repository. Read-only: nothing was changed or built. Five independent reviews, one per area, read the
code and the Markdown extracts of the standards, and the PDFs where the extracts were garbled. Their
findings were not re-verified one by one afterwards; each cites the code line and the clause it rests
on. Paths are relative to the bmx-broadcast-delivery root.

Classes: (a) real difference, (b) older edition followed, (c) wrong or loose citation in the docs.
Items marked "intentional" are documented choices.

## 1. MXF container (ST 377-1:2019, ST 378, ST 390, ST 379-1, ST 379-2)

1. (b) Partition pack and Preface version 1.2 / 258 (377M-2004) on some paths: the libMXF default
   (`deps/libMXF/mxf/mxf_partition.c:194-195`), D10 always (`src/d10_mxf/D10File.cpp:462, 695`), Avid
   (Preface 257, `src/avid_mxf/AvidTrack.cpp:584`), and the opt-in 2004 flavours of OP1A and RDD 9.
   ST 377-1:2019 5.2.1 and Table 5: minor version 0003h; A.2: Preface Version 259.
2. (a) Legacy KLV Fill key (byte 8 = 01h) is the library default (`mxf_labels_and_keys.c:45`) and is
   written by D10, Avid and RDD 9 2004. ST 377-1 gives byte 8 = 02h. The key is a process-wide global,
   so the output depends on which writer was created first in the same process.
3. (a) OP qualifier bit 3 is set to multi-track whenever timed text and more than one track are
   present (`src/mxf_op1a/OP1AFile.cpp:921-927`), even if every container is single-track
   (ST 377-1 Table 11).
4. (a) AVC-Intra CBE: the first-frame and main index segments carry different Delta Entry Arrays
   (`src/mxf_op1a/OP1AIndexTable.cpp:512-513, 669-678`); ST 377-1 11.2.3 condition 4 requires the
   same array. 11.1.9 case 2 pulls the other way: the standard is in tension with itself.
5. (a) An empty Index Entry Array is written with entry Length 0 (`mxf_index_table.c:405-410`);
   ST 377-1 Table 28 defines Length as the entry size (11 + 4·NSL + 8·NPE).
6. (a) ANC and VBI in one file share element count and number in the same Data Item
   (`mxf_labels_and_keys.h:953-957`); ST 379-1 7.1 and ST 379-2 10.1 require unique element numbers.
7. (a) No guard on more than 127 tracks of one kind: element count and number wrap
   (`OP1AFile.cpp:406-407`); ST 379-2 10.1 limits them to 01h-7Fh.
8. (a) OP-Atom writes the CBE index table in the header partition (`OP1AFile.cpp:206-212`). ST 390 5
   says header metadata only; 9.1 allows an optional index table. The code follows 9.1.
9. (b) The data dictionary lacks the 2019 objects (Preface ApplicationSchemes, Application Plug-In,
   Package Marker). Nothing writes them; readers see them as dark metadata.
10. (a) Avid OP-Atom writer: complexity byte always 03h, no Preface PrimaryPackage, Preface 257 with
    ByteOrder, legacy partition version and fill key (`src/avid_mxf/AvidTrack.cpp:582-720`). Probably
    intended Avid/AAF convention.
11. Latent: the KAG grid is measured without the run-in (`mxf_partition.c:533-534`). No writer sets a
    run-in today.

Consistent: about 23 checks (partition pack layout, KAG, RIP, index segment key and sizes, OP1a and
OP-Atom ULs and constraints, generic container keys, system item key, identification and preface
required items).

## 2. Audio and Dolby E (ST 382:2023, ST 337/338, RDD 33, RDD 19, EBU Tech 3250, Tech 3285, RP 2005)

1. (a) `--aes3-non-audio` sets the non-audio bit but writes no Sound Essence Coding unless
   `--sound-coding` is given (`src/mxf_helper/WaveMXFDescriptorHelper.cpp:194-196`); the delivery
   script forces the Dolby E label only for `ard-hdf` and `ed2`. ST 382:2023 7.2.1: non-PCM coding
   "shall" use a register value; absent, decoders assume uncompressed PCM. Marked tracks in `hd`,
   `op1a-hd`, `uhd`, `xavc-hd`, `rtve-*` and `audio` read as PCM by label and non-audio by channel
   status. `docs/dolby_e_delivery.md:40-46` leaves this to the delivery specification.
2. (a) ChannelCount of ST 337 tracks is the number of AES subframes; ST 382 7.2 asks for the number of
   decompressed channels. BlockAlign is correct.
3. (a, intentional) ARD_ZDF_HDF CRCC is computed MSB-first (`WaveMXFDescriptorHelper.cpp:235-238`):
   Dolby E `0x39`, PCM `0x60`. Tech 3250 (LSB-first) gives `0x81` and `0x1E`; ST 337 6.2 requires a
   valid AES3 CRCC. Same profile: byte 2 `0x04` for every word length, and Channel Status Mode
   STANDARD with fixed bytes, which ST 382 Table 4 defines as derived. The ARD document is not in
   normativas.
4. (a) Default PCM channel status: mode MINIMUM with byte 0 `0x85` and CRCC `0x00`
   (`WaveMXFDescriptorHelper.cpp:275-294`). Tech 3250 5.2.1 and ST 382 Table 4: minimum is byte 0
   bit 0 only. It copies RDD 9 Table C.2 and RDD 32 Table D.8 exactly.
5. (a) MINIMUM and STANDARD modes write one Channel Status Mode entry per track, not per channel
   (ST 382 Table A.3, 9.3.5). Affects multichannel PCM tracks with `--aes-3` in OP1A.
6. (a) `-e` accepts any rate up to 30 at 1:1 (`audio -f 20 -e 20` passes,
   `meta/dolby_e_delivery/dolby_e_delivery.sh:282-290`); the script comment, the docs and RDD 33
   Table 2 list only 23.976, 24, 25, 29.97 and 30.
7. (a/b) 2:1 at 48p and 47.952p is refused, citing "no Dolby or SMPTE document"
   (`dolby_e_delivery.sh:291-297`, README.md:94). ST 2051:2014 covers 48(/1.001) Hz with Fr/2 data;
   RDD 19 cites the 2010 scope (50 and 60 Hz). No Dolby document covers 48p, so the refusal stands
   as a choice but the stated reason is wrong.
8. (a) BWF metadata (`bext`, `levl`, `qlty`, `dbmd`) is dropped when wrapping; ST 382 7.3 and 7.4
   require mapping `bext` and preserving coding history. The Dolby E `dbmd` metadata
   (Tech 3285 Supplement 6) is lost. Upstream behaviour.
9. (a, minor) No check of word length against sample size: a 16-bit WAVE marked 24 gets byte 2
   `0x2C` (ST 337 6.2). Only `ed2` checks it.
10. (a, intentional) The `audio` profile frame-wraps with Sample Rate = edit rate; ST 382 7.2 and
    6.2 recommend the audio rate and clip wrapping without picture.
11. (c) `docs/ul_comparison_mediainfo_ffmpeg.md:16` writes the Dolby E item as `04.02.02.03.02.1c`;
    the label used is `...04.02.02.02.03.02.1c.00`.
12. (c) RDD 32 does name Sound Essence Coding (Table 6, and Table B.1 "should be included"); the docs
    say it does not (`docs/dolby_e_delivery.md:43-44`, `meta/dolby_e_delivery/README.md:124`,
    README.md:96). The `uhd`/`rtve-uhd` PCM tracks without `3D06` miss that "should". The RDD 9
    citation is correct.
13. (c) `0x85`/MINIMUM cited to "RDD 32 Annex B" (`meta/dolby_e_delivery/README.md:137`); the values
    are in Table D.8.
14. (c) "Never above 30" is cited to RDD 33 Table 2 (script and CHANGELOG); the explicit statement
    is RDD 19:2011 §3.
15. (c) RDD 19 "3, 9" (`docs/dolby_e_delivery.md:226`) is imprecise: 30 with 60p is in RDD 33
    Table 4.
16. (c) README.md:106-108 says no document covers a 25 Hz Dolby E frame in 50p MXF; ST 382:2023 6.5.6
    addresses non-separable audio frames. Whether the 960-sample split conforms is open.
17. (b, no action) bmx writes BWF `bext` version 2 (Tech 3285 v2); ST 382:2023 still describes v1.

Consistent: 27 checks (EC labels and element keys, descriptor keys and items, uncompressed sound
label, BlockAlign, channel status bytes 0-22 on the non-ARD path, LSB-first CRCC reproducing
Tech 3250 Appendix 1 examples, FIXED mode per channel, sample sequences, 2:1 at 50/59.94/60, 48 kHz,
RP 2005 4.3).

## 3. Picture essence and colour (ST 381-1, ST 381-3:2025, RDD 9, RDD 32, ST 2019-4, RDD 36, H.264)

1. (a) MPEG-2 index flag "offsets out of range" does `|= 0x0b`
   (`src/writer_helper/MPEG2LGWriterHelper.cpp:221-222`): it also sets bits 1-0, so a P picture reads
   as B. ST 381-1 A.2 and RDD 9 Table 9: bit 3 only. The AVC writer is correct.
2. (a) MPEG-2 prediction flags use the naive setting (`MPEG2LGWriterHelper.cpp:214, 219`); RDD 9
   Table 9 requires the strict setting.
3. (a) RDD 9 system item carries no UMID (`src/rdd9_mxf/RDD9ContentPackage.cpp:437-438`); RDD 9
   5.2.3 recommends it.
4. (a) RDD 9 stream constraints are not enforced: no GOP length limit (15 for 1080i, 12 for 720p),
   no removal of `sequence_end_code` (RDD 9 B.8.2, Table 1).
5. (a, intentional) RDD 9 writes field properties on progressive essence
   (`src/mxf_helper/MPEG2LGMXFDescriptorHelper.cpp:374-376`), against ST 377-1 G.2.19 and RDD 9
   Table C.1. Copies Sony files.
6. (a) The MPEG-2 helper overwrites the user's transfer characteristic and coding equations with
   BT.709 (`MPEG2LGMXFDescriptorHelper.cpp:243, 339`). The comment at `dolby_e_delivery.sh:415`
   ("without -R ... no colour metadata") is false for `hd` and `op1a-hd`.
7. (a) Plain AVC tracks (`uhd`, `rtve-uhd`, `xavc-hd`): VideoLineMap {1,0} or {1, height+1}
   (`src/writer_helper/AVCWriterHelper.cpp:389-404`) and no Signal Standard; RDD 32 Tables D.3/D.5
   give 42/0 and 21/584, Signal Standard 4 (ST 274 line numbers agree).
8. (a) Plain AVC tracks write no Black/White Ref Level or Color Range; RDD 32 lists 64/940/897 for
   10 bits.
9. (a) AVC sub-descriptor: Constant B Picture Flag defaults FALSE for intra, SPS/PPS constancy bit
   from the stream (A0h); RDD 32 Table D.4 gives TRUE and 20h for XAVC 4K Intra. The bit layout
   matches ST 381-3:2025.
10. (a) AVC Average Bitrate is never written (`AVCWriterHelper.cpp:458`, TODO); RDD 32 Table D.6 asks
    for it when Maximum Bitrate is absent.
11. (a) AVC index flag bit 2 is set only for IDR (`AVCWriterHelper.cpp:315-317`); ST 381-3:2025
    clause 10 also sets it for referenced B pictures.
12. (a) AVC frame layout is guessed from the coding type (`AVCWriterHelper.cpp:374-380`); interlaced
    material coded as frames is labelled progressive (ST 381-3 Annex A Table A.1).
13. (a) ST 381-3:2025 wrapping variants (NAL unit stream 0Fh, custom 03h/06h-08h, frame/field 09h)
    are not recognised (`mxf_labels_and_keys.c:212-219`).
14. (a) AVC-Intra: stored height 540/1080 instead of 544/1088, Class 50 width 1920 and ColorSiting 0
    instead of 1440 and 6 (`src/mxf_helper/AVCIMXFDescriptorHelper.cpp:367-391`), and the legacy MPEG
    Video Descriptor by default (ST 381-3:2025 9.1 "should" use the AVC sub-descriptor). The
    `as11-dpp` profile gets the legacy descriptor.
15. (a) H.264 colour_primaries 4 is mapped to PAL (`AVCMXFDescriptorHelper.cpp:118-120`); H.264
    Table E-3 defines 4 as BT.470 System M. Values 11, 12 and 22, and matrix 10 and 14 (ICtCp), are
    not mapped; ProRes uses the same function.
16. (a) VC-3 IDs 1244, 1258, 1259, 1260 store 1440/960 but set Display and Sampled Width 1920/1280
    (`src/mxf_helper/VC3MXFDescriptorHelper.cpp:78-85, 243`); ST 2019-4 Table 5 and clause 9.
17. (a) VC-3 writes ColorSiting 04h, deprecated in ST 377-1:2019 G.2.29, and no Transfer
    Characteristic (ST 2019-4 Table 5). IDs 1256 and 1270-1274 are not supported.
18. (a) MPEG-2 over-crank labels of RDD 9 Table C.1 are not recognised.
19. (b) `tools/rdd36dump.c:157` labels transfer 18 "HLG (reserved)"; RDD 36:2022 defines it as HLG.
    The writer maps it correctly.

Consistent: 24 checks (BT.709, BT.2020, ST 2084 and HLG ULs byte for byte against RDD 32 Table D.2;
the `rtve-uhd` colour set equals RDD 32's BT.2100 HLG row; MPEG-2 labels and container; RDD 9
descriptor values and file structure; AVC sub-descriptor ULs and coding-label versions match
ST 381-3:2025).

## 4. Audio labelling, ADM, IAB (ST 377-4:2021, ST 428-12, ST 2098-5, ST 2131:2026, BS.2088-2)

1. (a) `sgM` tag name is "Monoaural" (`src/apps/AppMCALabelHelper.cpp:91`); ST 428-12 Table 3 gives
   "1.0 Monaural", which is what MediaInfo shows. The UL is correct.
2. (a) `chVIN` name lacks the hyphen of "Visually Impaired-Narrative" (ST 428-12 Table 1,
   `AppMCALabelHelper.cpp:84`), so the AS-11 override at `:166` changes nothing.
3. (a) ST 2098-5 immersive channel and soundfield group labels are absent, and the parser accepts only
   known symbols, so they cannot be written. Their ULs are not in ST 2098-5 itself.
4. (c) `docs/mca_labels_format.md:95` defers names to "the SMPTE ST 377-4 register"; ST 377-4 has no
   register, and ST 428-12 already settles `sgM`. The AMWA labels (`sgADSS`, `ggAPg`, `ggAD`, ...)
   need the AS-11 document, which is not in normativas.
5. (b) IMF labels are cited to ST 2067-8:2013 (`AppMCALabelHelper.cpp:95`); ST 2131:2026 and
   ST 2067-203:2023 reference ST 377-42 instead. Neither is in normativas.
6. (a) ST 377-4:2021 conditional rules are not enforced (Partition Number with Partition Kind,
   Content with Use Class, language attributes with Spoken Language), and the legacy
   MCAAudioContentKind and MCAAudioElementKind ("should not be present") are offered in
   `docs/mca_labels_format.md:52-53` without a note.
7. (a, minor) The ST 2131 property symbols with `_ST2131` are rejected because the parser drops "_";
   only the short form works. Separate bug: `AppMCALabelHelper.cpp:962` formats two `%s` with one
   argument.
8. (a) ST 2067-204 and ST 2131 Clause 11 constraints for ADM audio track files (one `axml`, no
   `bxml`/`sxml`, no MCA label sub-descriptors, Operational Mode A IDs) are not checked;
   `docs/audio_definition_model.md:35` claims IMF use.
9. (a, minor) ITU-R BS.2168 emission profile labels of ST 2131 Table 14 have no symbolic name.
10. (a) BW64: the ds64 dummy field is rewritten with the sample count at completion
    (`src/wave/WaveWriter.cpp:460`); BS.2088-2 4.2 says zero.
11. (a) BW64 reader rejects a ds64 with a table (`src/wave/WaveReader.cpp:318`) and reads the dummy
    field as the sample count (`:321`).
12. (a) BW64 output drops `bext` and its timecode without converting to `axml`/`bxml`/`sxml`
    (BS.2088-2 annex).
13. (b) RF64 is still written for non-ADM files above 4 GiB (`WaveWriter.cpp:249, 469`); EBU
    Tech 3306 v2 says BS.2088 should be used exclusively.
14. Not implemented: IAB (RDD 60, ST 429-18, ST 2098-2, ST 2067-201), ST 2116 and ST 2109 carriage.

Consistent: 72 checks (all ST 377-4 set keys and item ULs, ST 428-12 ULs, ST 2131 set keys, items,
ADM soundfield label and placement rules, BS.2088-2 `chna` layout).

## 5. Timecode, synchronisation, loudness and delivery specifications

1. (a) The RTVE profiles do not require `-e`, so the Dolby E rate is not checked against the video
   (`dolby_e_delivery.sh:277`); RTVE 1.3 and 2.3 require the same frame rate, aligned. At UHD, 25 in
   50p is not "the same frame rate" (already noted as unconfirmed, `docs/dolby_e_delivery.md:201`).
2. (a) `rtve-hd` accepts any whole pairs among 3-8 and no marks at all (`dolby_e_delivery.sh:390-398`);
   RTVE 1.3 defines only 5-8 and 3-8. `rtve-uhd` accepts no `-m`.
3. (a) The RTVE table in `docs/dolby_e_delivery.md:206` omits the SMPTE timecode inside the Dolby E
   (RTVE 1.3, 2.3) and the 2+2+2+2 language metadata (RTVE 1.3, AES 2).
4. (a) `docs/dolby_e_delivery.md:213` says `rtve-uhd` writes Class 300 CBG with `-g 1250304`; the
   profile JSON, README example and test have no `-g`, so the index is VBE.
5. (a) Start timecode is only a default; RTVE 1.1 and 2.1 require 00:00:00:00.
6. (a) The docs repeat RTVE's "1 dBTP" without sign; EBU R 128-2023 and the 3Cat guide say -1 dBTP.
7. (b) RTVE's ±1 LU for every programme follows an older R 128; R 128-2023 allows the tolerance only
   where the target is not practical.
8. (a/c) "Drop-frame counting at 29.97 only" (README.md:97, `docs/dolby_e_delivery.md:232`) is wrong:
   ST 12-1:2014 5.2.2 allows it at 59.94, and bmx implements it (`src/common/BMXTypes.cpp:93-131`).
9. (c) "No SMPTE document allows it at 48p" (`dolby_e_delivery.sh:291-292`): ST 2051:2014 does (see
   2.7).
10. (b) `src/common/Utils.cpp:1209, 1253` cite SMPTE 12M-1-2008; behaviour matches ST 12-1:2014.
11. (a) `apps/mxf2raw/mxf2raw.cpp:445-466` mislabels ANC DIDs: E0h-E3h are audio control packets
    (ST 299-1 7.1.2), ECh-EFh control and F8h/FAh/FCh/FEh extended data (ST 272 13.1, 14.1).
12. (c) Page ranges in the RTVE profile JSON files are off (`rtve-hd.json:3` pages 1-3, the content
    runs to page 5; `rtve-uhd.json:3` pages 5-7, 2.5 is on page 8).
13. (c) `docs/dolby_e_delivery.md:208` cites RTVE 12.1.2 for the HDR items; they are in 2.1 only.
14. UHD scan: RTVE 2.1 says only "50 cuadros"; the script assumes 50p (already acknowledged).

Consistent: 18 checks (HD and UHD container, rates, track counts, bit depths, colour labels, timecode
defaults, ST 12-1 drop-frame rules at 29.97, ANC labels for ST 2020-1, ST 2051, ST 299-2, 3Cat MOV
delivery). Not cited anywhere in the fork: ST 318, RP 168, ST 302, ST 2020-2/-3, ST 2110-31,
EBU Tech 3342-3344, ITU-R BS.1770-5.

## Not verifiable with normativas

The SMPTE Labels Register (RP 224 / ST 400) and label version bytes, AES3 itself, the ARD_ZDF_HDF01a
document, AMWA AS-11, ST 2067-8 and ST 377-42, ST 377-41, ST 2127, ST 2067-21, ST 2084, ST 296,
ST 384, ST 386, ST 410, ST 436, RDD 44, the earlier ST 381-3 editions, RTVE's figures as images, and
whether RTVE's "1 dBTP" is a typo.
