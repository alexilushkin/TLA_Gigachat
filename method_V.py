import os
import json
import re
import time
import subprocess
from pathlib import Path
from gigachat import GigaChat
from gigachat.models import Chat, Messages, MessagesRole
from dotenv import load_dotenv

load_dotenv()  # Подгрузит переменные из файла .env в os.environ

# ================= НАСТРОЙКИ =================
GIGACHAT_CREDENTIALS = os.getenv("GIGACHAT_CREDENTIALS", "").strip()
GIGACHAT_SCOPE = "GIGACHAT_API_PERS"
MODEL_NAME = "GigaChat-3-Ultra"
TEMPERATURE = 0.1
MAX_ITERATIONS = 10

BASE_DIR = Path(__file__).resolve().parent
TLA_JAR = (BASE_DIR / "tools" / "tla2tools.jar").resolve()
TASKS_DIR = BASE_DIR / "tasks"
GENERATED_DIR = BASE_DIR / "experiment" / "method_V"

TASKS = [
    ("1127", "1127.txt", "1127_TCommit.cfg"),
    ("891", "891.txt", "891_AsynchInterface.cfg"),
    ("751", "751.txt", "751_CigaretteSmokers.cfg"),
    ("1002", "1002.txt", "1002_Barrier.cfg"),
]
# =============================================

GENERATED_DIR.mkdir(parents=True, exist_ok=True)


def check_environment():
    if not GIGACHAT_CREDENTIALS or not GIGACHAT_CREDENTIALS.isascii():
        raise ValueError(
            "Не задан или некорректен GIGACHAT_CREDENTIALS. "
            "Проверьте файл .env в корне проекта."
        )
    if not TLA_JAR.is_file():
        raise FileNotFoundError(f"Не найден tla2tools.jar: {TLA_JAR}")
    for task_id, desc_file, cfg_file in TASKS:
        if not (TASKS_DIR / desc_file).is_file():
            raise FileNotFoundError(f"Не найден файл описания для задачи {task_id}: {TASKS_DIR / desc_file}")
        if not (TASKS_DIR / cfg_file).is_file():
            raise FileNotFoundError(f"Не найден .cfg для задачи {task_id}: {TASKS_DIR / cfg_file}")


def run_sany(tla_file: Path):
    cmd = ["java", "-cp", str(TLA_JAR), "tla2sany.SANY", tla_file.name]
    try:
        res = subprocess.run(cmd, cwd=tla_file.parent, capture_output=True, text=True, timeout=60)
        log = (res.stdout + "\n" + res.stderr).strip()
        has_errors = any(
            marker in log
            for marker in ("***Parse Error***", "Lexical error", "Semantic errors:", "Fatal errors", "AbortException")
        )
        return (res.returncode == 0 and not has_errors), log
    except subprocess.TimeoutExpired:
        return False, "SANY Timeout (60s)"


def run_tlc(tla_file: Path, cfg_file: Path):
    cmd = ["java", "-cp", str(TLA_JAR), "tlc2.TLC", "-cleanup", "-config", cfg_file.name, tla_file.name]
    try:
        res = subprocess.run(cmd, cwd=tla_file.parent, capture_output=True, text=True, timeout=120)
        log = (res.stdout + "\n" + res.stderr).strip()
        return res.returncode == 0, log
    except subprocess.TimeoutExpired:
        return False, "TLC Timeout (120s)"


def extract_tla_code(text: str) -> str:
    if not text:
        return ""
    match = re.search(r"```[a-zA-Z0-9_+-]*\s*\n(.*?)```", text, re.DOTALL)
    code = match.group(1).strip() if match else text.strip()

    start = re.search(r"-{4,}\s*MODULE\s+\w+\s*-{4,}", code)
    if start:
        code = code[start.start():]
    end_matches = list(re.finditer(r"={4,}", code))
    if end_matches:
        code = code[:end_matches[-1].end()]
    return code.strip()


def get_module_name(code: str) -> str:
    match = re.search(r"MODULE\s+(\w+)", code)
    return match.group(1) if match else "GeneratedSpec"


