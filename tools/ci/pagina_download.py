#!/usr/bin/env python3
"""Gera site/baixar/index.html: página simples para baixar o APK de debug no celular."""
import html
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

site = Path(sys.argv[1])
apk = site / "apk" / "da-pelada-ao-rei-debug.apk"
tamanho = f"{apk.stat().st_size / 1_000_000:.1f} MB" if apk.exists() else "?"
commit = html.escape(os.environ.get("COMMIT", "")[:7])
branch = html.escape(os.environ.get("BRANCH", ""))
quando = datetime.now(timezone.utc).strftime("%d/%m/%Y %H:%M UTC")

(site / "baixar").mkdir(parents=True, exist_ok=True)
(site / "baixar" / "index.html").write_text(f"""<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Da Pelada ao Rei: baixar APK</title>
<style>
body{{margin:0;font-family:system-ui,sans-serif;background:#b45c33;color:#fff8ec;
display:flex;min-height:100vh;align-items:center;justify-content:center;text-align:center}}
main{{padding:24px;max-width:420px}}
h1{{font-size:2rem;margin:0 0 8px}}
a.botao{{display:block;margin:20px 0;padding:18px;border-radius:12px;background:#f2c230;
color:#1d1d1d;font-weight:800;font-size:1.2rem;text-decoration:none}}
a.sec{{color:#fff8ec}}
small{{opacity:.85;line-height:1.5}}
</style></head><body><main>
<h1>Da Pelada ao Rei</h1>
<p>Build de teste (debug) para Android.</p>
<a class="botao" href="../apk/da-pelada-ao-rei-debug.apk" download>Baixar APK ({tamanho})</a>
<a class="sec" href="../">Ou jogar no navegador</a>
<p><small>Branch {branch}, commit {commit}, gerado em {quando}.<br>
Ao abrir o APK, o Android pede para permitir instalar apps desta fonte.</small></p>
</main></body></html>
""", encoding="utf-8")
print("Página de download criada")
