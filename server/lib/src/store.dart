import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Opens the database and creates missing tables.
Database openStore(String path) {
  if (path != ':memory:') File(path).parent.createSync(recursive: true);
  final db = path == ':memory:' ? sqlite3.openInMemory() : sqlite3.open(path);
  db.execute('''
    PRAGMA journal_mode = WAL;
    PRAGMA foreign_keys = ON;
    PRAGMA busy_timeout = 5000;

    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE COLLATE NOCASE,
      password TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      seed TEXT NOT NULL,
      name TEXT NOT NULL,
      pace TEXT NOT NULL DEFAULT 'steady',
      goals TEXT NOT NULL DEFAULT '',
      show_name INTEGER NOT NULL DEFAULT 1,
      profile_at INTEGER NOT NULL,
      sensitive_ok INTEGER NOT NULL DEFAULT 0,
      name_hidden INTEGER NOT NULL DEFAULT 0,
      league_tier INTEGER NOT NULL DEFAULT 0
    ) STRICT;

    CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      expires_at INTEGER NOT NULL
    ) STRICT;
    CREATE INDEX IF NOT EXISTS sessions_user ON sessions(user_id);

    CREATE TABLE IF NOT EXISTS reset_codes (
      user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
      code_hash TEXT NOT NULL,
      expires_at INTEGER NOT NULL,
      attempts INTEGER NOT NULL DEFAULT 0
    ) STRICT;

    CREATE TABLE IF NOT EXISTS events (
      seq INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      id TEXT NOT NULL,
      body TEXT NOT NULL,
      UNIQUE (user_id, id)
    ) STRICT;
    CREATE INDEX IF NOT EXISTS events_user ON events(user_id, seq);

    CREATE TABLE IF NOT EXISTS league_groups (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      week TEXT NOT NULL,
      tier INTEGER NOT NULL,
      closed INTEGER NOT NULL DEFAULT 0
    ) STRICT;
    CREATE INDEX IF NOT EXISTS groups_week ON league_groups(week, tier);

    -- A row without user_id is a computer-controlled player. Its points are
    -- the goal for the end of the week.
    CREATE TABLE IF NOT EXISTS league_members (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      group_id INTEGER NOT NULL REFERENCES league_groups(id) ON DELETE CASCADE,
      user_id TEXT REFERENCES users(id) ON DELETE CASCADE,
      bot_name TEXT,
      points INTEGER NOT NULL DEFAULT 0,
      UNIQUE (group_id, user_id)
    ) STRICT;
    CREATE INDEX IF NOT EXISTS members_user ON league_members(user_id);

    CREATE TABLE IF NOT EXISTS name_reports (
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      reporter_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      created_at INTEGER NOT NULL,
      PRIMARY KEY (user_id, reporter_id)
    ) STRICT;

    CREATE TABLE IF NOT EXISTS ai_usage (
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      day TEXT NOT NULL,
      used INTEGER NOT NULL,
      PRIMARY KEY (user_id, day)
    ) STRICT;

    -- Survives account deletion, so that the daily total stays correct.
    CREATE TABLE IF NOT EXISTS ai_total (
      day TEXT PRIMARY KEY,
      used INTEGER NOT NULL
    ) STRICT;
  ''');
  return db;
}

extension StoreTransactions on Database {
  T transaction<T>(T Function() body) {
    execute('BEGIN IMMEDIATE');
    try {
      final result = body();
      execute('COMMIT');
      return result;
    } catch (_) {
      execute('ROLLBACK');
      rethrow;
    }
  }
}