def analyze_error(checker: str, log: str) -> str:
    if not log:
        return "Неизвестная ошибка (пустой лог)"
    low = log.lower()
    if "timeout" in low:
        return f"Превышено время ожидания ({checker} Timeout)."
    if checker == "SANY":
        if "unknown operator" in low:
            return "Неизвестный оператор."
        if "lexical error" in low:
            return "Лексическая ошибка."
        if "semantic errors" in low:
            return "Семантическая ошибка (SANY)."
        return "Синтаксическая ошибка."
    if "deadlock reached" in low:
        return "Достигнут тупик (Deadlock)."
    if "invariant" in low and "violated" in low:
        return "Нарушен инвариант."
    if "property" in low and "violated" in low:
        return "Нарушено темпоральное свойство."
    for line in log.splitlines():
        if line.strip().lower().startswith("error:"):
            return f"Ошибка TLC: {line.strip()}"
    return "Ошибка выполнения TLC."


def ask_gigachat(client: GigaChat, system_prompt: str, user_content: str, retries: int = 3):
    chat = Chat(
        model=MODEL_NAME,
        messages=[
            Messages(role=MessagesRole.SYSTEM, content=system_prompt),
            Messages(role=MessagesRole.USER, content=user_content),
        ],
        temperature=TEMPERATURE,
    )
    for attempt in range(1, retries + 1):
        try:
            resp = client.chat(chat)
            content = resp.choices[0].message.content.strip()
            actual_model = getattr(resp, "model", MODEL_NAME)
            return content, actual_model
        except Exception as e:
            print(f"⚠️ Ошибка API (попытка {attempt}/{retries}): {e}")
            time.sleep(3 * attempt)
    return "", MODEL_NAME


def analyze_in_separate_chat(client: GigaChat, spec_code: str, error_log: str) -> str:
    """Отдельный вызов модели без контекста задачи для перевода лога в текст."""
    analyzer_system = (
        "You are a TLA+ expert. Read the TLA+ specification and the checker error log. "
        "Provide a short, clear text description of what is wrong and what needs to be fixed in the .tla module. "
        "Do NOT rewrite the TLA+ code itself, and do NOT suggest modifying the .cfg file (it is fixed and read-only)."
    )
    analyzer_user = f"Code:\n{spec_code}\n\nError Log:\n{error_log}"
    explanation, _ = ask_gigachat(client, analyzer_system, analyzer_user)
    return explanation


