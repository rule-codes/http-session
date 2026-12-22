# http-session

Use this package when a server keeps a small value per visitor in a cookie: HTTP.Session reads it from the request, lets a handler change it, and writes it back in the response.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/http-session", branch: "main")`
- `.product(name: "HTTP Session", package: "http-session")`

## Products

- `HTTP Session` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### HTTP_Session

- `HTTP.Session` (struct)
- `HTTP.Session.Current` (class)
