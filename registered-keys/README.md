One file per package id: `<package>.txt`, one SHA-256 signing-certificate fingerprint per line
(uppercase hex with colons, as shown in Play Console > Android developer verification).
These are public values. CI refuses to publish an APK whose signer is not listed for its package,
so a wrongly signed build can never reach the repo. Add a fingerprint here only after it is
registered in the Play Console.