def process_task(client: GigaChat, task_id: str, desc_file: str, cfg_file: str):
    print(f"\n{'=' * 60}\nЗадача: {task_id} (Метод В)\n{'=' * 60}")
    description = (TASKS_DIR / desc_file).read_text(encoding="utf-8").strip()
    cfg_content = (TASKS_DIR / cfg_file).read_text(encoding="utf-8").strip()

    task_dir = GENERATED_DIR / f"task_{task_id}"
    task_dir.mkdir(parents=True, exist_ok=True)

    system_prompt = (
        "You are an expert in formal methods and TLA+. "
        "Generate a complete, syntactically valid TLA+ module compatible with SANY and TLC.\n"
        "Strictly follow standard ASCII TLA+ file structure and syntax:\n"
        "- The file MUST start with a header line: ---- MODULE ModuleName ----\n"
        "- The file MUST end with a footer line: ====\n"
        "- Import needed standard modules with EXTENDS (e.g., Naturals, Integers, Sequences, FiniteSets, TLC).\n"
        "- Use ONLY valid TLA+ syntax (e.g., /\\, \\/, \\in, \\cup, \\setminus, \\E, \\A, #, ', UNCHANGED). "
        "Do NOT invent operators or use assignment syntax like := or WITH.\n"
        "Output ONLY the TLA+ code without explanations or markdown formatting."
    )

    previous_spec, text_description = None, None
    sany_pass_iter, tlc_pass_iter = None, None
    actual_model = MODEL_NAME
    error_history = []
    text_log = f"ЗАДАЧА: {task_id} (Метод В)\n{'=' * 60}\n"

    for iteration in range(1, MAX_ITERATIONS + 1):
        print(f"\n--- Итерация {iteration} ---")
        text_log += f"\n--- ИТЕРАЦИЯ {iteration} ---\n"

        user_content = (
            f"Task description:\n{description}\n\n"
            f"Your specification must be compatible with this TLC configuration (.cfg file):\n{cfg_content}\n\n"
        )
        if text_description and previous_spec:
            user_content += (
                f"Your previous specification:\n{previous_spec}\n\n"
                f"An expert reviewed your code and found the following issues:\n{text_description}\n\n"
                "Please fix the specification. Return only the corrected TLA+ code."
            )
        else:
            user_content += "Write the TLA+ specification."

        raw_response, actual_model = ask_gigachat(client, system_prompt, user_content)
        spec_code = extract_tla_code(raw_response)

        if not spec_code:
            text_log += "[Пустой ответ от API]\n"
            error_history.append({"iteration": iteration, "checker": "API", "analysis": "Пустой ответ", "log": ""})
            continue

        text_log += f"\n[КОД]\n{spec_code}\n"
        iter_dir = task_dir / f"iter_{iteration}"
        iter_dir.mkdir(parents=True, exist_ok=True)

        module_name = get_module_name(spec_code)
        gen_tla_path = iter_dir / f"{module_name}.tla"
        gen_cfg_path = iter_dir / f"{module_name}.cfg"
        gen_tla_path.write_text(spec_code, encoding="utf-8")
        gen_cfg_path.write_text(cfg_content, encoding="utf-8")

        sany_ok, sany_log = run_sany(gen_tla_path)
        if not sany_ok:
            analysis = analyze_error("SANY", sany_log)
            print(f"❌ SANY не пройден: {analysis}")
            print("  -> Запрос к Аналитику для описания ошибки...")
            text_description = analyze_in_separate_chat(client, spec_code, sany_log)
            text_log += f"❌ SANY НЕ ПРОЙДЕН.\nПричина: {analysis}\n[ОПИСАНИЕ АНАЛИТИКА]:\n{text_description}\n"
            error_history.append({
                "iteration": iteration,
                "checker": "SANY",
                "analysis": analysis,
                "analyst_feedback": text_description,
                "log": sany_log,
            })
            previous_spec = spec_code
            time.sleep(1)
            continue

        print("✅ SANY пройден.")
        text_log += "✅ SANY ПРОЙДЕН.\n"
        if sany_pass_iter is None:
            sany_pass_iter = iteration

        tlc_ok, tlc_log = run_tlc(gen_tla_path, gen_cfg_path)
        if not tlc_ok:
            analysis = analyze_error("TLC", tlc_log)
            print(f"❌ TLC не пройден: {analysis}")
            print("  -> Запрос к Аналитику для описания ошибки...")
            text_description = analyze_in_separate_chat(client, spec_code, tlc_log)
            text_log += f"❌ TLC НЕ ПРОЙДЕН.\nПричина: {analysis}\n[ОПИСАНИЕ АНАЛИТИКА]:\n{text_description}\n"
            error_history.append({
                "iteration": iteration,
                "checker": "TLC",
                "analysis": analysis,
                "analyst_feedback": text_description,
                "log": tlc_log,
            })
            previous_spec = spec_code
            time.sleep(1)
            continue

        print("✅ TLC пройден.")
        text_log += "✅ TLC ПРОЙДЕН.\n"
        tlc_pass_iter = iteration
        text_log += f"\n🎉 ИТОГ: Задача решена за {iteration} итераций.\n"
        (GENERATED_DIR / f"report_task_{task_id}_methodV.txt").write_text(text_log, encoding="utf-8")

        return {
            "task": task_id,
            "model_requested": MODEL_NAME,
            "model_actual": actual_model,
            "sany_pass_iter": sany_pass_iter,
            "tlc_pass_iter": tlc_pass_iter,
            "total_iterations": iteration,
            "status": "success",
            "error_history": error_history,
        }

    text_log += f"\n⚠️ ИТОГ: Не решена за {MAX_ITERATIONS} итераций.\n"
    (GENERATED_DIR / f"report_task_{task_id}_methodV.txt").write_text(text_log, encoding="utf-8")
    return {
        "task": task_id,
        "model_requested": MODEL_NAME,
        "model_actual": actual_model,
        "sany_pass_iter": sany_pass_iter,
        "tlc_pass_iter": tlc_pass_iter,
        "total_iterations": MAX_ITERATIONS,
        "status": "failed",
        "error_history": error_history,
    }


if __name__ == "__main__":
    check_environment()
    results = []
    with GigaChat(
        base_url="https://api.giga.chat/v1",
        credentials=GIGACHAT_CREDENTIALS,
        scope=GIGACHAT_SCOPE,
        verify_ssl_certs=False,
        timeout=120,
    ) as client:
        for t_id, d_f, c_f in TASKS:
            results.append(process_task(client, t_id, d_f, c_f))

    (GENERATED_DIR / "report_variant2_methodV.json").write_text(
        json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8"
    )