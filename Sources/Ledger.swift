import Foundation
import SQLite3

struct StorageError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

// Minutes are UTC for uniqueness. Local date and hour for charts are derived at read time.
final class Ledger {
    private var db: OpaquePointer?
    private var pending = [Int: Totals]()
    private(set) var calendar: Calendar
    private(set) var days = [Date: Totals]()
    private(set) var all = Totals()
    private(set) var today: Date
    private(set) var hours = Array(repeating: 0, count: 24)
    private(set) var productiveDays = 0, bestDay = 0
    private var lastMinute: Int?, lastDay = Date(), lastHour = 0
    private var error: StorageError {
        StorageError(message: db.map { String(cString: sqlite3_errmsg($0)) } ?? "无法打开统计数据库")
    }

    static func path() throws -> String {
        let fm = FileManager.default
        let dir = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("MeGPT", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return dir.appendingPathComponent("stats.sqlite").path
    }
    init(path: String, now: Date = Date(), calendar: Calendar = .current) throws {
        self.calendar = calendar
        today = calendar.startOfDay(for: now)
        guard sqlite3_open(path, &db) == SQLITE_OK else { throw error }
        sqlite3_busy_timeout(db, 1000)
        try run(
            """
              PRAGMA secure_delete=ON;
              CREATE TABLE IF NOT EXISTS minutes(
                minute INTEGER PRIMARY KEY, tokens INTEGER, keys INTEGER, clicks INTEGER, deletes INTEGER,
                distance REAL, active REAL, peak INTEGER, combo INTEGER
              );
            """)
        try reload()
    }
    deinit { sqlite3_close(db) }
    private func run(_ sql: String) throws {
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw error }
    }
    private func resetCache() {
        days.removeAll()
        all = Totals()
        hours = Array(repeating: 0, count: 24)
        productiveDays = 0
        bestDay = 0
        lastMinute = nil
    }
    private func reload() throws {
        var statement: OpaquePointer?
        guard
            sqlite3_prepare_v2(
                db, "SELECT minute,tokens,keys,clicks,deletes,distance,active,peak,combo FROM minutes", -1, &statement,
                nil) == SQLITE_OK
        else { throw error }
        defer { sqlite3_finalize(statement) }
        resetCache()
        func integer(_ index: Int32) -> Int { Int(sqlite3_column_int64(statement, index)) }
        while true {
            let result = sqlite3_step(statement)
            if result == SQLITE_DONE { break }
            guard result == SQLITE_ROW else { throw error }
            let totals = Totals(
                tokens: integer(1), keys: integer(2), clicks: integer(3), deletes: integer(4),
                distance: sqlite3_column_double(statement, 5), active: sqlite3_column_double(statement, 6),
                peak: integer(7), combo: integer(8))
            aggregate(totals, minute: integer(0))
        }
    }
    func roll(_ now: Date, calendar new: Calendar = .current) throws {
        if new != calendar {
            try save()
            calendar = new
            today = new.startOfDay(for: now)
            try reload()
        } else if !calendar.isDate(now, inSameDayAs: today) {
            try save()
            today = calendar.startOfDay(for: now)
            hours = Array(repeating: 0, count: 24)
            // Covers waking on a new day and intervals crossing midnight.
            let lo = Int(today.timeIntervalSince1970 / 60)
            let hi = Int(day(1).timeIntervalSince1970 / 60)
            var s: OpaquePointer?
            guard
                sqlite3_prepare_v2(
                    db, "SELECT minute,tokens FROM minutes WHERE minute>=\(lo) AND minute<\(hi)", -1, &s, nil)
                    == SQLITE_OK
            else { throw error }
            defer { sqlite3_finalize(s) }
            while sqlite3_step(s) == SQLITE_ROW {
                let date = Date(timeIntervalSince1970: Double(sqlite3_column_int64(s, 0)) * 60)
                hours[calendar.component(.hour, from: date)] += Int(sqlite3_column_int64(s, 1))
            }
        }
    }
    func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }
    var current: Totals { days[today] ?? Totals() }
    private func aggregate(_ d: Totals, minute: Int) {
        if minute != lastMinute {
            let date = Date(timeIntervalSince1970: Double(minute) * 60)
            lastDay = calendar.startOfDay(for: date)
            lastHour = calendar.component(.hour, from: date)
            lastMinute = minute
        }
        if d.tokens > 0 && (days[lastDay]?.tokens ?? 0) == 0 { productiveDays += 1 }
        days[lastDay, default: Totals()].add(d)
        if d.tokens > 0 { bestDay = max(bestDay, days[lastDay]!.tokens) }
        all.add(d)
        if lastDay == today { hours[lastHour] += d.tokens }
    }
    func append(_ delta: Totals, at t: Double) {
        let minute = Int(floor(t / 60))
        pending[minute, default: Totals()].add(delta)
        aggregate(delta, minute: minute)
    }
    func active(_ interval: Range<Double>?) {
        guard let r = interval else { return }
        var from = r.lowerBound
        while from < r.upperBound {
            let end = min((floor(from / 60) + 1) * 60, r.upperBound)
            append(Totals(active: end - from), at: from)
            from = end
        }
    }
    func save() throws {
        guard !pending.isEmpty else { return }
        try run("BEGIN IMMEDIATE")
        do {
            for (m, d) in pending {
                try run(
                    """
                        INSERT INTO minutes VALUES (\(m),\(d.tokens),\(d.keys),\(d.clicks),\(d.deletes),\(d.distance),\(d.active),\(d.peak),\(d.combo))
                        ON CONFLICT(minute) DO UPDATE SET
                        tokens=tokens+excluded.tokens, keys=keys+excluded.keys, clicks=clicks+excluded.clicks,
                        deletes=deletes+excluded.deletes, distance=distance+excluded.distance,
                        active=active+excluded.active, peak=MAX(peak,excluded.peak), combo=MAX(combo,excluded.combo)
                    """)
            }
            try run("COMMIT")
            pending.removeAll()
        } catch {
            try? run("ROLLBACK")
            throw error
        }
    }
    func erase() throws {
        try run("DELETE FROM minutes")
        pending.removeAll()
        resetCache()
    }
}
