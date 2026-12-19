"""Check the Android backup policy for the default secure storage namespace."""

from pathlib import Path
from xml.etree import ElementTree as ET

MAIN = Path(__file__).resolve().parents[1] / "android/app/src/main"
ANDROID = "{http://schemas.android.com/apk/res/android}"
FILES = {
    "FlutterSecureStorage.xml",
    "FlutterSecureKeyStorage.xml",
    "FlutterSecureStorageConfiguration.xml",
    "FlutterSecureStorageConfiguration:FlutterSecureStorage.xml",
}


def check_rules(section):
    excluded = {
        item.get("path")
        for item in section.findall("exclude")
        if item.get("domain") == "sharedpref"
    }
    if excluded != FILES or section.findall("include"):
        raise ValueError(f"Unexpected backup policy in {section.tag}")


def rules_for(app, attribute, root_tag):
    ref = app.attrib[ANDROID + attribute]
    if not ref.startswith("@xml/"):
        raise ValueError(f"Expected an XML resource for {attribute}")
    root = ET.parse(MAIN / "res" / (ref[1:] + ".xml")).getroot()
    if root.tag != root_tag:
        raise ValueError(f"Unexpected root in {ref}")
    return root


if __name__ == "__main__":
    app = ET.parse(MAIN / "AndroidManifest.xml").find("application")
    if app is None or app.get(ANDROID + "allowBackup") != "true":
        raise ValueError("Keep non-sensitive data eligible for backup")
    check_rules(rules_for(app, "fullBackupContent", "full-backup-content"))
    modern = rules_for(app, "dataExtractionRules", "data-extraction-rules")
    for mode in ("cloud-backup", "device-transfer"):
        section, = modern.findall(mode)
        check_rules(section)
    print("ANDROID_BACKUP_RULES=PASS")
