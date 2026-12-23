"""Monta os arquivos de uma versão publicada: motor, código, arte, manifesto e inicializador.

Uso: python3 ferramentas/empacotar.py SAIDA --godot CAMINHO [--anterior versao.json] [--plataforma windows|linux]

Com --anterior, a arte só é reenviada se algum arquivo dela mudou.
"""
import argparse
import gzip
import hashlib
import json
import re
import shutil
import subprocess
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PASTAS_DE_ARTE = ("modelos", "texturas", "sons", "fontes")


def rodar(*args: object) -> None:
    subprocess.run([str(a) for a in args], check=True, stdout=subprocess.DEVNULL)


def sha256(caminho: Path) -> str:
    with caminho.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def resumo_da_arte(godot: str) -> str:
    """Impressão digital dos arquivos de origem: o .pck em si muda a cada exportação."""
    h = hashlib.sha256(subprocess.run([godot, "--version"], capture_output=True, check=True).stdout.strip())
    h.update((RAIZ / "export_presets.cfg").read_bytes())
    for pasta in PASTAS_DE_ARTE:
        for f in sorted((RAIZ / pasta).rglob("*")):
            if f.is_file():
                h.update(f.relative_to(RAIZ).as_posix().encode() + sha256(f).encode())
    return h.hexdigest()


def exportar_pacote(godot: str, modelo: str, destino: Path) -> None:
    pck = destino.with_suffix(".pck")
    rodar(godot, "--headless", "--path", RAIZ, "--export-pack", modelo, pck)
    pck.rename(destino)


def comprimir(origem: Path, destino: Path) -> None:
    with origem.open("rb") as e, destino.open("wb") as bruto, gzip.GzipFile("", "wb", 9, bruto, mtime=0) as s:
        shutil.copyfileobj(e, s, 1 << 20)


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("saida", type=Path)
    p.add_argument("--godot", required=True)
    p.add_argument("--anterior", type=Path)
    p.add_argument("--plataforma", choices=("windows", "linux"), default="windows")
    a = p.parse_args()
    saida: Path = a.saida.resolve()
    obra = saida / "obra"
    obra.mkdir(parents=True, exist_ok=True)
    versao = re.search(r'config/version="(\d+\.\d+\.\d+)"', (RAIZ / "project.godot").read_text())
    if versao is None:
        raise SystemExit("project.godot precisa de config/version no formato 1.2.3")
    versao = versao[1]
    anterior = json.loads(a.anterior.read_text()) if a.anterior and a.anterior.exists() else {}

    rodar(a.godot, "--headless", "--path", RAIZ, "--import")
    exportar_pacote(a.godot, "Codigo", obra / "codigo")
    modelos = Path.home() / ".local/share/godot/export_templates/4.8.stable"
    shutil.copy(modelos / ("windows_release_x86_64.exe" if a.plataforma == "windows" else "linux_release.x86_64"), obra / "motor")

    pecas = {}
    digital = resumo_da_arte(a.godot)
    velha = anterior.get("pecas", {}).get("arte")
    if velha and velha.get("origem") == digital:
        pecas["arte"] = velha
    else:
        exportar_pacote(a.godot, "Arte", obra / "arte")
    for nome in ("motor", "codigo", "arte"):
        if nome in pecas:
            continue
        resumo = sha256(obra / nome)
        velha = anterior.get("pecas", {}).get(nome)
        if velha and velha["sha256"] == resumo:
            pecas[nome] = velha
            continue
        pacote = saida / f"{nome}.gz"
        comprimir(obra / nome, pacote)
        pecas[nome] = {"versao": versao, "sha256": resumo, "tamanho": (obra / nome).stat().st_size, "baixar": pacote.stat().st_size}
        if nome == "arte":
            pecas[nome]["origem"] = digital
    (saida / "versao.json").write_text(json.dumps({"versao": versao, "pecas": pecas}, indent=1))

    projeto = RAIZ / "inicializador"
    windows = a.plataforma == "windows"
    executavel = obra / ("Elo das Almas.exe" if windows else "Inicializador")
    rodar(a.godot, "--headless", "--path", projeto, "--import")
    rodar(a.godot, "--headless", "--path", projeto, "--export-release", "Windows" if windows else "Linux", executavel)
    if windows:
        with zipfile.ZipFile(saida / "Elo-das-Almas.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            z.write(executavel, "Elo das Almas/Elo das Almas.exe")
            z.write(RAIZ / "LEIA-ME.md", "Elo das Almas/LEIA-ME.md")
            for f in sorted((RAIZ / "licencas").iterdir()):
                z.write(f, f"Elo das Almas/licencas/{f.name}")
    print(f"versão {versao}: " + ", ".join(f"{n} {'novo' if (saida / (n + '.gz')).exists() else 'igual'}" for n in pecas))


if __name__ == "__main__":
    main()
