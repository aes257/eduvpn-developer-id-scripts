# Preparing for Developer ID Distribution for macOS

The macOS app can be distributed outside of the App Store using Developer ID
distribution.

While building for the App Store, we use 'Automatic signing', but we cannot use
that when building for Developer ID distribution. We need to create
Certificates, App IDs, and Provisioning Profiles in the [Apple Developer Portal][]
before building.

[Apple Developer Portal]: https://developer.apple.com/account/

## Create Certificates

Certificates need to be created for each Apple Developer account we want to use
for a Developer ID release.

Let's start from the [Apple Developer Portal] homepage.

### Create a Developer ID Application Certificate

  - Click on _Certificates_, then on _+_ to add a certificate. Choose _Developer ID Application_.
  - Choose the latest applicable _Profile Type_ (currently _G2 Sub-CA_)
  - Create a Certificate Signing Request on your Mac as specified in the page and upload it
  - _Download_ the created certificate
  - Open "Keychain Access.app", choose a default keychain, and drag the downloaded certificate file to install it
  - In Keychain Access app window
      - Make a note of the expiry date
        - Useful to identify the certificate when creating provisioning profiles, or in Keychain Access
        - Do not create more than one Developer ID Application Certificate per day -- we might not be able to differentiate between them when creating a provisioning profile
      - Export a copy of the certificate and private key for backup
        - If the private key is lost (like if the mac dies, or is reset), there is no way to sign with this certificate, so a backup is important

The Developer ID Application Certificate should be renewed every 5 years.

We need to have a valid Developer ID Application Certificate at the time of
building the app for release. The built app will work even after the Developer
ID Application Certificate has expired. If Apple revokes this certificate, the
app will refuse to launch.

Only 1 Developer ID Application Certificate needs to be created per Apple
Developer ID. We can create more, like in case we lose access to the private
key, but there's a max limit of 5 per account. There's no way to cancel /
revoke / delete a certificate from our end.

### Create a Developer ID Installer Certificate

  - Click on _Certificates_, then on _+_ to add a certificate. Choose _Developer ID Installer_.
  - Choose the latest applicable _Profile Type_ (currently _G2 Sub-CA_)
  - Create a Certificate Signing Request on your Mac as specified in the page and upload it
  - _Download_ the certificate
  - Open "Keychain Access.app", choose a default keychain, and drag the downloaded certificate file to install it
  - In Keychain Access app window
      - Make a note of the certificates Common Name
        - You'll need to update it in the `Scripts/create_developer_id_installer_config` file
      - Make a note of the expiry date
        - Useful to identify the certificate in Keychain Access
      - Export a copy of the certificate and private key for backup
        - If the private key is lost (like if the mac dies, or is reset), there is no way to sign with this certificate, so a backup is important

The Developer ID Installer Certificate should be renewed every 5 years.

When a user tries to install the app using an installer, the Developer ID
Installer Certificate used to create that installer should be valid. Once
installed, the app will continue to work even after the Developer ID Installer
Certificate has expired. If Apple revokes this certificate, the installer will
not work anymore.

Only 1 Developer ID Installer Certificate needs to be created per Apple
Developer ID. We can create more, like in case we lose access to the private
key, but there's a max limit of 5 per account. There's no way to cancel /
revoke / delete a certificate from our end.

## Create App Group and App IDs

For each app, we need to create:

  - The app's App ID
      - must be an identifier in the reverse domain notation
  - The tunnel's App ID
      - must be `<app's App ID>.TunnelExtension`
  - an App Group
      - must be `group.<app's App ID>`

and populate the App ID (`APP_ID_DEV_ID`) and Group ID (`GROUP_ID_DEV_ID`) in
one of these xcconfig files:

  - For eduVPN: `EduVPN/xcconfig/EduVPN-macOS.xcconfig.release`
  - For Let's Connect: `EduVPN/xcconfig/LetsConnect-macOS.xcconfig.release`
  - For govVPN: `EduVPN/xcconfig/GovVPN-macOS.xcconfig.release`

Once the `xcconfig.release` files are updated with these fields, they should be committed to the repository.

Let's start from the [Apple Developer Portal] homepage.

### Create App Group

  - Click on _Identifiers_, then on _+_, then select _App Groups_. Click on
    _Continue_.
  - Fill out _Description_ and _Identifier_
      - _Description_ cannot have special characters
      - The identifier you fill out here should be specified as the `GROUP_ID_DEV_ID` in the xcconfig file and committed to the repo
  - Click on _Continue_, then on _Register_

### Create App ID

  - Click on _+_, then select _App IDs_. Click on _Continue_.
  - Select type as _App_. Click on _Continue_.
  - Fill out _Description_ and _Bundle ID_
      - _Description_ cannot have special characters
      - Bundle ID type should be set as _explicit_
      - The Bundld ID filled out here should be specified as the `APP_ID_DEV_ID` in the xcconfig file and committed to the repo
  - Under _Capabilities_, select:
      - _App Groups_
      - _Network Extensions_
      - _System Extension_
  - Click on _Continue_, then on _Register_
  - In the list of App IDs, locate the one you just added, and click on it to edit it
  - Scroll down to _App Groups_, and click on _Configure_ next to it
  - Select the app group created earlier, then click on _Continue_
  - Click on _Save_, then on _Confirm_

