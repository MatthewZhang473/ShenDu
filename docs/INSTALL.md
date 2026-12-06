# Install on your iPhone or iPad

The app is not on the App Store; you install it from Xcode onto your own device. A free Apple Account is enough. The same build runs on both iPhone and iPad, so repeat steps 3 to 6 for each device.

You need a Mac with Xcode 16 or later, a device on iOS or iPadOS 18 or later, and a cable for the first install.

1. **Add your Apple Account to Xcode.** Xcode → Settings → Accounts → **+** → Apple Account, and sign in.
2. **Set up signing.** Open `ShenDu.xcodeproj`, click the blue ShenDu project at the top of the left sidebar, select the **ShenDu** target, and open **Signing & Capabilities**. Tick *Automatically manage signing* and choose your name under *Team* (a free account shows as "Personal Team"). If Xcode says the bundle identifier is unavailable, change it to something of your own, for example `com.yourname.shendu`.
3. **Connect the device.** Plug it into the Mac, unlock it, and tap **Trust** when it asks whether to trust this computer.
4. **Turn on Developer Mode** (once per device). On the device: Settings → Privacy & Security → Developer Mode → on, then restart when prompted and confirm after it restarts. The option only appears after the device has been connected to Xcode.
5. **Install.** In Xcode, choose your device in the menu at the top of the window (where the simulators are listed) and press ⌘R. The first build for a device takes a few minutes while Xcode prepares it.
6. **Trust yourself as a developer** (free accounts, first install only). If the app refuses to open with "Untrusted Developer", go to Settings → General → VPN & Device Management on the device, tap your Apple Account under *Developer App*, and tap **Trust**. Then open the app again.

After the first install you can leave the cable out: in Xcode, Window → Devices and Simulators → select the device → tick *Connect via network*. The device then appears in the device menu whenever it is on the same Wi-Fi as the Mac.

## Keeping it installed

- **With a free Apple Account the app stops opening after 7 days.** Connect the device and press ⌘R again to renew it. Your data is kept, as long as you install over the top rather than deleting the app first. A free account can also have only three of its own apps on a device at a time.
- **With a paid Apple Developer Program membership** an install lasts a year, and you can use TestFlight to install without a cable.
- **Updating** is the same as installing: pull the latest code and press ⌘R with the device selected.
- **Deleting the app deletes its data.** Everything is stored on the device only.
