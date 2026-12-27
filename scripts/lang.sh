# Pilih teks sesuai LOG_LANG (Indonesia | English): t "teks Indonesia" "English text"
t() { if [ "${LOG_LANG:-Indonesia}" = English ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
