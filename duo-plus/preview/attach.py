"""Instrument only the clean simulator checkout; never the device build."""
from pathlib import Path

tests = Path(__file__).resolve().parent
scene = Path("VoidLink/SceneDelegate.m")
settings = Path("VoidLink/ViewControllers/SettingsSwiftUI.swift")
source = scene.read_text()
header = '#import "SWRevealViewController.h"'
entry = "- (void)finishConnectingMainAppScene {"
assert source.count(entry) == source.count(header) == 1
source = source.replace(header, header + "\n" + (tests / "Probe.m").read_text())
scene.write_text(source.replace(entry, entry + """
#if TARGET_OS_SIMULATOR && TARGET_OS_IOS
    if ([NSUserDefaults.standardUserDefaults boolForKey:@"DuoPreview"]) {
        self.window.rootViewController = [VLDuoSimulatorProbe new];
        [self.window makeKeyAndVisible];
        return;
    }
#endif
"""))
with settings.open("a") as output:
    output.write("\n" + (tests / "SettingsProbe.swift").read_text())
