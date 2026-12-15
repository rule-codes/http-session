public import HTTP

extension HTTP.Session {

    public actor Current {

        public private(set) var value: Coder.Output

        public init(_ value: Coder.Output) {
            self.value = value
        }
    }
}

extension HTTP.Session.Current {

    /// Changes the value, and gives back what the change read.
    public func change<Result: Sendable>(_ body: @Sendable (inout Coder.Output) -> Result) -> Result {
        body(&value)
    }
}
