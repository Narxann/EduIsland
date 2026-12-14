"""
Ugugdul hadgalah heseg. Hoyr helber:
  - LocalStore: SQLite (uuriin computer deer, test, CP2 demo)
  - SupabaseStore: Supabase Postgres (deploy hiisnii daraa)
SUPABASE_URL ba SUPABASE_SERVICE_KEY env baival Supabase, ugui bol SQLite.
"""
import json
import os
import sqlite3
import threading
import time

import httpx


class LocalStore:
    def __init__(self, path: str = "eduisland.db"):
        self.db = sqlite3.connect(path, check_same_thread=False)
        self.db.row_factory = sqlite3.Row
        self.lock = threading.Lock()
        self.db.executescript("""
        create table if not exists classes (
            class_code text primary key, school text, grade int, name text,
            student_count int, token_hash text, created_at real);
        create table if not exists students (
            student_code text primary key, class_code text, nickname text, created_at real, avatar text);
        create table if not exists events (
            event_id text primary key, student_code text, class_code text,
            type text, ts real, payload text);
        create table if not exists presence (
            session_id text primary key, student_code text, class_code text,
            started_at real, last_heartbeat real, ended_at real);
        create index if not exists presence_class_idx on presence(class_code, last_heartbeat);
        """)
        # huuchin db-d avatar bagana baihgui bol nemne
        cols = [r[1] for r in self.db.execute("pragma table_info(students)")]
        if "avatar" not in cols:
            self.db.execute("alter table students add column avatar text")
            self.db.commit()

    def create_class(self, row: dict) -> None:
        with self.lock:
            self.db.execute(
                "insert into classes values (?,?,?,?,?,?,?)",
                (row["class_code"], "", row["grade"], row["name"],   # school bagana: huuchin db-d uldsen, hooson
                 row["student_count"], row["token_hash"], time.time()))
            self.db.commit()

    def get_class(self, code: str) -> dict | None:
        r = self.db.execute("select * from classes where class_code=?", (code,)).fetchone()
        return dict(r) if r else None

    def upsert_student(self, student_code: str, class_code: str, nickname: str, avatar: dict | None = None) -> None:
        with self.lock:
            self.db.execute(
                "insert into students (student_code, class_code, nickname, created_at, avatar) values (?,?,?,?,?) "
                "on conflict(student_code) do update set nickname=excluded.nickname, "
                "avatar=coalesce(excluded.avatar, students.avatar)",
                (student_code, class_code, nickname, time.time(), json.dumps(avatar) if avatar else None))
            self.db.commit()

    def insert_events(self, rows: list[dict]) -> None:
        with self.lock:
            self.db.executemany(
                "insert or ignore into events values (?,?,?,?,?,?)",
                [(r["event_id"], r["student_code"], r["class_code"], r["type"], r["ts"],
                  json.dumps(r["payload"], ensure_ascii=False)) for r in rows])
            self.db.commit()

    def class_students(self, code: str) -> list[dict]:
        return [dict(r) for r in self.db.execute(
            "select * from students where class_code=? order by created_at", (code,))]

    def heartbeat(self, row: dict) -> None:
        """Togloomiin idevhtei session-ii heartbeat. Neg session = neg mur."""
        with self.lock:
            self.db.execute(
                "insert into presence values (?,?,?,?,?,?) on conflict(session_id) do update set "
                "last_heartbeat=excluded.last_heartbeat, ended_at=excluded.ended_at "
                "where presence.student_code=excluded.student_code",
                (row["session_id"], row["student_code"], row["class_code"], row["ts"], row["ts"], row["ended_at"]))
            self.db.commit()

    def class_presence(self, code: str) -> list[dict]:
        return [dict(r) for r in self.db.execute(
            "select * from presence where class_code=? order by last_heartbeat", (code,))]

    def class_events(self, code: str) -> list[dict]:
        out = []
        for r in self.db.execute("select * from events where class_code=? order by ts", (code,)):
            d = dict(r)
            d["payload"] = json.loads(d["payload"])
            out.append(d)
        return out


class SupabaseStore:
    """Supabase-iin REST (PostgREST)-iig shuud duudna. Husnegtuud: supabase/migrations/0001_init.sql"""

    def __init__(self, url: str, key: str):
        self.base = url.rstrip("/") + "/rest/v1"
        self.h = {"apikey": key, "Authorization": f"Bearer {key}", "Content-Type": "application/json"}
        self.c = httpx.Client(timeout=20)

    def _get(self, table: str, params: dict) -> list[dict]:
        r = self.c.get(f"{self.base}/{table}", headers=self.h, params=params)
        r.raise_for_status()
        return r.json()

    def _post(self, table: str, rows, prefer: str) -> None:
        r = self.c.post(f"{self.base}/{table}", headers={**self.h, "Prefer": prefer}, json=rows)
        r.raise_for_status()

    def create_class(self, row: dict) -> None:
        self._post("classes", row, "return=minimal")

    def get_class(self, code: str) -> dict | None:
        rows = self._get("classes", {"class_code": f"eq.{code}", "select": "*"})
        return rows[0] if rows else None

    def upsert_student(self, student_code: str, class_code: str, nickname: str, avatar: dict | None = None) -> None:
        row = {"student_code": student_code, "class_code": class_code, "nickname": nickname}
        if avatar:
            row["avatar"] = avatar
        self._post("students", row, "resolution=merge-duplicates,return=minimal")

    def insert_events(self, rows: list[dict]) -> None:
        if rows:
            self._post("events", rows, "resolution=ignore-duplicates,return=minimal")

    def class_students(self, code: str) -> list[dict]:
        return self._get("students", {"class_code": f"eq.{code}", "select": "*", "order": "created_at"})

    def heartbeat(self, row: dict) -> None:
        r = self.c.post(f"{self.base}/rpc/presence_heartbeat", headers=self.h, json={
            "p_session_id": row["session_id"], "p_student_code": row["student_code"],
            "p_class_code": row["class_code"], "p_ts": row["ts"], "p_ended_at": row["ended_at"]})
        r.raise_for_status()

    def class_presence(self, code: str) -> list[dict]:
        return self._get("presence", {"class_code": f"eq.{code}", "select": "*", "order": "last_heartbeat"})

    def class_events(self, code: str) -> list[dict]:
        return self._get("events", {"class_code": f"eq.{code}", "select": "*", "order": "ts", "limit": "20000"})


def make_store():
    url, key = os.getenv("SUPABASE_URL"), os.getenv("SUPABASE_SERVICE_KEY")
    if url and key:
        return SupabaseStore(url, key)
    return LocalStore(os.getenv("SQLITE_PATH", "eduisland.db"))
