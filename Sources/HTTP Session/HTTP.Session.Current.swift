public import HTTP

extension HTTP.Session {

    /// The session of one request while it is answered.
    public actor Current {

        public private(set) var value: Value

        public init(_ value: Value) {
            self.value = value
        }

        /// Changes the session, and gives back what the change read from it.
        public func change<Result: Sendable>(_ body: @Sendable (inout Value) -> Result) -> Result {
            body(&value)
        }
    }
}
