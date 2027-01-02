#if JSON && Interface
    extension HTTP.Router.Laws {
        public static func explains<Explanation: HTTP.Explanation>(
            _: Explanation.Type,
            code: Swift.String?,
            reason: Swift.String?
        ) -> Bool {
            let explanation = Explanation(code: code, reason: reason)
            return explanation.code == code && explanation.reason == reason
        }
    }
#endif
