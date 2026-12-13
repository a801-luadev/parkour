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
		content = b"--[[ File {file_name} ]]--\n".replace(b"{file_name}", data["file"].encode())
		with open(data["file"], "rb") as file:
			content += file.read()
		content = content.strip() + b"\n--[[ End of file {file_name} ]]--".replace(b"{file_name}", data["file"].encode())

	elif data["type"] == "require-dir":
		content = b"--[[ Directory {dir_name} ]]--".replace(b"{dir_name}", data["dir"].encode())
		for file in os.listdir(data["dir"]):
			path = data["dir"] + "/" + file

			if os.path.isfile(path):
				content += b"\n" + eval_tag({"type": "require-file", "file": path}, b"")
			elif data["recursive"]:
				content += b"\n" + eval_tag({"type": "require-dir", "dir": path, "recursive": True}, b"")
		content += b"\n--[[ End of directory {dir_name} ]]--".replace(b"{dir_name}", data["dir"].encode())

	elif data["type"] == "require-package":
		content = b"--[[ Package {pkg_name} ]]--".replace(b"{pkg_name}", data["package"].encode())
		for tag in json.load(open(data["package"] + "/package.json", "rb")):
			content += b"\n" + eval_tag(tag, b"")
		content += b"\n--[[ End of package {pkg_name} ]]--".replace(b"{pkg_name}", data["package"].encode())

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

	# Trim spaces before newlines
	return re.sub(rb"[\t ]+\n", b"\n", script.strip())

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
