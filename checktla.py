import subprocess
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
TLA_JAR = (BASE_DIR / "tools/tla2tools.jar").resolve()  # <-- Если лежит в корне проекта; либо укажите полный путь

if not TLA_JAR.is_file():
    raise FileNotFoundError(f"Файл не найден: {TLA_JAR}")

print(f"Используется JAR: {TLA_JAR} ({TLA_JAR.stat().st_size / 1024 / 1024:.2f} MB)")

GOLD_FILES = [
    (BASE_DIR / "gold/1127/TCommit.tla", BASE_DIR / "gold/1127/TCommit.cfg"),
    (BASE_DIR / "gold/891/AsynchInterface.tla", BASE_DIR / "gold/891/AsynchInterface.cfg"),
    (BASE_DIR / "gold/751/CigaretteSmokers.tla", BASE_DIR / "gold/751/CigaretteSmokers.cfg"),
    (BASE_DIR / "gold/1002/Barrier.tla", BASE_DIR / "gold/1002/Barrier.cfg"),
]

for tla, cfg in GOLD_FILES:
    sany = subprocess.run(
        ["java", "-cp", str(TLA_JAR), "tla2sany.SANY", tla.name],
        cwd=tla.parent, capture_output=True, text=True
    )
    tlc = subprocess.run(
        ["java", "-cp", str(TLA_JAR), "tlc2.TLC", "-cleanup", "-config", cfg.name, tla.name],
        cwd=tla.parent, capture_output=True, text=True, timeout=60
    )
    print(f"{tla.name}: SANY={sany.returncode}, TLC={tlc.returncode}")
    if sany.returncode != 0 or tlc.returncode != 0:
        print("SANY stderr/out:", sany.stdout, sany.stderr)
        print("TLC stderr/out:", tlc.stdout, tlc.stderr)