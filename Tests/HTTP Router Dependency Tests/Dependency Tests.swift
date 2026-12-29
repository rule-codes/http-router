#if Dependency && Interface
    import Coder
    import Dependency
    import Dependency_Test_Support
    import HTTP
    import HTTP_Router
    import HTTP_Router_Dependency
    import HTTP_Router_Interface
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Interface
    import Parser
    import Serializer
    import Synchronization
    import Testing

    @Suite(.dependencies)
    struct `Dependency Tests` {

        @Dependency(Site.self) var router

        @Test
        func `a route reads its request and prints its address through the registered router`() throws {
            let request = try router.request(for: .article(7))

            #expect(Site(request) == .article(7))
            #expect(Site.article(7).address == "/articles/7")
        }

        @Test(
            .dependencies {
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    Site.router
                }
            }
        )
        func `a route's request and address follow a replaced router`() throws {
            #expect(Site.article(7).address == "/preview/articles/7")
            #expect(Site(try HTTP.request(Site.self, for: .article(7))) == nil)
        }

        @Test(arguments: [Stray.unprintable, .server])
        func `the address of a route that has no link is the root`(route: Stray) {
            #expect(route.address == "/")
        }

        @Test
        func `a page names its site and prints links`() throws {
            #expect(try Menu().article(7) == "/articles/7")
        }

        @Test
        func `the same router reads a request back to its route`() throws {
            let request = try router.request(for: .article(7))

            #expect(request.method == .get)
            #expect(try router.call(for: request) == .article(7))
        }

        @Test
        func `a scope replaces the router for what runs inside it`() throws {
            let menu = Menu()

            try withDependencies {
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    Site.router
                }
            } operation: {
                let article = try menu.article(7)
                let home = try router.target(for: .home).reference

                #expect(article == "/preview/articles/7")
                #expect(home == "/preview")
            }

            #expect(try menu.article(7) == "/articles/7")
        }

        @Test
        func `a page made inside a scope keeps the scope's router`() throws {
            let menu = withDependencies {
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    Site.router
                }
            } operation: {
                Menu()
            }

            #expect(try menu.article(7) == "/preview/articles/7")
        }

        @Test(
            .dependencies {
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    Site.router
                }
            }
        )
        func `a whole test replaces the router and its links still read back`() throws {
            let request = try router.request(for: .article(7))

            #expect(request.target.reference == "/preview/articles/7")
            #expect(try router.call(for: request) == .article(7))
            #expect(throws: HTTP.Router.Error.self) {
                try router.call(for: HTTP.request(Site.self, for: .article(7)))
            }
        }

        @Test(
            .dependencies {
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    Site.router
                }
            }
        )
        func `a call that names the site keeps the declared router`() throws {
            #expect(try HTTP.target(Site.self, for: .article(7)).reference == "/articles/7")
        }

        @Test
        func `a scope reads the router it is about to replace`() throws {
            try withDependencies {
                let declared = $0[Site.self]
                $0[Site.self] = HTTP.Router.Shared {
                    "preview"
                    declared
                }
            } operation: {
                let article = try Menu().article(7)
                #expect(article == "/preview/articles/7")
            }
        }

        @Test
        func `the router is part of another router`() throws {
            let dutch = HTTP.Router.Shared {
                "nl"
                router
            }
            let request = try dutch.request(for: .article(7))

            #expect(request.target.reference == "/nl/articles/7")
            #expect(try dutch.call(for: request) == .article(7))
        }

        @Test
        func `many tasks use one router at once`() async throws {
            try await withThrowingTaskGroup(of: Bool.self) { group in
                for number in 0..<1_000 {
                    group.addTask { [router] in
                        try router.call(for: router.request(for: .article(number))) == .article(number)
                    }
                }
                for try await same in group {
                    #expect(same)
                }
            }
        }

        @Test
        func `the router is built once in a test, and once more where a scope replaces it`() throws {
            @Dependency(Counted.self) var counted

            for number in 0..<3 {
                #expect(try counted.target(for: number).reference == "/counted/\(number)")
            }
            #expect(Counted.builds.load(ordering: .relaxed) == 1)

            try withDependencies {
                $0[Counted.self] = HTTP.Router.Shared { Counted.router }
            } operation: {
                for number in 0..<3 {
                    let link = try counted.target(for: number).reference
                    #expect(link == "/counted/\(number)")
                }
            }
            #expect(Counted.builds.load(ordering: .relaxed) == 2)
        }

        @Test
        func `an interface has a client and a router, both as dependencies`() async throws {
            @Dependency(Greeter.self) var greeter
            @Dependency(Greeter.self) var links: HTTP.Router.Shared<Greeter.Call>

            #expect(await greeter.greet() == "hello")
            #expect(try links.target(for: .greet(.init())).reference == "/greeting")
        }

        @Test
        func `an interface with only a test client has a client and a router too`() async throws {
            @Dependency(Visitor.self) var visitor
            @Dependency(Visitor.self) var links: HTTP.Router.Shared<Visitor.Call>

            #expect(await visitor.visit() == "visited")
            #expect(try links.target(for: .visit(.init())).reference == "/visit")
        }
    }
#endif
