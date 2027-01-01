# android-repo

A self-hosted, F-Droid-style repository for apps distributed outside Google Play. One signed index, one
GitHub Release tagged `repo`, install pages with QR codes. Apps sold or unlocked here are the same packages as on
Play, registered with Google's Android developer verification.

- `registered-keys/<package>.txt`: public signing-key fingerprints per package. CI refuses any APK signed by
  anything else.
- `.github/workflows/publish.yml`: adds one verified APK and refreshes the index.
- `scripts/check_repo.sh`: checks every APK in the catalogue against `registered-keys/` again, each time before the
  index is signed. `scripts/test_check_repo.sh` tests it with stand-ins for the Android tools.
- `scripts/make_pages.py`: generates the install pages (reviewed by the owner before hosting).
- Secrets (GitHub Actions only): `REPO_KEYSTORE_B64`, `REPO_KEYSTORE_PASS` (the index-signing key). App signing
  keys stay in each app's own CI. No keys are ever committed.

Installing always asks Android once to allow installs from the source (browser, Obtainium or an F-Droid client).

Paid features in direct builds are bought on the web (shared licensing service); nothing here uses Play Billing, and Play builds carry no paid-unlock path.
