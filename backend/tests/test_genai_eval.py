"""genai_eval/run_eval.py-iin avtomat shalguuruud zuv ajillaj bgaa eseh (LLM duudahgvi)."""
import importlib.util
from pathlib import Path

spec = importlib.util.spec_from_file_location("run_eval", Path(__file__).resolve().parent.parent / "genai_eval" / "run_eval.py")
ev = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ev)


def test_same_answer():
    assert ev.same_answer("10 см", "10")
    assert ev.same_answer("2,5 м/с", "2.5")
    assert not ev.same_answer("12", "10")
    assert ev.same_answer("Эзлэхүүн 27", "27 см³")


def test_invented_numbers():
    st = ev.stats_of("A")
    assert ev.invented_numbers("21 идэвхтэй сурагч, 64% зөв, өмнөх 58%-аас 6 пункт өссөн", st) == []
    assert ev.invented_numbers("Ангийн дундаж 87 оноо", st) == ["87"]


def test_twenty_cases():
    c = ev.CASES
    assert len(c["generate"]) + len(c["chat"]) + len(c["report"]) == 20