### Create Tunnel ID

  - Click on _+_, then select _App IDs_. Click on _Continue_.
  - Select type as _App_. Click on _Continue_.
  - Fill out _Description_ and _Bundle ID_
      - _Description_ cannot have special characters
      - Bundle ID type should be set as _explicit_
      - The Bundld ID filled out here should be `<App ID>.TunnelExtension`
  - Under _Capabilities_, select:
      - _App Groups_
      - _Network Extensions_
  - DO NOT select the _System Extension_ capability
  - Click on _Continue_, then on _Register_
  - In the list of App IDs, locate the one you just added, and click on it to edit it
  - Scroll down to _App Groups_, and click on _Configure_ next to it
  - Select the app group created earlier, then click on _Continue_
  - Click on _Save_, then on _Confirm_

## Create Provisioning Profiles

A provisioning profile ties an App ID and its capabilities to a Developer ID Application Certificate.

Provisioning profiles are valid for 18 years from the time they are generated. If the provisioning profile expires, the app built using it will not launch anymore.

Let's start from the [Apple Developer Portal] homepage.

### Create App's Provisioning Profile

  - Click on _Profiles_, then on _+_ to add a profile, choose _Developer ID_ under _Distribution_, then click on _Continue_
  - Ensure Profile Type is _Mac_, choose the _App ID_ as the *app's bundle ID* created earlier (you can type to search), and click on _Continue_
  - Choose the _Developer ID Application_ certificate created earlier (choose based on the expiry date), click on _Continue_
  - Enter a _Provisioning Profile Name_, say "eduVPN Developer ID App 01JAN2026" (with appropriate app name, and date replaced as current date)
  - Click on _Generate_, then on _Download_. macOS might offer to install it. DO NOT install it.
  - The file would be in `~/Downloads/`. Move it to a location from where you can use it when building the app. It needs to be imported into Xcode before we build.

### Create Tunnel's Provisioning Profile

  - Click on _+_ to add a profile, choose _Developer ID_ under _Distribution_, then click on _Continue_
  - Ensure Profile Type is _Mac_, choose the _App ID_ as the *tunnel's bundle ID* created earlier (you can type to search), and click on _Continue_
  - Choose the _Developer ID Application_ certificate created earlier (choose based on the expiry date), click on _Continue_
  - Enter a _Provisioning Profile Name_, say "eduVPN Developer ID Tunnel 01JAN2026" (with appropriate app name, and date replaced as current date)
  - Click on _Generate_, then on _Download_. macOS might offer to install it. DO NOT install it.
  - The file would be in `~/Downloads/`. Move it to a location from where you can use it when building the app. It needs to be imported into Xcode before we build.

## Prepare the build machine

### Ensure the certificates are installed in the keychain

  - Open "Keychain Access.app", select the default keychain, and make sure the following are installed for eduVPN / Let's Connect:
     - The Developer ID Application Certificate
     - The Developer ID Installer Certificate

### Setup Provisioning Profiles

#### Using the script (recommended)

The Xcode steps below can be done from the command line. Run from the repository root:

```
Scripts/install_developer_id_provisioning_profiles.sh <letsconnect|eduvpn> \
    <app.provisionprofile> <tunnel.provisionprofile> [--activate]
```

For example, for Let's Connect:

```
Scripts/install_developer_id_provisioning_profiles.sh letsconnect \
    ~/Downloads/LetsConnect_DevID_App.provisionprofile \
    ~/Downloads/LetsConnect_DevID_Tunnel.provisionprofile --activate
```

The script:

  - Checks that each profile is a macOS Developer ID profile for the right team and bundle ID (app: `APP_ID`, tunnel: `APP_ID.TunnelExtension`, as set in the release config file), and that it has not expired
  - Warns if the Developer ID Application signing identity is not in the keychain
  - Installs both profiles into `~/Library/Developer/Xcode/UserData/Provisioning Profiles/` (this is what _Import profile_ in Xcode does)
  - Sets `APP_PROVISIONING_PROFILE_NAME` and `TUN_PROVISIONING_PROFILE_NAME` in `Scripts/create_developer_id_installer_config_letsconnect_release` or `Scripts/create_developer_id_installer_config_eduvpn_release`
  - With `--activate`, also copies that file to `Scripts/create_developer_id_installer_config`

No change to the Xcode project is needed: the _EduVPN-macOS-Dev-ID_ and
_TunnelExtension-macOS-Dev-ID_ targets already use manual signing with
`PROVISIONING_PROFILE_SPECIFIER` set to `${APP_PROVISIONING_PROFILE_NAME}` and
`${TUN_PROVISIONING_PROFILE_NAME}`, which `Scripts/create_developer_id_installer.sh`
passes to `xcodebuild`.

