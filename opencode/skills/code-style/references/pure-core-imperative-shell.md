# Pure Core, Imperative Shell

Keep decisions, calculations, and state transitions free of I/O (sans-I/O). Let boundary adapters validate external values. Let entry points and drivers acquire resources, read external state, call the pure core, and apply effects.

The imperative shell loads external state, calls the pure decision logic, and applies the returned decision. Test the pure decision directly. Do not force effectful transport or lifecycle behavior into a fake pure abstraction.
