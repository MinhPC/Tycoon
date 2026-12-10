#!/bin/sh
# Import, test logic và smoke UI. Dùng: sh tests/run.sh [thư_mục_ảnh]
cd "$(dirname "$0")/.." || exit 1
godot --headless --import >/dev/null 2>&1
out=$(godot --headless -s tests/run_tests.gd 2>&1); status=$?
echo "$out" | grep -v '^Godot Engine'
if [ -n "$1" ]; then
	smoke=$(godot res://tests/smoke.tscn -- --save-path=user://smoke.json --shots="$1" 2>&1)
else
	smoke=$(godot --headless res://tests/smoke.tscn -- --save-path=user://smoke.json 2>&1)
fi
echo "$smoke" | grep -v '^Godot Engine\|^Vulkan'
echo "$smoke" | grep -q 'SCRIPT ERROR\|^ERROR' && status=1
echo "$smoke" | grep -q 'Smoke test xong' || status=1
exit $status
