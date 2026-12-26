# Import required modules
import datetime
import json
import os
import re
import shutil
import subprocess
import sys

# Evaluating tags (building the code)
def eval_tag(data, indent):
	if data["type"] == "require-file":
		with open(data["file"], "rb") as file:
			content = file.read().strip()

	elif data["type"] == "require-dir":
		content = b""
		for file in os.listdir(data["dir"]):
			path = data["dir"] + "/" + file

			if os.path.isfile(path):
				content += b"\n" + eval_tag({"type": "require-file", "file": path}, b"")
			elif data["recursive"]:
				content += b"\n" + eval_tag({"type": "require-dir", "dir": path, "recursive": True}, b"")

	elif data["type"] == "require-package":
		content = b""
		for tag in json.load(open(data["package"] + "/package.json", "rb")):
			content += b"\n" + eval_tag(tag, b"")

	else:
		raise TypeError("Unknown tag in package: {}".format(data["type"]))

	return content.replace(b"\n", b"\n" + indent)

def build(script):
	for indent, _open, tag, close in re.findall(rb"\n((?:\t| )*)(\{%\s*)(.+?)(\s*%\})", script):
		args = tag.split(b" ")
		cmd = args.pop(0).lower().decode()

		if cmd.startswith("require-"):
			script = script.replace(_open + tag + close, eval_tag({
				"type": cmd,
				cmd[8:]: eval(b" ".join(args))
			}, indent), 1)

		else:
			raise TypeError("Unknown tag in init.lua: {}".format(cmd))

	return LUA_TOKENS.sub(strip_gap, script).strip()

# Strings and long strings stay as they are.
# A gap is whitespace and comments between two tokens.
LUA_TOKENS = re.compile(
	rb'"(?:\\.|[^"\\])*"' rb"|'(?:\\.|[^'\\])*'" rb"|\[(=*)\[.*?\]\1\]"
	rb"|(?P<gap>(?:\s|--\[(?P<eq>=*)\[.*?\](?P=eq)\]|--[^\n]*)+)",
	re.S
)

def strip_gap(match):
	gap = match.group("gap")
	if gap is None:
		return match.group(0)
	return b"\n" if b"\n" in gap else b" "

if '--migrate' in sys.argv:
	# scripts/migrations/<name>.lua -> builds/migrations/<name>.lua, for the
	# name after --migrate, or every migration without one
	names = [arg for arg in sys.argv[sys.argv.index('--migrate') + 1:] if not arg.startswith("--")][:1]
	if not names:
		names = [file[:-4] for file in sorted(os.listdir("scripts/migrations")) if file.endswith(".lua")]

	os.makedirs("builds/migrations", exist_ok=True)
	for name in names:
		with open("scripts/migrations/" + name + ".lua", "rb") as file:
			script = build(file.read())
		with open("builds/migrations/" + name + ".lua", "wb") as file:
			file.write(script)
		print("builds/migrations/" + name + ".lua")

else:
	if '--ui' in sys.argv:
		with open("scripts/testui.lua", "rb") as file:
			script = file.read()

	else:
		# Reading the script
		with open("init.lua", "rb") as file:
			script = file.read()

	if '--dev' in sys.argv:
		# the settings, from the defaults the first time (not tracked)
		if not os.path.exists("dev-flags.lua"):
			shutil.copyfile("scripts/dev-flags.default.lua", "dev-flags.lua")
		with open("dev-flags.lua", "rb") as file:
			flags = file.read()
		with open("scripts/dev.lua", "rb") as file:
			script = flags + b"\n" + file.read() + b"\n" + script

	script = build(script)

	# Version: YYYY-MM-DD+<12-character SHA> of HEAD, with the commit date in UTC
	try:
		sha, timestamp = subprocess.check_output(["git", "log", "-1", "--format=%H %ct"], text=True).split()
		version = datetime.datetime.fromtimestamp(int(timestamp), datetime.timezone.utc).strftime("%Y-%m-%d") + "+" + sha[:12]
	except (OSError, subprocess.CalledProcessError, ValueError):
		version = "unknown"
	script = script.replace(b"__BUILD_VERSION__", version.encode())

	# Save built script
	os.makedirs("builds", exist_ok=True)
	with open("builds/latest.lua", "wb") as file:
		file.write(script)
	print(version)
