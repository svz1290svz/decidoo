#!/usr/bin/env python3
"""Configure a conditional Android release signing block in Flutter's generated Gradle project."""
from pathlib import Path
import re
import sys

path = Path("android/app/build.gradle.kts")
if not path.exists():
    print("Android Kotlin Gradle file was not generated: android/app/build.gradle.kts", file=sys.stderr)
    raise SystemExit(1)

source = path.read_text()
if "import java.util.Properties" not in source:
    source = "import java.util.Properties\\nimport java.io.FileInputStream\\n\\n" + source
if "keystorePropertiesFile" not in source:
    marker = "android {"
    if marker not in source:
        raise SystemExit("Could not locate android { block in generated Gradle file")
    properties = """val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

"""
    source = source.replace(marker, properties + marker, 1)

if 'create("release")' not in source:
    match = re.search(r"(?m)^(\s*)buildTypes\s*\{", source)
    if not match:
        raise SystemExit("Could not locate buildTypes block in generated Gradle file")
    indent = match.group(1)
    signing = f"""{indent}signingConfigs {{
{indent}    create("release") {{
{indent}        keyAlias = keystoreProperties["keyAlias"] as String?
{indent}        keyPassword = keystoreProperties["keyPassword"] as String?
{indent}        storeFile = keystoreProperties["storeFile"]?.let {{ file(it as String) }}
{indent}        storePassword = keystoreProperties["storePassword"] as String?
{indent}    }}
{indent}}}

"""
    source = source[:match.start()] + signing + source[match.start():]

debug_line = 'signingConfig = signingConfigs.getByName("debug")'
conditional_line = 'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")'
if debug_line in source:
    source = source.replace(debug_line, conditional_line, 1)
elif conditional_line not in source:
    raise SystemExit("Could not locate the generated release signingConfig line")

path.write_text(source)
print("Android release signing is conditional: debug key for validation, upload key when key.properties exists.")
