#!/usr/bin/env bash
set -euo pipefail

# Disposable wrapper fixtures keep this regression independent of Java and SDKs.
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/android-lint-test.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM
cp scripts/check_android_lint.sh "$work/"
cd "$work"
unset ANDROID_HOME ANDROID_SDK_ROOT
export JAVA_HOME="$work/java"
mkdir -p java/bin
touch java/bin/java
chmod +x java/bin/java

check() {
  local name=$1 expected_rc=$2 marker=$3 out rc=0
  out=$(bash check_android_lint.sh 2>&1) || rc=$?
  if [ "$rc" -ne "$expected_rc" ] || [[ "$out" != *"ANDROID_LINT_CHECK=$marker"* ]] ||
      [[ "$out" != *"${4:-}"* ]]; then
    echo "ANDROID_LINT_TEST=FAIL case=$name rc=$rc output=$out" >&2
    exit 1
  fi
  echo "ANDROID_LINT_TEST_CASE=PASS $name"
}

check repository_root 1 'FAIL reason=repository_root'
mkdir -p lib test tool android sdk
touch pubspec.yaml
check skip_no_sdk 0 'SKIP reason=sdk_unavailable'
export ANDROID_HOME="$work/sdk"
check skip_local_properties 0 'SKIP reason=local_properties_missing'
unset ANDROID_HOME
printf 'sdk.dir=%s/missing\n' "$work" > android/local.properties
check skip_broken_sdk_dir 0 'SKIP reason=sdk_unavailable'
printf 'sdk.dir=%s/sdk\r\n' "$work" > android/local.properties
check skip_wrapper 0 'SKIP reason=gradle_wrapper_missing'

cat > android/gradlew <<'WRAPPER'
set -eu
[ "$3" = --init-script ] && [ "$5" = :app:lintProductionDebug ] || exit 33
grep -q 'abortOnError = false' "$4" || exit 34
mkdir -p ../build/app/reports
if [ -f fixture ]; then
  cp fixture ../build/app/reports/lint-results-productionDebug.xml
fi
exit "${GRADLE_RC:-0}"
WRAPPER

export GRADLE_RC=0
echo '<issues/>' > android/fixture
check clean 0 PASS 'total=0 gradle_rc=0'
cat > android/fixture <<'XML'
<issues>
  <issue severity="Warning" id="Sample"><location file="a.xml"/></issue>
  <issue severity="Information" id="Info"/>
  <issue severity="Error" id="ErrorRule"/>
  <issue severity="Fatal" id="FatalRule"/>
</issues>
XML
check findings 0 PASS 'errors=1 warnings=1 information=1 fatal=1 total=4'
GRADLE_RC=42 check failure_with_report 1 'FAIL reason=execution_rc_42'
rm android/fixture
check stale_report 1 'FAIL reason=no_reports'
GRADLE_RC=42 check failure_without_report 1 'FAIL reason=execution_rc_42'
: > android/fixture
check empty 1 'FAIL reason=invalid_report'
echo '<issues>' > android/fixture
check malformed 1 'FAIL reason=invalid_report'
echo '<other/>' > android/fixture
check wrong_root 1 'FAIL reason=invalid_report'
echo '<issues><issue id="Test" severity="Other"/></issues>' > android/fixture
check unknown_severity 1 'FAIL reason=invalid_report'
echo '<issues><issue severity="Warning"/></issues>' > android/fixture
check missing_id 1 'FAIL reason=invalid_report'
echo '<issues/>' > android/fixture
check recovery 0 PASS 'total=0 gradle_rc=0'
echo 'ANDROID_LINT_TEST=PASS'
