# Broadcaster profiles

Copies of the broadcaster profiles kept in the owner's Dolby E repository (`JaumeAP/dolby-e`, private), under
`docs/standards/<broadcaster>/profiles`, at its commit `a6b401d`. That repository holds the originals: change them
there and copy them here again. The files are copied unchanged.

| Folder | Files | What they describe |
|---|---|---|
| `RTVE` | `rtve-hd-8-tracks.json`, `rtve-uhd-16-tracks.json` | Track layout of the RTVE HD (8 tracks) and UHD (16 tracks) emission masters, RTVE technical specification of 07/07/2026, sections 1 and 2, with the `dolby_e_delivery.sh rtve-hd` and `rtve-uhd` command lines |
| `RTVE` | `rtve-5.1-2.json`, `rtve-2+2+2+2.json` | Dolby E metadata for the 5.1+2 and 2+2+2+2 programme configurations |
| `3Cat` | six `3cat-*.json` and `README.md` | Dolby E 5.1+2 metadata for the six content genres of the TVC delivery guide (December 2018), Annex 1 |

Notes on the copies:

1. The commands in them name the Dolby E encoder and decoder of the Dolby E repository (`dolbye_encode`,
   `dolbye-encode`, `dolbye_decode`, `dolbye-decode`), which is not public. Only the `wrap` commands run with this
   repository alone.
2. The `wrap` commands call `../bmx-broadcast-delivery/meta/dolby_e_delivery/dolby_e_delivery.sh`: a path relative
   to the root of the Dolby E repository, beside this one. From the root of this repository the script is
   `meta/dolby_e_delivery/dolby_e_delivery.sh`.
3. The paths in `3Cat/README.md` (the TVC guide PDF, `docs/standards/3Cat/profiles/...`) are paths of the Dolby E
   repository. The specifications themselves are not copied here.
4. `3Cat/README.md` keeps its own notice (LGPL-3.0-or-later, B00kerLouis), as in the Dolby E repository.
