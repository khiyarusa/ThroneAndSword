#!/usr/bin/env bash
# Compile-check the Unity client (unity/ThroneAndSword) without a Unity licence:
# uses the locally installed Unity Editor's own Roslyn compiler and the exact
# Unity 6000.0.64f1 managed assemblies (UnityEngine.*, UnityEditor.*, plus the
# built-in uGUI/TextMeshPro package sources).
#
# Usage: scripts/unity_compile_check.sh [--allow-missing]
#   --allow-missing  exit 0 with UNITY_COMPILE_SKIPPED when no editor is installed
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UNITY_EDITOR="${UNITY_EDITOR_DIR:-/opt/unity/Editor}"
PROJECT="$ROOT/unity/ThroneAndSword"
WORK="${UNITY_COMPILE_WORK:-/tmp/unity_compile_check}"
ALLOW_MISSING=0
[[ "${1:-}" == "--allow-missing" ]] && ALLOW_MISSING=1

if [[ ! -x "$UNITY_EDITOR/Data/NetCoreRuntime/dotnet" || ! -f "$UNITY_EDITOR/Data/DotNetSdkRoslyn/csc.dll" ]]; then
    if [[ "$ALLOW_MISSING" == "1" ]]; then
        echo "UNITY_COMPILE_SKIPPED (no Unity editor at $UNITY_EDITOR)"
        exit 0
    fi
    echo "UNITY_COMPILE_FAIL: Unity editor not found at $UNITY_EDITOR" >&2
    exit 1
fi

DOTNET="$UNITY_EDITOR/Data/NetCoreRuntime/dotnet"
CSC="$UNITY_EDITOR/Data/DotNetSdkRoslyn/csc.dll"
NETSTANDARD="$UNITY_EDITOR/Data/NetStandard/ref/2.1.0/netstandard.dll"
UGUI_SRC="$UNITY_EDITOR/Data/Resources/PackageManager/BuiltInPackages/com.unity.ugui"
MODULES_DIR="$UNITY_EDITOR/Data/Managed/UnityEngine"
mkdir -p "$WORK"

ENGINE_REFS=$(ls "$MODULES_DIR"/UnityEngine*.dll | sed 's/^/-r:/' | tr '\n' ' ')
EDITOR_REFS=$(ls "$MODULES_DIR"/UnityEditor*.dll | sed 's/^/-r:/' | tr '\n' ' ')
CORE_REFS="-r:$NETSTANDARD $ENGINE_REFS"

# --- 1. built-in uGUI + TextMeshPro package assemblies -----------------------
if [[ ! -f "$WORK/UnityEngine.UI.dll" || "$UGUI_SRC/Runtime/UGUI" -nt "$WORK/UnityEngine.UI.dll" ]]; then
    find "$UGUI_SRC/Runtime/UGUI" -name '*.cs' > "$WORK/ugui.sources"
    "$DOTNET" "$CSC" -nologo -target:library -nostdlib -langversion:9.0 \
        -out:"$WORK/UnityEngine.UI.dll" $CORE_REFS @"$WORK/ugui.sources" 2>&1 | grep -E "error" | head -20
    [[ -f "$WORK/UnityEngine.UI.dll" ]] || { echo "UNITY_COMPILE_FAIL: UnityEngine.UI"; exit 1; }
fi
if [[ ! -f "$WORK/Unity.TextMeshPro.dll" || "$UGUI_SRC/Runtime/TMP" -nt "$WORK/Unity.TextMeshPro.dll" ]]; then
    find "$UGUI_SRC/Runtime/TMP" -name '*.cs' > "$WORK/tmp.sources"
    "$DOTNET" "$CSC" -nologo -target:library -nostdlib -langversion:9.0 \
        -define:UNITY_6000_0_OR_NEWER -define:UNITY_2022_2_OR_NEWER -define:TEXTCORE_FONT_ENGINE_1_5_OR_NEWER \
        -out:"$WORK/Unity.TextMeshPro.dll" $CORE_REFS -r:"$WORK/UnityEngine.UI.dll" @"$WORK/tmp.sources" 2>&1 | grep -E "error" | head -20
    [[ -f "$WORK/Unity.TextMeshPro.dll" ]] || { echo "UNITY_COMPILE_FAIL: Unity.TextMeshPro"; exit 1; }
fi

# --- 2. Khiyar runtime scripts ----------------------------------------------
find "$PROJECT/Assets/Khiyar/Runtime" -name '*.cs' > "$WORK/runtime.sources"
RUNTIME_COUNT=$(wc -l < "$WORK/runtime.sources")
RT_OUT="$WORK/Khiyar.Runtime.dll"
rm -f "$RT_OUT"
"$DOTNET" "$CSC" -nologo -target:library -nostdlib -langversion:9.0 -warnaserror- \
    -define:UNITY_6000_0_OR_NEWER -define:UNITY_2022_2_OR_NEWER -define:UNITY_STANDALONE -define:UNITY_STANDALONE_LINUX \
    -out:"$RT_OUT" $CORE_REFS -r:"$WORK/UnityEngine.UI.dll" -r:"$WORK/Unity.TextMeshPro.dll" @"$WORK/runtime.sources" \
    > "$WORK/runtime.log" 2>&1
RT_ERRORS=$(grep -cE "error CS" "$WORK/runtime.log")
if [[ ! -f "$RT_OUT" || "$RT_ERRORS" != "0" ]]; then
    echo "UNITY_COMPILE_FAIL: Khiyar.Runtime ($RT_ERRORS errors)"
    grep -E "error CS" "$WORK/runtime.log" | head -40
    exit 1
fi
echo "Khiyar.Runtime OK ($RUNTIME_COUNT scripts, $(grep -cE 'warning CS' "$WORK/runtime.log") warnings)"

# --- 3. Khiyar editor scripts ------------------------------------------------
if compgen -G "$PROJECT/Assets/Khiyar/Editor/*.cs" > /dev/null; then
    find "$PROJECT/Assets/Khiyar/Editor" -name '*.cs' > "$WORK/editor.sources"
    ED_OUT="$WORK/Khiyar.Editor.dll"
    rm -f "$ED_OUT"
    "$DOTNET" "$CSC" -nologo -target:library -nostdlib -langversion:9.0 -warnaserror- \
        -define:UNITY_EDITOR -define:UNITY_6000_0_OR_NEWER -define:UNITY_2022_2_OR_NEWER -define:UNITY_STANDALONE -define:UNITY_STANDALONE_LINUX \
        -out:"$ED_OUT" $CORE_REFS $EDITOR_REFS -r:"$WORK/UnityEngine.UI.dll" -r:"$WORK/Unity.TextMeshPro.dll" -r:"$RT_OUT" @"$WORK/editor.sources" \
        > "$WORK/editor.log" 2>&1
    ED_ERRORS=$(grep -cE "error CS" "$WORK/editor.log")
    if [[ ! -f "$ED_OUT" || "$ED_ERRORS" != "0" ]]; then
        echo "UNITY_COMPILE_FAIL: Khiyar.Editor ($ED_ERRORS errors)"
        grep -E "error CS" "$WORK/editor.log" | head -40
        exit 1
    fi
    echo "Khiyar.Editor OK ($(wc -l < "$WORK/editor.sources") scripts)"
fi

echo "UNITY_COMPILE_OK"
