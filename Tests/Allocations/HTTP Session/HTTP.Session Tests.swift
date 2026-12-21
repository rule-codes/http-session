#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Session
    import IETF_RFC_6265
    import Testing

    extension Allocations {
        static func cookie() throws -> HTTP.Cookie.Set<Visits> {
            HTTP.Cookie.Set(try IETF.RFC.`6265`.Cookie.Name("visits"), Visits())
        }

        @Test
        func `HTTP.Session.init(_:initial:)`() throws {
            let cookie = try Self.cookie()
            Self.record("HTTP.Session.init(_:initial:)", expected: 0) {
                Benchmark.consume(HTTP.Session(cookie, initial: 0))
            }
        }

        @Test
        func `HTTP.Session.value(of:)`() throws {
            let session = HTTP.Session(try Self.cookie(), initial: 0)
            let request = HTTP.Router.Request.blank
            Self.record("HTTP.Session.value(of:)", expected: 0) {
                Benchmark.consume(session.value(of: request))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `HTTP.Session.answer(_:with:)`() async throws {
            let session = HTTP.Session(try Self.cookie(), initial: 0)
            let request = HTTP.Router.Request.blank
            await Self.record("HTTP.Session.answer(_:with:)", expected: 2) {
                do throws(HTTP.Router.Error) {
                    Benchmark.consume(try await session.answer(request) { _ in .blank })
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `HTTP.Session.Current.init(_:)`() {
            Self.record("HTTP.Session.Current.init(_:)", expected: 1) {
                Benchmark.consume(HTTP.Session<Visits>.Current(0))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `HTTP.Session.Current.change(_:)`() async {
            let current = HTTP.Session<Visits>.Current(0)
            await Self.record("HTTP.Session.Current.change(_:)", expected: 0) {
                Benchmark.consume(await current.change { value in value += 1 })
            }
        }
    }

    struct Visits: HTTP.Body.Coder.`Protocol`, Sendable {
        typealias Input = [Byte]

        typealias Output = Int

        typealias Buffer = [Byte]

        typealias Failure = HTTP.Router.Error

        typealias Body = Never

        static var contentType: HTTP.MediaType { HTTP.Body.Octets.contentType }

        func parse(_ input: inout [Byte]) throws(HTTP.Router.Error) -> Int {
            var visits = 0
            for byte in input {
                let digit = byte.bitPattern
                guard digit >= 0x30, digit <= 0x39 else { throw .malformed }
                visits = visits * 10 + Int(digit - 0x30)
            }
            input = []
            return visits
        }

        func serialize(_ output: Int, into buffer: inout [Byte]) {
            buffer.append(contentsOf: [Byte](utf8: "\(output)"))
        }
    }
#endif
