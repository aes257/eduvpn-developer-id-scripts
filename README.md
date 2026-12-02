# eduVPN / Let's Connect Developer ID provisioning profile script

`Scripts/install_developer_id_provisioning_profiles.sh` automates the Xcode
"Setup Provisioning Profiles" steps for a Developer ID (outside the App Store)
release of the [eduVPN macOS app](https://codeberg.org/eduVPN/apple).

Copy `Scripts/install_developer_id_provisioning_profiles.sh` into the `Scripts/`
folder of an eduVPN/apple checkout and run it from the repository root:

```
Scripts/install_developer_id_provisioning_profiles.sh letsconnect \
    ~/Downloads/LetsConnect_DevID_App.provisionprofile \
    ~/Downloads/LetsConnect_DevID_Tunnel.provisionprofile --activate
```

It validates both profiles (team, bundle ID, Developer ID, expiry), installs
them where Xcode finds them, and writes their names into
`Scripts/create_developer_id_installer_config_<letsconnect|eduvpn>_release`.

`docs/PREPARING_FOR_A_DEVELOPER_ID_RELEASE.md` is the upstream document with a
section describing the script added.

Licensed under the same license as eduVPN/apple (see `LICENSE`).