Alternatively, follow the manual steps in Xcode below.

#### Setup Provisioning Profiles for Let's Connect

  - In Xcode (assuming Xcode 26):
  - Go to: View > Navigators > Project (if this has no visible effect, that's fine, you might already in the correct tab)
  - Select the EduVPN project in the top of the list on the left pane
  - Set the app's provisioning profile
      - Under `TARGETS` in the editor pane, select _EduVPN-macOS-Dev-ID_
      - Go to the _Signing and Capabilities_ tab
      - Select the _LetsConnect-Release_ configuration under _Signing and Capabilities_
      - Ensure _Automaticaly manage signing_ is unchecked
      - Click on the _Provisioning Profile_ dropdown menu. Choose _Import profile_ and choose the *Let's Connect App's Provisioning Profile* downloaded from the Apple Developer portal.
      - Edit the `Scripts/create_developer_id_installer_config_letsconnect_release` file and set the name of this provisioning profile as shown in Xcode as the value of `APP_PROVISIONING_PROFILE_NAME`
  - Set the tunnel's provisioning profile
      - Under `TARGETS` in the editor pane, select _TunnelExtension-macOS-Dev-ID_
      - Go to the _Signing and Capabilities_ tab
      - Select the _LetsConnect-Release_ configuration under _Signing and Capabilities_
      - Ensure _Automaticaly manage signing_ is unchecked
      - Click on the _Provisioning Profile_ dropdown menu. Choose _Import profile_ and choose the *Let's Connect Tunnel's Provisioning Profile* downloaded from the Apple Developer portal.
      - Edit the `Scripts/create_developer_id_installer_config_letsconnect_release` file and set the name of this provisioning profile as shwn in Xcode as the value of `TUN_PROVISIONING_PROFILE_NAME`

#### Setup Provisioning Profiles for eduVPN

  - In Xcode (assuming Xcode 26):
  - Go to: View > Navigators > Project (if this has no visible effect, that's fine, you might already in the correct tab)
  - Select the EduVPN project in the top of the list on the left pane
  - Set the app's provisioning profile
      - Under `TARGETS` in the editor pane, select _EduVPN-macOS-Dev-ID_
      - Go to the _Signing and Capabilities_ tab
      - Select the _EduVPN-Release_ configuration under _Signing and Capabilities_
      - Ensure _Automaticaly manage signing_ is unchecked
      - Click on the _Provisioning Profile_ dropdown menu. Choose _Import profile_ and choose the *eduVPN App's Provisioning Profile* downloaded from the Apple Developer portal.
      - Edit the `Scripts/create_developer_id_installer_config_eduvpn_release` file and set the name of this provisioning profile as shown in Xcode as the value of `APP_PROVISIONING_PROFILE_NAME`
  - Set the tunnel's provisioning profile
      - Under `TARGETS` in the editor pane, select _TunnelExtension-macOS-Dev-ID_
      - Go to the _Signing and Capabilities_ tab
      - Select the _EduVPN-Release_ configuration under _Signing and Capabilities_
      - Ensure _Automaticaly manage signing_ is unchecked
      - Click on the _Provisioning Profile_ dropdown menu. Choose _Import profile_ and choose the *eduVPN Tunnel's Provisioning Profile* downloaded from the Apple Developer portal.
      - Edit the `Scripts/create_developer_id_installer_config_eduvpn_release` file and set the name of this provisioning profile as shown in Xcode as the value of `TUN_PROVISIONING_PROFILE_NAME`

### Store app-specific password in the keychain

  - To get an app-specific password:
      - Go to [https://appleid.apple.com](https://appleid.apple.com)
      - Click on _Sign In_ and sign in
      - Click on _App-Specific Passwords_, then on the '+' to create a new password
      - Note down the password. It will not be accessible again. (But if lose it, you can revoke it and create another password.)

  - If you already have an app-specific password:
     - For *Let's Connect*:
        - Run:
          ```
          xcrun notarytool store-credentials "notarytool-letsconnect-dev-id" --team-id D9T87NF4Q7 --apple-id <apple_id> --password <app-specific-password>
          ```
     - For *eduVPN*:
        - Run:
          ```
          xcrun notarytool store-credentials "notarytool-eduvpn-dev-id" --team-id ZYJ4TZX4UU --apple-id <apple_id> --password <app-specific-password>
          ```
    - This saves the password in the keychain, which we can access using the reference (i.e. "notarytool-letsconnect-dev-id" / "notarytool-eduvpn-dev-id"). The `Scripts/create_developer_id_installer_config*` files make use of these references.

## All set

We're all set to build the app in Xcode. See [MAKING_A_RELEASE.md](MAKING_A_RELEASE.md#building-for-developer-id-release).

## References

  - [questions about EndpointSecurity & System Extension](https://developer.apple.com/forums/thread/125508)
     - Post by Eskimo marked Jan '20, starting “I have some good news on that front.”
  - [The Care and Feeding of Developer ID](https://developer.apple.com/forums/thread/732320)
