<!-- Copyright © 2026 B00kerLouis. -->
<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
# 3Cat Dolby E 5.1+2 profiles

Dolby E metadata for the six content genres of Annex 1 (Tables 1 and 2, pp. 19-21) of
the TVC delivery guide (`../TVC Guia de lliurament de masters (desembre 2018).pdf`).
Each file is a `--metadata` array: programme 1 is the 5.1, programme 2 the stereo.

| File | Genre | Downmix | Phase shift | Surround -3 dB | Surround EX | DRC profile | Description |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `3cat-cinema.json` | Cinema Film | Lt/Rt | on | on | EX | Film Standard | Pel.licula |
| `3cat-dramatics.json` | Dramàtics | Lt/Rt | on | off | EX | Film Light | Serie |
| `3cat-entreteniment.json` | Entreteniment | Lt/Rt | on | off | not indicated | Film Standard | Entreteniment |
| `3cat-musicals.json` | Musicals | Lo/Ro | off | off | not indicated | Music Standard | Musica |
| `3cat-esports.json` | Esports | Lt/Rt | on | off | not indicated | Film Standard | Esports |
| `3cat-informatius.json` | Informatius | Lt/Rt | on | off | not indicated | Speech | Actualitat |

Common to every genre: Complete Main service; production information off; copyright and
original bitstream on; DC and lowpass filters on; LFE lowpass on for the 5.1; RF
overmodulation protection off; centre and surround downmix levels -3 dB; language
Catalan (RDD 6 code 3) for both programmes. The stereo programme is Dolby Surround
encoded (Lt/Rt) except for Musicals (Not Dolby Surround, Lo/Ro).

## Encoding

The source is one 8-channel 48 kHz WAVE/BWF in the order L R C LFE Ls Rs, then the
Catalan Lt/Rt (or the original version L/R) on channels 7-8. The output is a 2-channel
24-bit BWF carrying 20-bit Dolby E, for tracks 3-4 of the emission master:

```
dolbye-encode -i master_5.1+2.wav --input-layout 5.1+2 -p 5.1+2 -f pcm -o dolbye.wav \
  --frame-rate 25 --metadata docs/standards/3Cat/profiles/3cat-cinema.json \
  --downmix-mode ltrt --loudness normalize --loudness-target -23 --loudness-ceiling -1
```

Use `--downmix-mode loro` with `3cat-musicals.json`; the encoder rejects a mode that
disagrees with the file. `--loudness normalize` sets each programme to -23 LUFS
(BS.1770, whole programme) and replaces the `dialogueLevel` of the file (-23) with the
measured value, as the guide's Nota 2 requires. Check the result with
`dolbye-decode --input dolbye.wav --probe` or `mediainfo dolbye.wav`.

## Assumptions and limits

1. Table 2 lists two rows per downmix parameter. The first row (the 5.1 programme) is
   applied: -3 dB centre and surround, which matches Table 1. The second row (0 dB
   centre, -4.5 dB surround) would apply to the stereo programme, where downmix levels
   have no effect; the files keep -3 dB there.
2. "N/A" for Surround EX and Dolby Surround mode of the 5.1 is written as "not
   indicated".
3. Descriptions are ASCII (the field allows printable ASCII only): "Pel·lícula" is
   written "Pel.licula", "Sèrie" "Serie" and "Música" "Musica".
4. If channels 7-8 carry the original version, change the stereo programme's
   `languageCode` (for example 9 for English).
5. The guide's "Bits per mostra .... 24" is read as the 24-bit BWF container; the
   Dolby E payload is 20-bit. The guide does not state the payload width.
6. Not covered by the encoder: the MOV master (AVC-Intra 100, ProRes or DNxHD) and its
   four audio tracks; the Dolby E BWF is muxed downstream.
