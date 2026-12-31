public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension HTTP {

    public struct Session<Coder: HTTP.Body.Coder.`Protocol`>: Sendable
    where Coder: Sendable, Coder.Output: Equatable & Sendable {

        public let cookie: HTTP.Cookie.Set<Coder>

        public let initial: Coder.Output

        public init(_ cookie: HTTP.Cookie.Set<Coder>, initial: Coder.Output) {
            self.cookie = cookie
            self.initial = initial
        }
    }
}

extension HTTP.Session {

    public func value(of request: HTTP.Router.Request) -> Coder.Output {
        var request = request
        do throws(HTTP.Router.Error) {
            return try HTTP.Cookie.Field(cookie.name, cookie.coder).parse(&request)
        } catch {
            return initial
        }
    }

    public func answer(
        _ request: HTTP.Router.Request,
        with handler: (Current) async -> HTTP.Router.Response
    ) async throws(HTTP.Router.Error) -> HTTP.Router.Response {
        let start = value(of: request)
        let current = Current(start)
        var response = await handler(current)
        let end = await current.value
        guard end != start else {
            return response
        }
        try cookie.serialize(end, into: &response)
        return response
    }
}

extension HTTP.Session: Swift.Equatable where Coder: Swift.Equatable {}
