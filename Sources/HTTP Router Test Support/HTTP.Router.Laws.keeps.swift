#if Form
    extension HTTP.Router.Laws {
        public static func keeps<Record: HTTP.Header.Record>(_ record: Record) -> Bool {
            guard record.prefixed.keys.allSatisfy({ Record.prefixes.contains($0) }) else { return false }
            return Record(values: record.values, prefixed: record.prefixed).prefixed == record.prefixed
        }
    }
#endif
