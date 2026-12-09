#!/usr/bin/env bash
# Fails on design-token drift in lib/. Append `// design-ok: <reason>` to a line for a real exception.
cd "$(dirname "$0")/.." || exit 1

EXCLUDE=(-g '!lib/core/widgets/domain/cover_*.dart' -g '!lib/**/*.g.dart' -g '!lib/**/*.gr.dart' -g '!lib/**/*.freezed.dart')

has_opt_out() {
  local file=$1 line=$2
  sed -n "${line},$((line + 1))p" "$file" | grep -q 'design-ok'
}

WEIGHT_EXCLUDE=(-g '!lib/core/utils/design_tokens.dart' -g '!lib/features/wrapped/**')

check() {
  local label=$1 pattern=$2 hits="" file line rest
  while IFS=: read -r file line rest; do
    [ -z "$file" ] && continue
    has_opt_out "$file" "$line" || hits+="    $file:$line:$rest"$'\n'
  done < <(rg -n -P "${EXCLUDE[@]}" "${EXTRA_EXCLUDE[@]}" "$pattern" lib)
  if [ -n "$hits" ]; then
    echo "✗ $label"
    printf '%s' "$hits"
    return 1
  fi
}

status=0
check "use .alphaPercent instead of withValues/withOpacity/withAlpha" 'withValues|withOpacity|withAlpha' || status=1
check "use scheme colours, not Colors.*" '(?<![A-Za-z])Colors\.(?!transparent)' || status=1
check "use M3E widgets, not classic Material" '\bAppBar\(|\bTextButton\b|\bElevatedButton\b|\bIconButton\(|\bTextField\(|showDatePicker|showModalBottomSheet|\bDivider\(|(?<!M3EProgressIndicator\.)(?:circularWavy|linearWavy)' || status=1
check "use M3EIcons, not Icons" '(?<![A-Za-z])Icons\.' || status=1
check "use AppSpacing/AppRadius tokens, not raw numbers" '\b(top|bottom|left|right|horizontal|vertical|spacing|runSpacing|mainAxisSpacing|crossAxisSpacing): [1-9]|SizedBox\((height|width): [1-9]|\.circular\([1-9]|\.all\([1-9]|fromLTRB\([^)]*(?<![\w.])[1-9]|\b(paddingAll|paddingOnly|paddingSymmetric|paddingLTRB|paddingHorizontal|paddingVertical)\([^)]*(?<![\w.])[1-9]' || status=1
check "use AppIconSize for icon sizes" '\bIcon\([^)]*size: [0-9]' || status=1
EXTRA_EXCLUDE=("${WEIGHT_EXCLUDE[@]}")
check "use AppWeight tokens, not raw FontWeight values" 'fontWeight: (?!AppWeight\.)|\bFontWeight[.(]' || status=1
exit $status
