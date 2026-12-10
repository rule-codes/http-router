#if os(macOS) && Interface
    import Compiler_Test_Support
    import Foundation
    import Testing

    @Suite
    private struct `Compiler Tests` {
        @Test
        func `a route whose parts are the operation's parameters in order compiles`() throws {
            let run = try typecheck(named: "Stated Parts.swift")

            #expect(run.resolved, "Compiler fixture could not load its modules")
            #expect(!run.rejected, "\(run.output)")
        }

        @Test
        func `a part of another type than its parameter does not compile`() throws {
            let run = try typecheck(named: "Wrong Part.swift")

            #expect(run.resolved, "Compiler fixture could not load its modules")
            #expect(run.rejected, "Fixture unexpectedly typechecked")
            #expect(run.output.contains("Wrong Part.swift"), "\(run.output)")
        }

        @Test
        func `a route that leaves out a parameter does not compile`() throws {
            let run = try typecheck(named: "Missing Part.swift")

            #expect(run.resolved, "Compiler fixture could not load its modules")
            #expect(run.rejected, "Fixture unexpectedly typechecked")
            #expect(run.output.contains("Missing Part.swift"), "\(run.output)")
        }

        @Test
        func `a route with a part more than the parameters does not compile`() throws {
            let run = try typecheck(named: "Extra Part.swift")

            #expect(run.resolved, "Compiler fixture could not load its modules")
            #expect(run.rejected, "Fixture unexpectedly typechecked")
            #expect(run.output.contains("Extra Part.swift"), "\(run.output)")
        }

        private func typecheck(named name: String) throws -> Compiler.Run {
            let products = try Compiler.Products(holding: "HTTP Router Interface", above: Bundle.module)
            let fixture = try #require(Bundle.module.resourceURL)
                .appendingPathComponent("Fixtures")
                .appendingPathComponent(name)
            let plugins = try products.plugins([
                "Interface Macro Plugin",
                "Product Macro Plugin",
                "Operation Macro Plugin",
                "Optic Macro Plugin",
                "Eliminator Macro Plugin",
            ])
            return try Compiler.run(
                [
                    "-enable-upcoming-feature", "MemberImportVisibility",
                    "-enable-upcoming-feature", "ExistentialAny",
                    "-enable-upcoming-feature", "InternalImportsByDefault",
                    "-enable-upcoming-feature", "NonisolatedNonsendingByDefault",
                    "-enable-upcoming-feature", "InferIsolatedConformances",
                    "-warnings-as-errors",
                    "-typecheck",
                    "-swift-version", "6",
                    "-enable-experimental-feature", "Lifetimes",
                    "-enable-experimental-feature", "MoveOnlyTuples",
                    "-module-name", "Proof",
                ] + products.search + plugins + [fixture.path]
            )
        }
    }
#endif
