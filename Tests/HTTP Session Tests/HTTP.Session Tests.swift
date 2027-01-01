import Byte
import Coder
import HTTP
import HTTP_Router
import HTTP_Session
import IANA_Media_Types
import IETF_RFC_3986
import IETF_RFC_10025
import IETF_RFC_9110
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `HTTP.Session Tests` {

    static func session() throws -> HTTP.Session<Visits> {
        HTTP.Session(
            HTTP.Cookie.Set(try IETF.RFC.`10025`.Cookie.Name("visits"), Visits(), path: [], maxAge: .seconds(60), httpOnly: true),
            initial: 0
        )
    }

    static func request(_ cookie: Swift.String? = nil) -> HTTP.Router.Request {
        var request = HTTP.Router.Request.blank
        if let cookie {
            request.headers.append(HTTP.Field(name: .cookie, value: HTTP.Field.Value(unchecked: cookie)))
        }
        return request
    }

    @Test
    func `a request without the cookie carries the initial value`() throws {
        #expect(try Self.session().value(of: Self.request()) == 0)
        #expect(try Self.session().value(of: Self.request("theme=dark")) == 0)
    }

    @Test
    func `a cookie that cannot be read carries the initial value`() throws {
        #expect(try Self.session().value(of: Self.request("visits=many")) == 0)
    }

    @Test
    func `a request with the cookie carries its value`() throws {
        #expect(try Self.session().value(of: Self.request("theme=dark; visits=4")) == 4)
    }

    @Test
    func `an answer that leaves the session as it was sends no cookie`() async throws {
        let response = try await Self.session().answer(Self.request("visits=4")) { current in
            await current.change { $0 += 1 }
            await current.change { $0 -= 1 }
            return .blank
        }
        #expect(response.headers[.setCookie].isEmpty)
    }

    @Test
    func `an answer that changes the session sends it once, with the cookie's attributes`() async throws {
        let response = try await Self.session().answer(Self.request("visits=4")) { current in
            await current.change { $0 += 1 }
            await current.change { $0 += 1 }
            return .blank
        }
        #expect(response.headers[.setCookie].map(\.text) == ["visits=6; Max-Age=60; Path=/; HttpOnly"])
    }

    @Test
    func `the cookie an answer sends carries the changed value on the next request`() async throws {
        let session = try Self.session()
        let response = try await session.answer(Self.request()) { current in
            await current.change { $0 = 9 }
            return .blank
        }
        let sent = try IETF.RFC.`10025`.Set.Cookie.Received(try #require(response.headers[.setCookie].first?.text))
        #expect(session.value(of: Self.request("\(sent.name)=\(sent.value)")) == 9)
    }

    @Test
    func `the answer keeps what the handler wrote`() async throws {
        let response = try await Self.session().answer(Self.request()) { current in
            await current.change { $0 = 1 }
            var response = HTTP.Router.Response(status: .seeOther)
            response.headers.append(HTTP.Field(name: .location, value: HTTP.Field.Value(unchecked: "/next")))
            return response
        }
        #expect(response.status == .seeOther)
        #expect(response.headers[.location].first?.text == "/next")
    }

    @Test
    func `a change gives back what it read`() async throws {
        let taken = try await Self.session().answer(Self.request("visits=4")) { current in
            let first = await current.change { value in
                defer { value = 0 }
                return value
            }
            let second = await current.value
            var response = HTTP.Router.Response.blank
            response.content = Swift.Array("\(first),\(second)".utf8).map(Byte.init(bitPattern:))
            return response
        }
        #expect(taken.content == Swift.Array("4,0".utf8).map(Byte.init(bitPattern:)))
    }
}

extension `HTTP.Session Tests` {

    struct Visits: HTTP.Body.Coder.`Protocol`, Sendable {

        typealias Input = [Byte]

        typealias Output = Swift.Int

        typealias Buffer = [Byte]

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        static var contentType: HTTP.MediaType { .plain }

        func parse(_ input: inout [Byte]) throws(HTTP.Router.Error) -> Swift.Int {
            guard let visits = Swift.Int(Swift.String(decoding: input.map(\.bitPattern), as: UTF8.self)) else {
                throw .malformed
            }
            input = []
            return visits
        }

        func serialize(_ output: Swift.Int, into buffer: inout [Byte]) {
            buffer.append(contentsOf: "\(output)".utf8.map(Byte.init(bitPattern:)))
        }
    }
}
