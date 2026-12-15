
#!/usr/bin/env bash
set -euo pipefail

OUTPUT="data/ledger.csv"

mkdir -p data

cat > "$OUTPUT" <<'EOF'
transaction_id,amount,currency,status
TXN001,250,EGP,completed
TXN002,900,EGP,completed
TXN003,150,EGP,pending
TXN004,1200,EGP,completed
TXN005,500,EGP,failed
EOF

echo "Ledger generated successfully: $OUTPUT"

