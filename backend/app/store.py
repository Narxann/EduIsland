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
        create table if not exists class_groups (
            group_id text primary key, class_code text, name text, members text, created_at real);
        create table if not exists assignments (
            assignment_id text primary key, class_code text, kind text, title text, instructions text,
            subject text, chapter int, room int, questions text, total_score real, deadline real,
            target_kind text, target_ids text, source text, status text, created_at real, published_at real);
        create table if not exists assignment_submissions (
            submission_id text primary key, assignment_id text, student_code text, class_code text, answers text,
            total_score real, status text, submitted_at real, reviewed_at real,
            unique (assignment_id, student_code));
        create table if not exists class_settings (
            class_code text primary key, grading_enabled int, knowledge_weight real, knowledge_target real,
            approved_at real, updated_at real);
        create table if not exists ai_reports (
            report_id text primary key, class_code text, kind text, period text, created_at real,
            stats text, content text);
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

    # ---- erunhii CRUD (daalgavar, buleg). JSON baganuudyg text-eer hadgalna ----
    JSON_COLS = {"members", "questions", "target_ids", "answers", "stats", "content"}

    def _decode(self, r) -> dict:
        d = dict(r)
        for k in self.JSON_COLS & d.keys():
            if isinstance(d[k], str):
                d[k] = json.loads(d[k])
        return d

    def _encode(self, row: dict) -> dict:
        return {k: (json.dumps(v, ensure_ascii=False) if k in self.JSON_COLS and v is not None else v) for k, v in row.items()}

    def insert(self, table: str, row: dict) -> None:
        row = self._encode(row)
        cols = ",".join(row)
        with self.lock:
            self.db.execute(f"insert into {table} ({cols}) values ({','.join('?' * len(row))})", list(row.values()))
            self.db.commit()

    def upsert(self, table: str, row: dict, conflict: str) -> None:
        row = self._encode(row)
        cols = ",".join(row)
        upd = ",".join(f"{k}=excluded.{k}" for k in row if k not in conflict.split(","))
        with self.lock:
            self.db.execute(f"insert into {table} ({cols}) values ({','.join('?' * len(row))}) "
                            f"on conflict({conflict}) do update set {upd}", list(row.values()))
            self.db.commit()

    def update(self, table: str, key: str, value, fields: dict) -> None:
        fields = self._encode(fields)
        with self.lock:
            self.db.execute(f"update {table} set {','.join(f'{k}=?' for k in fields)} where {key}=?",
                            [*fields.values(), value])
            self.db.commit()

    def delete(self, table: str, key: str, value) -> None:
        with self.lock:
            self.db.execute(f"delete from {table} where {key}=?", (value,))
            self.db.commit()

    def select(self, table: str, where: dict, order: str | None = None, desc: bool = False) -> list[dict]:
        q = f"select * from {table} where " + " and ".join(f"{k}=?" for k in where)
        if order:
            q += f" order by {order}{' desc' if desc else ''}"
        return [self._decode(r) for r in self.db.execute(q, list(where.values()))]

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

    # ---- erunhii CRUD (PostgREST). jsonb baganuud shuud dict/list ----
    def insert(self, table: str, row: dict) -> None:
        self._post(table, row, "return=minimal")

    def upsert(self, table: str, row: dict, conflict: str) -> None:
        r = self.c.post(f"{self.base}/{table}", headers={**self.h, "Prefer": "resolution=merge-duplicates,return=minimal"},
                        params={"on_conflict": conflict}, json=row)
        r.raise_for_status()

    def update(self, table: str, key: str, value, fields: dict) -> None:
        r = self.c.patch(f"{self.base}/{table}", headers={**self.h, "Prefer": "return=minimal"},
                         params={key: f"eq.{value}"}, json=fields)
        r.raise_for_status()

    def delete(self, table: str, key: str, value) -> None:
        r = self.c.delete(f"{self.base}/{table}", headers=self.h, params={key: f"eq.{value}"})
        r.raise_for_status()

    def select(self, table: str, where: dict, order: str | None = None, desc: bool = False) -> list[dict]:
        params = {k: f"eq.{v}" for k, v in where.items()}
        params["select"] = "*"
        if order:
            params["order"] = f"{order}.{'desc' if desc else 'asc'}"
        return self._get(table, params)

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
