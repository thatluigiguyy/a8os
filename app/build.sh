#!/bin/bash
set -e; cd "$(dirname "$0")"
APP=Payload/A8OS.app; rm -rf Payload; mkdir -p "$APP"
xcrun -sdk iphoneos clang -arch arm64 -miphoneos-version-min=15.0 -fobjc-arc \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
  -o "$APP/A8OS" main.m AppDelegate.m A8OSViewController.m
sips -z 120 120 art/icon.png --out "$APP/AppIcon60x60@2x.png" >/dev/null
sips -z 152 152 art/icon.png --out "$APP/AppIcon76x76@2x.png" >/dev/null
cat > "$APP/Info.plist" <<X
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.luigiandclaude.a8os</string>
<key>CFBundleName</key><string>A8OS</string>
<key>CFBundleDisplayName</key><string>A8OS</string>
<key>CFBundleExecutable</key><string>A8OS</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>15.0</string>
<key>LSRequiresIPhoneOS</key><true/>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UIRequiresFullScreen</key><true/>
<key>UIStatusBarHidden</key><true/>
<key>UIViewControllerBasedStatusBarAppearance</key><false/>
<key>UILaunchScreen</key><dict/>
<key>NSCameraUsageDescription</key><string>A8OS Camera</string>
<key>NSMicrophoneUsageDescription</key><string>A8OS Camera and LCall</string>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><true/></dict>
<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string><string>UIInterfaceOrientationPortraitUpsideDown</string><string>UIInterfaceOrientationLandscapeLeft</string><string>UIInterfaceOrientationLandscapeRight</string></array>
<key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string></array></dict></dict>
<key>CFBundleIcons~ipad</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string><string>AppIcon76x76</string></array></dict></dict>
</dict></plist>
X
ldid -Sentitlements.plist "$APP/A8OS"
rm -f A8OS.ipa; zip -qr A8OS.ipa Payload; rm -rf Payload
echo "built $(pwd)/A8OS.ipa"
