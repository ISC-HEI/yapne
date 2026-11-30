# Yapne

Yapne is a Petri net engine capable of simulating the execution of λ-nets, a variant of ordinary Petri nets in which tokens are terms of the λ-calculus.

Note that Yapne is intended as a back end.
Consequently, it does not provide a parser and offers only limited support for generating user-facing diagnostics.
Instead, models should be created programmatically and error reporting should be handled by the client code.

## Usage

A model is an instance of `PetriNet`.

```swift
var model = PetriNet(placeCount: 2, transitionCount: 1)
```

The number of places and transitions is fixed.
Each place and transition is identified by a 0-based index in its set.
In the remainder, we write `(pi)` and `[ti]` to refer to the `i`-th place or transition of model, respectively.

A transition is configured with the `modify(transition:)` method, which accepts the identity of a transition and a closure that is called with a projection of that transition's configuration.

```swift
model.modify(transition: 0) { (t) in
  t[0] = .init(consumed: [.variable(0), .variable(0)])
  t[1] = .init(produced: [.variable(0)])
  t.guard = .init([.builtin(.icmp(.lt))(.variable(0))(.integer(9))])
}
```

`t[0]` accesses the incoming and outgoing edges between `[t0]` and `(p0)`.
The former is modified so that the transition consumes two tokens having the value bound to some variable.
Likewise, the outgoing edge between `[t0]` and `(p1)` is modified so that the transition produces a token having that same value.
Finally, `t.guard` accesses the guard of the transition, which is simply a set of terms.

Variables are identified by an integer representing De Brujin indices.
A variable can occur free in the terms labeling an edge or a transition guard, in which case the engine it will be bound when the transition fires.
Putting all together, the above snippet defines the following specification.

```
[t0] ? $x < 5
(p0) -{ $x, $x }-> [t0]
[t0] -{ $x }-> (p1)
```

A marking is a sequence of multisets of terms, one for each place in the model.

```swift
let one = Term.integer(1)
let two = Term.integer(2)
let m = Marking([.unit, one, one, two, two], [])
```

The method `PetriNet.fire(_:from:)` returns a sequence enumerating all possible ways in which a transition may be fired from a marking.
Each elements of the sequence is composed of a marking and a binding mapping the free variables of the transition to their values.
For example, the following loop will print two lines, one mapping the unique free variable of `[t0]` to `1` and the other mapping it to `2`.

```swift
for r in model.fire(0, from: m) {
  print("[m] ->[t0/\(r.binding)]-> [\(r.marking)]")
}
```

## Troubleshooting

The method `PetriNet.diagnostics` returns a sequence of diagnostics describing the possible well-formedness violations of a model, such as type errors.
An empty result means that the model is well-formed.
