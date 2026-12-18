"""Finish macdeployqt staging and verify the arm64 bundle before signing."""
import os
import re
import subprocess
import sys
from pathlib import Path

os.chdir(Path(sys.argv[1]) / "Contents")
frameworks = Path("Frameworks")
# sdl2-compat loads SDL3 dynamically, so dependency inspection alone misses it.
if not (frameworks / "libSDL3.dylib").is_file():
    sys.exit("Missing bundled SDL3. Use macos/build-compatible.sh")
Path("Resources/qt.conf").write_text("[Paths]\nPlugins = PlugIns\nQmlImports = Resources/qml\n")
# Qt ships optional drivers linked to external database installations.
for driver in ("libqsqlmimer", "libqsqlodbc", "libqsqlpsql"):
    (Path("PlugIns/sqldrivers") / (driver + ".dylib")).unlink(missing_ok=True)
executable = Path("MacOS/Couchmis")
files = [executable, *frameworks.glob("*.dylib"), *Path("PlugIns").rglob("*.dylib")]
files += [p / "Versions/A" / p.stem for p in frameworks.glob("*.framework")]

# Qt and Moonlight publish universal binaries. Only ship the arm64 slices.
for binary in files:
    if subprocess.check_output(["lipo", "-archs", binary], text=True).strip() != "arm64":
        subprocess.run(["lipo", binary, "-thin", "arm64", "-output", binary], check=True)

def commands():
    output = subprocess.check_output(["otool", "-arch", "arm64", "-l", *files], text=True)
    for section in re.split(r"(?m)^(?=\S.*:\nLoad command 0)", output):
        if not section:
            continue
        name, _, body = section.partition(":\n")
        yield Path(name), body

minimum = (0, 0)
for binary, body in commands():
    args = []
    for path in re.findall(r" path (\S+) \(offset", body):
        if path != "@executable_path/../Frameworks":
            args += ["-delete_rpath", path]
    if re.search(r"cmd LC_ID_DYLIB\s+cmdsize \d+\s+name /", body):
        args += ["-id", "@rpath/" + str(binary.relative_to(frameworks))]
    if args:
        subprocess.run(["install_name_tool", *args, binary], check=True)
    for version in re.findall(r"minos ([\d.]+)", body):
        minimum = max(minimum, tuple(map(int, version.split("."))))

checked = set()
for binary, body in commands():
    checked.add(binary)
    for name in re.findall(r" (?:path|name) (\S+) \(offset", body):
        if name.startswith(("/System/", "/usr/lib/")):
            continue
        target = Path(name.replace("@executable_path", "MacOS").replace("@loader_path", str(binary.parent))
                      .replace("@rpath", "Frameworks")).resolve()
        if not target.exists() or Path.cwd() not in target.parents:
            sys.exit(f"{binary} has an unresolved or external dependency: {name}")
if checked != set(files):
    sys.exit(f"Missing arm64 binaries: {set(files) - checked}")
for link in Path(".").rglob("*"):
    if link.is_symlink() and (not link.exists() or Path.cwd() not in link.resolve().parents):
        sys.exit(f"Invalid bundle link: {link}")
version = ".".join(map(str, minimum))
subprocess.run(["plutil", "-replace", "LSMinimumSystemVersion", "-string", version, "Info.plist"], check=True)
print(f"Verified {len(checked)} arm64 binaries, minimum macOS {version}")
