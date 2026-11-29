# First PPA upload

Gabe owns the account and signs the source uploads locally. Launchpad checks that signature, builds the binaries and signs the archive metadata used by apt.

1. At Launchpad, choose **Log in / Register**, create or use an Ubuntu One account and set the Launchpad username to `gabe-maxxing`. [Launchpad](https://launchpad.net/)
2. On your machine, create or choose a signing-capable OpenPGP key with your registered email. Publish its **public** key to `keyserver.ubuntu.com`. Go to your Launchpad profile → **OpenPGP keys** → enter the fingerprint → **Import Key**. Decrypt the confirmation email locally and follow its link. [OpenPGP instructions](https://ubuntu.com/docs/launchpad/user/how-to/import-openpgp-key/)
3. Sign the Ubuntu Code of Conduct in your profile if requested. Choose **Create a new PPA**, enter `stayawake` as the URL name and activate the public archive. [Create the PPA](https://launchpad.net/~/+activate-ppa)
4. From a clean checkout of the release on Ubuntu, install the build tools below. Set `DEBEMAIL` to the registered email and, if selecting among keys, `DEBSIGN_KEYID` to the public fingerprint in your local environment. Keep the private key and passphrase in your local GPG setup.

   ```bash
   sudo apt install build-essential debhelper devscripts lintian fakeroot dput gnupg git
   make ppa-sources
   make ppa
   ```

5. Under the PPA's **View package details**, check that both series are **Published**. Test the README's PPA installation in a fresh Noble and Jammy environment. [PPA page](https://launchpad.net/~gabe-maxxing/+archive/ubuntu/stayawake)

Both targets export the committed source into a temporary directory and prepend a changelog entry for each series. With release 1.2.0 the first versions are `1.2.0+ppa1~ubuntu22.04` (jammy) and `1.2.0+ppa1~ubuntu24.04` (noble). The latter sorts higher on a distribution upgrade. `make ppa-sources` leaves unsigned source packages for inspection. `make ppa` runs `debuild -S` and `dput` for each signed upload. To retry just one series, use, for example, `make ppa PPA_SERIES=noble`. Set `PPA_REVISION=2` for a changed upload of the same upstream release after revision 1 has been accepted.
