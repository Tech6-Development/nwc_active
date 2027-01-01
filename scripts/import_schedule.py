"""Import the NWC Active schedule sheet (.xlsx) into Supabase.

Usage (from the repo root, with the venv active):
    python scripts/import_schedule.py ~/Downloads/schedule.xlsx            # local database
    python scripts/import_schedule.py ~/Downloads/schedule.xlsx --dry-run  # check only, change nothing
    python scripts/import_schedule.py FILE --env scripts/.env.appdev       # app-dev (cloud)

Safe to re-run: teams and venues are matched by their key, events by Event ID,
so existing rows are updated instead of duplicated. Everything happens in one
transaction: if anything fails, nothing is changed.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from datetime import date, datetime, time
from pathlib import Path
from zoneinfo import ZoneInfo

import psycopg
from dotenv import load_dotenv
from openpyxl import load_workbook

SOURCE = "sheet"
EVENT_TYPES = {"game", "match", "tournament", "performance", "production", "other"}
STATUSES = {"scheduled": "scheduled", "tbd": "tbd", "cancelled": "cancelled",
            "postponed": "postponed", "completed": "completed"}
HOME_AWAY = {"home", "away", "neutral"}
CATEGORIES = {"sport", "arts", "activity"}
VISIBILITY = {"public", "family"}


class SheetError(Exception):
    pass


# ---------------------------------------------------------------------------
# Reading the workbook
# ---------------------------------------------------------------------------
def clean(value):
    """Strip text cells; turn empty strings into None."""
    if isinstance(value, str):
        value = value.strip()
        return value or None
    return value


def read_tab(wb, name: str, required: list[str]) -> list[tuple[int, dict]]:
    """Return (sheet row number, {header: value}) for each non-blank row, matching columns by header."""
    if name not in wb.sheetnames:
        raise SheetError(f"The workbook has no '{name}' tab.")
    ws = wb[name]
    rows = ws.iter_rows(values_only=True)
    # Match headers loosely: "Title (non-games)" counts as "Title".
    headers = [re.sub(r"\s*\(.*\)\s*$", "", h).strip() if isinstance(h, str) else h
               for h in (clean(h) for h in next(rows))]
    missing = [h for h in required if h not in headers]
    if missing:
        raise SheetError(f"'{name}' tab is missing column(s): {', '.join(missing)}")
    out = []
    for i, raw in enumerate(rows, start=2):
        record = {h: clean(v) for h, v in zip(headers, raw) if h}
        if any(v is not None for v in record.values()):
            out.append((i, record))
    return out


def to_date(value) -> date | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.date()
    if isinstance(value, date):
        return value
    for fmt in ("%m/%d/%Y", "%Y-%m-%d", "%m/%d/%y"):
        try:
            return datetime.strptime(str(value), fmt).date()
        except ValueError:
            pass
    raise ValueError(f"'{value}' is not a date (use 1/9/2027)")


def to_time(value) -> time | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.time()
    if isinstance(value, time):
        return value
    if isinstance(value, (int, float)):  # Excel fraction of a day
        seconds = round(float(value) * 86400)
        return time(seconds // 3600 % 24, seconds // 60 % 60)
    text = str(value).upper().replace(".", "")
    for fmt in ("%I:%M %p", "%I:%M%p", "%I %p", "%H:%M", "%H:%M:%S"):
        try:
            return datetime.strptime(text, fmt).time()
        except ValueError:
            pass
    raise ValueError(f"'{value}' is not a time (use 4:00 PM)")


def lower(value):
    return str(value).lower() if value is not None else None


# ---------------------------------------------------------------------------
# Validation: turn sheet rows into clean records, collecting every problem
# ---------------------------------------------------------------------------
def parse_workbook(path: Path, tz: ZoneInfo):
    wb = load_workbook(path, data_only=True)
    errors: list[str] = []
    warnings: list[str] = []

    # Venues
    venues = {}
    for row, r in read_tab(wb, "Venues", ["Venue key", "Venue name", "Address"]):
        key, name = r.get("Venue key"), r.get("Venue name")
        if not key or not name:
            errors.append(f"Venues row {row}: Venue key and Venue name are required.")
        elif key in venues:
            errors.append(f"Venues row {row}: Venue key '{key}' is used twice.")
        else:
            venues[key] = {"key": key, "name": name, "address": r.get("Address")}

    # Teams
    teams = {}
    team_cols = ["Team key", "Team name", "Category", "Level", "Gender", "Season", "Visibility"]
    for row, r in read_tab(wb, "Teams", team_cols):
        key, name = r.get("Team key"), r.get("Team name")
        category = lower(r.get("Category")) or "sport"
        visibility = lower(r.get("Visibility")) or "public"
        if not key or not name:
            errors.append(f"Teams row {row}: Team key and Team name are required.")
            continue
        if key in teams:
            errors.append(f"Teams row {row}: Team key '{key}' is used twice.")
            continue
        if category not in CATEGORIES:
            errors.append(f"Teams row {row}: Category '{category}' must be one of {sorted(CATEGORIES)}.")
        if visibility not in VISIBILITY:
            errors.append(f"Teams row {row}: Visibility '{visibility}' must be public or family.")
        teams[key] = {"key": key, "name": name, "category": category, "level": r.get("Level"),
                      "gender": lower(r.get("Gender")), "season": r.get("Season"),
                      "family": visibility == "family"}

    # Events
    events = {}
    event_cols = ["Team key", "Date", "End date", "Start time", "End time", "Type", "Opponent",
                  "Home or away", "Venue key", "Other location", "Title", "Notes", "Status", "Event ID"]
    for row, r in read_tab(wb, "Events", event_cols):
        where = f"Events row {row}"
        event_id, team_key, venue_key = r.get("Event ID"), r.get("Team key"), r.get("Venue key")
        if not event_id:
            errors.append(f"{where}: Event ID is missing (give it the next unused number, like E094).")
            continue
        event_id = str(event_id)
        if event_id in events:
            errors.append(f"{where}: Event ID '{event_id}' is used twice.")
            continue
        if team_key not in teams:
            errors.append(f"{where}: Team key '{team_key}' isn't on the Teams tab.")
        if venue_key and venue_key not in venues:
            errors.append(f"{where}: Venue key '{venue_key}' isn't on the Venues tab.")

        etype = lower(r.get("Type")) or "game"
        status = STATUSES.get(lower(r.get("Status")) or "scheduled")
        home_away = lower(r.get("Home or away"))
        if etype not in EVENT_TYPES:
            errors.append(f"{where}: Type '{etype}' must be one of {sorted(EVENT_TYPES)}.")
        if status is None:
            errors.append(f"{where}: Status '{r.get('Status')}' must be scheduled, TBD, cancelled or postponed.")
        if home_away and home_away not in HOME_AWAY:
            errors.append(f"{where}: Home or away '{home_away}' must be home, away or neutral.")

        try:
            start_d, end_d = to_date(r.get("Date")), to_date(r.get("End date"))
            start_t, end_t = to_time(r.get("Start time")), to_time(r.get("End time"))
        except ValueError as exc:
            errors.append(f"{where}: {exc}.")
            continue
        if start_d is None:
            errors.append(f"{where}: Date is required.")
            continue

        time_tbd = start_t is None
        starts_at = datetime.combine(start_d, start_t or time(0, 0), tz)
        last_day = end_d or start_d
        if end_t is not None:
            ends_at = datetime.combine(last_day, end_t, tz)
        elif end_d is not None:
            ends_at = datetime.combine(end_d, time(23, 59), tz)
        else:
            ends_at = None
        if ends_at is not None and ends_at < starts_at:
            errors.append(f"{where}: it ends before it starts.")

        if etype in {"tournament", "performance", "production"} and not r.get("Title"):
            warnings.append(f"{where}: a {etype} with no Title will show without a name.")
        if etype in {"game", "match"} and not r.get("Opponent") and not r.get("Title"):
            warnings.append(f"{where}: a {etype} with no Opponent or Title.")

        events[event_id] = {
            "source_id": event_id, "team_key": team_key, "venue_key": venue_key, "type": etype,
            "title": r.get("Title"), "opponent": r.get("Opponent"), "home_away": home_away,
            "starts_at": starts_at, "ends_at": ends_at, "time_tbd": time_tbd,
            "location_text": r.get("Other location"), "notes": r.get("Notes"), "status": status,
            "last_day": last_day,
        }

    return venues, teams, events, errors, warnings


def season_dates(teams: dict, events: dict) -> dict[str, tuple[date, date]]:
    """First and last event date for each season name, taken from that season's teams' events."""
    spans: dict[str, tuple[date, date]] = {}
    for e in events.values():
        team = teams.get(e["team_key"])
        if not team or not team["season"]:
            continue
        first, last = e["starts_at"].date(), e["last_day"]
        if team["season"] in spans:
            lo, hi = spans[team["season"]]
            first, last = min(lo, first), max(hi, last)
        spans[team["season"]] = (first, last)
    return spans


# ---------------------------------------------------------------------------
# Writing to the database
# ---------------------------------------------------------------------------
def upsert_all(conn, org_id, tz, family_id, venues, teams, events, prune: bool):
    counts = {}
    cur = conn.cursor()

    def tally(label, inserted):
        added, updated = counts.get(label, (0, 0))
        counts[label] = (added + 1, updated) if inserted else (added, updated + 1)

    venue_ids = {}
    for v in venues.values():
        cur.execute(
            """insert into public.venues (org_id, import_key, name, address)
               values (%s, %s, %s, %s)
               on conflict (org_id, import_key) do update
                 set name = excluded.name, address = excluded.address
               returning id, (xmax = 0)""",
            (org_id, v["key"], v["name"], v["address"]))
        venue_ids[v["key"]], inserted = cur.fetchone()
        tally("venues", inserted)

    season_ids = {}
    spans = season_dates(teams, events)
    for name in sorted({t["season"] for t in teams.values() if t["season"]}):
        if name in spans:
            starts_on, ends_on = spans[name]
            cur.execute(
                """insert into public.seasons (org_id, name, starts_on, ends_on)
                   values (%s, %s, %s, %s)
                   on conflict (org_id, name) do update
                     set starts_on = excluded.starts_on, ends_on = excluded.ends_on
                   returning id, (xmax = 0)""",
                (org_id, name, starts_on, ends_on))
            season_ids[name], inserted = cur.fetchone()
            tally("seasons", inserted)
        else:
            cur.execute("select id from public.seasons where org_id = %s and name = %s", (org_id, name))
            found = cur.fetchone()
            if found:
                season_ids[name] = found[0]
            else:
                print(f"  note: season '{name}' has no events yet, so it isn't created; its teams get no season.")

    team_ids = {}
    for t in teams.values():
        cur.execute(
            """insert into public.teams (org_id, import_key, name, category, level, gender, season_id, family_id)
               values (%s, %s, %s, %s, %s, %s, %s, %s)
               on conflict (org_id, import_key) do update
                 set name = excluded.name, category = excluded.category, level = excluded.level,
                     gender = excluded.gender, season_id = excluded.season_id,
                     family_id = excluded.family_id
               returning id, (xmax = 0)""",
            (org_id, t["key"], t["name"], t["category"], t["level"], t["gender"],
             season_ids.get(t["season"]), family_id if t["family"] else None))
        team_ids[t["key"]], inserted = cur.fetchone()
        tally("teams", inserted)

    for e in events.values():
        cur.execute(
            """insert into public.events (team_id, type, title, opponent, home_away, starts_at, ends_at,
                                          time_tbd, venue_id, location_text, notes, status, source, source_id)
               values (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
               on conflict (source, source_id) do update
                 set team_id = excluded.team_id, type = excluded.type, title = excluded.title,
                     opponent = excluded.opponent, home_away = excluded.home_away,
                     starts_at = excluded.starts_at, ends_at = excluded.ends_at,
                     time_tbd = excluded.time_tbd, venue_id = excluded.venue_id,
                     location_text = excluded.location_text, notes = excluded.notes,
                     -- a posted result marks a game completed; don't undo that from the sheet
                     status = case when events.status = 'completed' and excluded.status = 'scheduled'
                                   then events.status else excluded.status end
               returning (xmax = 0)""",
            (team_ids[e["team_key"]], e["type"], e["title"], e["opponent"], e["home_away"],
             e["starts_at"], e["ends_at"], e["time_tbd"], venue_ids.get(e["venue_key"]),
             e["location_text"], e["notes"], e["status"], SOURCE, e["source_id"]))
        tally("events", cur.fetchone()[0])

    # Events imported earlier whose Event ID is no longer on the sheet
    cur.execute(
        """select e.source_id, t.name, e.starts_at from public.events e
           join public.teams t on t.id = e.team_id
           where e.source = %s and t.org_id = %s and not (e.source_id = any(%s))
           order by e.starts_at""",
        (SOURCE, org_id, list(events)))
    orphans = cur.fetchall()
    if orphans:
        print(f"\n  {len(orphans)} event(s) in the database are no longer on the sheet:")
        for source_id, team, starts in orphans:
            print(f"    {source_id}  {team}  {starts.astimezone(tz):%m/%d/%Y}")
        if prune:
            cur.execute("delete from public.events where source = %s and source_id = any(%s)",
                        (SOURCE, [o[0] for o in orphans]))
            print("    deleted (--prune).")
        else:
            print("    left in place. Re-run with --prune to delete them, or mark them cancelled on the sheet.")

    return counts


def main():
    parser = argparse.ArgumentParser(description="Import the NWC Active schedule sheet into Supabase.")
    parser.add_argument("xlsx", type=Path, help="the downloaded schedule .xlsx file")
    parser.add_argument("--env", default="scripts/.env", help="env file with DATABASE_URL (default scripts/.env)")
    parser.add_argument("--dry-run", action="store_true", help="check and show counts, then roll back")
    parser.add_argument("--prune", action="store_true", help="delete imported events no longer on the sheet")
    args = parser.parse_args()

    load_dotenv(args.env, override=True)
    db_url = os.environ.get("DATABASE_URL")
    if not db_url:
        sys.exit(f"DATABASE_URL isn't set in {args.env}.")
    org_slug = os.environ.get("ORG_SLUG", "nwc")
    family_name = os.environ.get("FAMILY_NAME", "Snediker Kids")
    if not args.xlsx.exists():
        sys.exit(f"Can't find {args.xlsx}")

    with psycopg.connect(db_url) as conn:
        cur = conn.cursor()
        cur.execute("select id, time_zone from public.organizations where slug = %s", (org_slug,))
        org = cur.fetchone()
        if not org:
            sys.exit(f"No organization with slug '{org_slug}' in this database.")
        org_id, tz_name = org

        try:
            tz = ZoneInfo(tz_name)
            venues, teams, events, errors, warnings = parse_workbook(args.xlsx, tz)
        except SheetError as exc:
            sys.exit(f"Problem with the sheet: {exc}")

        for w in warnings:
            print(f"  warning: {w}")
        if errors:
            print(f"\nFound {len(errors)} problem(s); nothing was imported:")
            for e in errors:
                print(f"  - {e}")
            sys.exit(1)

        family_id = None
        if any(t["family"] for t in teams.values()):
            cur.execute("select id from public.families where org_id = %s and name = %s",
                        (org_id, family_name))
            found = cur.fetchone()
            if not found:
                sys.exit(f"Some teams are Visibility 'family', but there's no family named '{family_name}'.")
            family_id = found[0]

        counts = upsert_all(conn, org_id, tz, family_id, venues, teams, events, args.prune)

        print()
        for label in ("venues", "seasons", "teams", "events"):
            added, updated = counts.get(label, (0, 0))
            print(f"  {label:8} {added:4} added  {updated:4} updated")

        if args.dry_run:
            conn.rollback()
            print("\nDry run: nothing was saved.")
        else:
            conn.commit()
            print("\nDone. Saved.")


if __name__ == "__main__":
    main()
