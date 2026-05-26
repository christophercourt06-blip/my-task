#!/bin/bash
set -euo pipefail

cd /app

git apply --whitespace=nowarn <<'PATCH_EOF'
diff --git a/utils.py b/utils.py
index 1111111..2222222 100644
--- a/utils.py
+++ b/utils.py
@@ -17,7 +17,7 @@ def calculate_weighted_average(grades, weights):
     pairs = list(zip(grades, weights))
     valid_pairs = [(g, w) for g, w in pairs if g is not None]
     if not valid_pairs:
-        return 0.0
+        return None
     total_weight = sum(w for _, w in valid_pairs)
     weighted_sum = sum(g * w for g, w in valid_pairs)
     return weighted_sum / total_weight
PATCH_EOF
